"""
# Glob package

The Glob package provides the ability find all pathnames matching a given
pattern based on Unix shell rules. Its adapted from the
[glob2 python module](https://github.com/miracle2k/python-glob2).

See `primitive Glob` for additional usage details.
"""
use "files"
use "regex"

primitive Glob
  """
  Filename matching and globbing with shell patterns.

  `fnmatch(file_name, pattern)` matches according to the local convention.
  `fnmatchcase(file_name, pattern)` always takes case into account. The
  functions operate by translating the pattern into a regular expression.

  The function translate(PATTERN) returns a regular expression corresponding to
  PATTERN.

  Patterns are Unix shell style:
      *       | matches multiple characters within a directory
      **      | matches multiple characters across directories
      ?       | matches any single character
      [seq]   | matches any character in seq
      [!seq]  | matches any char not in seq

  In a `[seq]`, `x-y` is a range of characters. A range whose start comes
  after its end matches nothing. Every other character in `seq` is literal,
  so `[[:alpha:]]` matches one of `[:alph` followed by `]`. A `!` negates the
  set only when it comes first.

  A name that is not valid UTF-8 never matches a pattern. For `glob` and
  `iglob`, the name is the path of each file relative to the root, or the full
  path when the pattern is absolute.
  """

  fun fnmatch(name: String, pattern: String): Bool =>
    """
    Tests whether `name` matches `pattern`.

    An initial period in `name` is not special.

    Both `name` and `pattern` are first case-normalized if the operating system
    requires it. If you don't want this, use `fnmatchcase`.
    """
    fnmatchcase(Path.normcase(name), Path.normcase(pattern))

  fun fnmatchcase(name: String, pattern: String): Bool =>
    """
    Tests whether `name` matches `pattern`, including case.
    """
    try
      // A call matches one name with its compiled pattern. A JIT compile
      // usually costs more time than it saves on one match.
      let regex = Regex(translate(pattern) where jit = false)?
      let matched =
        match \exhaustive\ regex.has_match(name)
        | let m: Bool => m
        | let _: RegexMatchError => false
        end
      regex.dispose()
      matched
    else
      false
    end

  fun filter(names: Array[String], pattern: String)
    : Array[(String, Array[String])] val
  =>
    """
    Returns `name` and the matching subgroups for `names` that match `pattern`.

    All strings are first case-normalized if the operating system requires it.
    """
    let result = recover Array[(String, Array[String])] end
    try
      // A JIT compile costs more time than it saves unless the compiled
      // pattern runs against about 50 names or more.
      let regex =
        Regex(translate(Path.normcase(pattern)) where jit = names.size() >= 50)?
      for name in names.values() do
        match \exhaustive\ regex(Path.normcase(name))
        | let m: Match =>
          result.push((name, m.groups()))
          m.dispose()
        | RegexNoMatch => None
        | let _: RegexMatchError => None
        end
      end
      regex.dispose()
    end
    result

  fun translate(pat: String): String ref^ =>
    """
    Translates a shell `pattern` to a regular expression.
    There is no way to quote meta-characters.
    """
    let n = pat.size()
    let res = String(n)
    res.append("\\A")
    try
      // Escape literal text in runs, not byte by byte. RegexEscape.pattern
      // gives valid UTF-8 only when the input holds whole UTF-8 characters.
      var literal = String
      var i: USize = 0
      while i < n do
        let c = pat(i)?
        i = i + 1
        if c == '*' then
          res.append(RegexEscape.pattern(literal = String))
          if (i < n) and (pat(i)? == '*') then
            // `(?s:` lets `.` match a newline.
            res.append("((?s:.*))")
            i = i + 1
          else
            res.append("([^/]*)")
          end
        elseif c == '?' then
          res.append(RegexEscape.pattern(literal = String))
          res.append("([^/])")
        elseif c == '[' then
          var j = i
          if (j < n) and (pat(j)? == '!') then
            j = j + 1
          end
          if (j < n) and (pat(j)? == ']') then
            j = j + 1
          end
          while (j < n) and (pat(j)? != ']') do
            j = j + 1
          end
          if j >= n then
            literal.push(c)
          else
            res.append(RegexEscape.pattern(literal = String))
            let negated = pat(i)? == '!'
            if negated then
              i = i + 1
            end
            res.append(_translate_set(pat, i, j, negated))
            i = j + 1
          end
        else
          literal.push(c)
        end
      end
      res.append(RegexEscape.pattern(literal))
      // Unlike `\Z`, `\z` does not match before a final newline.
      res.append("\\z")
    end
    res

  fun _translate_set(pat: String, start: USize, stop: USize, negated: Bool)
    : String
  =>
    """
    Translates the set between `start` and `stop` in `pat` to a regular
    expression group that matches one character in the set, or one character
    not in the set when `negated`.
    """
    // Each character's offset, byte length and code point.
    let chars = Array[(USize, USize, U32)]
    var has_invalid = false
    var k = start
    while k < stop do
      (let cp, let len) =
        try pat.utf32(k.isize())? else _Unreachable(); (0xFFFD, 1) end
      chars.push((k, len.usize(), cp))
      has_invalid = has_invalid or _invalid_utf8(cp, len.usize())
      k = k + len.usize()
    end

    let set = String
    var a: USize = 0
    while a < chars.size() do
      try
        (let lo_at, let lo_len, let lo) = chars(a)?
        if ((a + 2) < chars.size()) and (chars(a + 1)?._3 == '-') then
          (let hi_at, let hi_len, let hi) = chars(a + 2)?
          // In a set with a byte that is not valid UTF-8, drop no range: a
          // dropped range could join the bytes around it into a valid
          // character. Kept, the set fails to compile and matches nothing.
          if (lo <= hi) or has_invalid then
            _push_set_char(set, pat, lo_at, lo_len)
            set.push('-')
            _push_set_char(set, pat, hi_at, hi_len)
          end
          a = a + 3
        else
          _push_set_char(set, pat, lo_at, lo_len)
          a = a + 1
        end
      else
        _Unreachable()
        return ""
      end
    end

    if set.size() == 0 then
      if negated then "((?s:.))" else "((?!))" end
    else
      "([" + (if negated then "^" else "" end) + set + "])"
    end

  fun _ascii_alphanumeric(c: U8): Bool =>
    ((c >= 'a') and (c <= 'z')) or ((c >= 'A') and (c <= 'Z')) or
      ((c >= '0') and (c <= '9'))

  fun _invalid_utf8(cp: U32, len: USize): Bool =>
    // `utf32` reports a byte that is not valid UTF-8 as U+FFFD with length 1.
    (cp == 0xFFFD) and (len == 1)

  fun _push_set_char(set: String ref, pat: String, at: USize, len: USize) =>
    """
    Appends the character at `at` in `pat` to `set` as a literal in a regular
    expression character class.
    """
    try
      let c = pat(at)?
      if (len == 1) and (c < 0x80) then
        if c == 0 then
          set.append("\\x00")
        else
          if not _ascii_alphanumeric(c) then
            set.push('\\')
          end
          set.push(c)
        end
      else
        set.append(pat.trim(at, at + len))
      end
    else
      _Unreachable()
    end

  fun glob(root_path: FilePath, pattern: String): Array[FilePath] =>
    """
    Returns an Array[FilePath] for each path below `root_path` that matches
    `pattern`.

    The pattern may contain shell-style wildcards. See the type documentation
    on `Glob` for details.
    """
    let res = Array[FilePath]
    iglob(root_path, pattern, {(path, _) => res.push(path) })
    res

  fun _apply_glob_to_walk(
    pattern: String,
    compiled_pattern: Regex,
    root: FilePath,
    glob_handler: GlobHandler ref,
    dir: FilePath,
    entries: Array[String] ref)
  =>
    for e in entries.values() do
      try
        let p = dir.join(e)?
        let subject =
          if Path.is_abs(pattern) then
            p.path
          else
            Path.rel(root.path, p.path)?
          end
        match \exhaustive\ compiled_pattern(subject)
        | let m: Match =>
          glob_handler(p, m.groups())
          m.dispose()
        | RegexNoMatch => None
        | let _: RegexMatchError => None
        end
      end
    end

  fun iglob(root: FilePath, pattern: String, glob_handler: GlobHandler ref) =>
    """
    Calls `GlobHandler.apply` for each path below `root` that matches
    `pattern`.

    The pattern may contain shell-style wildcards. See the type documentation
    on `Glob` for details.
    """
    // TODO: do something efficient by looking at parts of the pattern that do
    // not contain wildcards and expanding them before walking.
    try
      let regex = Regex(translate(Path.normcase(pattern)))?
      root.walk(this~_apply_glob_to_walk(pattern, regex, root, glob_handler))
      regex.dispose()
    end
