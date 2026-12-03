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
      let regex = Regex(translate(pattern))?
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
      let regex = Regex(translate(Path.normcase(pattern)))?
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
            res.append("([")
            if pat(i)? == '!' then
              res.append("^")
              i = i + 1
            elseif pat(i)? == '^' then
              res.append("\\^")
              i = i + 1
            end
            let sub =
              recover ref pat.substring(i.isize(), j.isize()) end
            res.append(sub .> replace("\\","\\\\"))
            res.append("])")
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
