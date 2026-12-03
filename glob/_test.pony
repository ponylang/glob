use "files"
use "pony_test"

actor \nodoc\ Main is TestList
  new create(env: Env) => PonyTest(env, this)
  new make() => None

  fun tag tests(test: PonyTest) =>
    test(_TestFnMatchCase)
    test(_TestFilter)
    test(_TestFilterNonAscii)
    test(_TestFilterNewline)
    test.property(_TestLiteralPatternMatchesItself)
    test(_TestInvalidUtf8Name)
    ifdef linux then
      // Some file systems, such as APFS on macOS, reject file names that are
      // not valid UTF-8.
      test(_TestGlobInvalidUtf8Name)
      // HFS+ on macOS stores file names in decomposed form (NFD), so a name
      // written as `café` can read back with different bytes.
      test(_TestGlobNonAsciiName)
    end
    ifdef not windows then
      // Windows rejects file names that contain a newline.
      test(_TestGlobNewlineName)
    end
    test(_TestGlob)
    test(_TestIGlob)

    test(_TestFnMatch("abc", "abc", true))
    test(_TestFnMatch("abc", "a.c", false))

    // Make sure regular expression special characters don't screw things up.
    test(_TestFnMatch("a[].\\()c", "a[].\\()c", true))
    test(_TestFnMatch("a[].\\()d", "a[].\\()c", false))

    // Globs don't allow wild card escaping (it would mess up windows paths).
    test(_TestFnMatch("a*d", "a\\*c", false))
    test(_TestFnMatch("a\\bdc", "a\\*c", true))
    test(_TestFnMatch("a?c", "a\\?c", false))
    test(_TestFnMatch("a\\bc", "a\\?c", true))

    test(_TestFnMatch("abc", "a?c", true))
    test(_TestFnMatch("abbc", "a?c", false))
    test(_TestFnMatch("a/c", "a?c", false))

    test(_TestFnMatch("ac", "a*c", true))
    test(_TestFnMatch("abc", "a*c", true))
    test(_TestFnMatch("abbc", "a*c", true))
    test(_TestFnMatch("a/c", "a*c", false))
    test(_TestFnMatch("abc/def", "a*/*f", true))
    test(_TestFnMatch("a/ccc/d/f", "a/*/?/f", true))

    test(_TestFnMatch("ac", "a**c", true))
    test(_TestFnMatch("abc", "a**c", true))
    test(_TestFnMatch("abbc", "a**c", true))
    test(_TestFnMatch("a/c", "a**c", true))
    test(_TestFnMatch("ab/bc", "a**c", true))
    test(_TestFnMatch("a/b/c", "a**c", true))

    // A newline in a name is an ordinary character.
    test(_TestFnMatch("a\nb", "**", true))
    test(_TestFnMatch("a\nb", "a**b", true))
    test(_TestFnMatch("abc\n", "abc", false))
    test(_TestFnMatch("abc\n", "abc\n", true))
    test(_TestFnMatch("abc\n", "abc*", true))
    test(_TestFnMatch("abc\n", "ab?", false))
    test(_TestFnMatch("a1\n", "a[12]", false))
    test(_TestFnMatch("a\nb", "a?b", true))
    test(_TestFnMatch("a\nb", "a*b", true))

    test(_TestFnMatch("a1c", "a[12]c", true))
    test(_TestFnMatch("a2c", "a[12]c", true))
    test(_TestFnMatch("a3c", "a[12]c", false))
    test(_TestFnMatch("a3c", "a[!12]c", true))
    test(_TestFnMatch("a2c", "a[!12]c", false))
    test(_TestFnMatch("a1c", "a[!12]c", false))
    test(_TestFnMatch("a11c", "a[12]c", false))
    test(_TestFnMatch("a12c", "a[12]c", false))

    // Non-ASCII characters match themselves, also next to wildcards.
    test(_TestFnMatch("é", "é", true))
    test(_TestFnMatch("café", "café", true))
    test(_TestFnMatch("cafe", "café", false))
    test(_TestFnMatch("日本", "日本", true))
    test(_TestFnMatch("日本", "日", false))
    test(_TestFnMatch("日本", "日?", true))
    test(_TestFnMatch("€5", "€?", true))
    test(_TestFnMatch("日本.txt", "日本.*", true))
    test(_TestFnMatch("日本xtxt", "日本.*", false))
    test(_TestFnMatch("𝄞", "𝄞", true))
    test(_TestFnMatch("𝄞x", "𝄞?", true))

    // A `]` right after `[` or `[!` is part of the set.
    test(_TestFnMatch("]", "[]]", true))
    test(_TestFnMatch("a", "[]]", false))
    test(_TestFnMatch("a", "[!]]", true))
    test(_TestFnMatch("]", "[!]]", false))
    test(_TestFnMatch("b", "[!]a]", true))
    test(_TestFnMatch("]", "[!]a]", false))
    test(_TestFnMatch("a", "[!]a]", false))
    test(_TestFnMatch(")", "[!]x[ab]", true))
    test(_TestFnMatch("x", "[!]x[ab]", false))
    // A `[` without a closing `]` is literal.
    test(_TestFnMatch("[!]", "[!]", true))
    test(_TestFnMatch("[!", "[!", true))
    test(_TestFnMatch("x", "[!", false))

primitive \nodoc\ _FileHelper
  fun make_files(h: TestHelper, files: Array[String]): FilePath ? =>
    let top =
      Directory(
        FilePath.mkdtemp(FileAuth(h.env.root), "tmp._FileHelper.")?)?
    for f in files.values() do
      try
        let dir_head = Path.split(f)
        let fp = FilePath.from(top.path, dir_head._1)?
        fp.mkdir()
        if dir_head._2 != "" then
          Directory(fp)?.create_file(dir_head._2)?.dispose()
        end
      else
        h.fail("Failed to create file: " + f)
        h.assert_true(top.path.remove())
        error
      end
    end
    top.path

class \nodoc\ iso _TestFnMatchCase is UnitTest
  fun name(): String => "files/Glob.fnmatchcase"

  fun apply(h: TestHelper) =>
    h.assert_true(Glob.fnmatchcase("aBc", "aBc"))
    h.assert_false(Glob.fnmatchcase("aBc", "abc"))

class \nodoc\ iso _TestFnMatch is UnitTest
  let _glob: String
  let _path: String
  let _matches: Bool

  new iso create(glob: String, path: String, matches: Bool) =>
    _glob = glob
    _path = path
    _matches = matches

  fun name(): String =>
    "files/" + (if _matches then "" else "!" end) +
      "Glob.fnmatch(" + _show(_glob) + ", " + _show(_path) + ")"

  fun _show(s: String): String =>
    s.clone() .> replace("\n", "\\n")

  fun apply(h: TestHelper) =>
    h.assert_eq[Bool](_matches, Glob.fnmatch(_glob, _path))

class \nodoc\ iso _TestFilter is UnitTest
  fun name(): String => "files/Glob.filter"

  fun apply(h: TestHelper) ? =>
    let m = Glob.filter(["12/a/Bcd"; "12/q/abd"; "34/b/Befd"], "*/?/B*d")
    h.assert_eq[USize](2, m.size())

    h.assert_eq[String](m(0)?._1, "12/a/Bcd")
    h.assert_array_eq[String](["12"; "a"; "c"], m(0)?._2)

    h.assert_eq[String](m(1)?._1, "34/b/Befd")
    h.assert_array_eq[String](["34"; "b"; "ef"], m(1)?._2)

class \nodoc\ iso _TestInvalidUtf8Name is UnitTest
  """
  A name that is not valid UTF-8 matches no pattern.
  """
  fun name(): String => "files/Glob invalid UTF-8 name"

  fun apply(h: TestHelper) ? =>
    let invalid = String.from_array([as U8: 'a'; 0xFF; 'c'])
    h.assert_false(Glob.fnmatchcase(invalid, "a*c"))
    h.assert_false(Glob.fnmatchcase(invalid, "a?c"))
    h.assert_false(Glob.fnmatchcase(invalid, "**"))

    let m = Glob.filter([invalid; "abc"], "a*c")
    h.assert_eq[USize](1, m.size())
    h.assert_eq[String]("abc", m(0)?._1)

class \nodoc\ iso _TestGlobInvalidUtf8Name is UnitTest
  """
  A file whose path below the root is not valid UTF-8 matches no pattern.
  """
  fun name(): String => "files/FilePath.glob invalid UTF-8 name"

  fun apply(h: TestHelper) ? =>
    let invalid = String.from_array([as U8: 'a'; 0xFF; 'c'])
    let invalid_dir = String.from_array([as U8: 'e'; 0xFF])
    let top =
      _FileHelper.make_files(
        h, ["abc"; invalid; "d/x"; invalid_dir + "/x"])?
    try
      let found = Glob.glob(top, "a*c")
      h.assert_eq[USize](1, found.size())
      h.assert_eq[String]("abc", Path.rel(top.path, found(0)?.path)?)

      let below = Glob.glob(top, "*/x")
      h.assert_eq[USize](1, below.size())
      h.assert_eq[String]("d/x", Path.rel(top.path, below(0)?.path)?)
    then
      h.assert_true(top.remove())
    end

class \nodoc\ iso _TestFilterNonAscii is UnitTest
  """
  A pattern with non-ASCII literal text matches names that contain that text.
  """
  fun name(): String => "files/Glob.filter non-ASCII pattern"

  fun apply(h: TestHelper) ? =>
    let m = Glob.filter(["café/x"; "cafe/y"], "café/*")
    h.assert_eq[USize](1, m.size())
    h.assert_eq[String]("café/x", m(0)?._1)
    h.assert_array_eq[String](["x"], m(0)?._2)

class \nodoc\ iso _TestLiteralPatternMatchesItself is Property[String]
  """
  A pattern without wildcards or brackets matches itself and nothing longer.
  """
  fun name(): String => "files/Glob.fnmatchcase literal pattern matches itself"

  fun gen(): Generator[String] =>
    Generators.unicode().filter(
      {(s) =>
        (s, not (s.contains("*") or s.contains("?") or s.contains("[")))
      })

  fun ref property(s: String, h: PropertyHelper) =>
    h.assert_true(Glob.fnmatchcase(s, s))
    h.assert_false(Glob.fnmatchcase(s + "x", s))
    h.assert_false(Glob.fnmatchcase(s + "\n", s))

class \nodoc\ iso _TestGlobNonAsciiName is UnitTest
  """
  A file whose name has non-ASCII characters matches a pattern with them.
  """
  fun name(): String => "files/FilePath.glob non-ASCII name"

  fun apply(h: TestHelper) ? =>
    let top = _FileHelper.make_files(h, ["café"; "cafe"])?
    try
      let found = Glob.glob(top, "café")
      h.assert_eq[USize](1, found.size())
      h.assert_eq[String]("café", Path.rel(top.path, found(0)?.path)?)
    then
      h.assert_true(top.remove())
    end

class \nodoc\ iso _TestFilterNewline is UnitTest
  """
  `**` matches a name that contains a newline.
  """
  fun name(): String => "files/Glob.filter newline in name"

  fun apply(h: TestHelper) ? =>
    let m = Glob.filter(["a\nb"; "ab"], "**")
    h.assert_eq[USize](2, m.size())
    h.assert_eq[String]("a\nb", m(0)?._1)
    h.assert_array_eq[String](["a\nb"], m(0)?._2)
    h.assert_eq[String]("ab", m(1)?._1)
    h.assert_array_eq[String](["ab"], m(1)?._2)

class \nodoc\ iso _TestGlobNewlineName is UnitTest
  """
  `**` matches a file whose name contains a newline.
  """
  fun name(): String => "files/FilePath.glob newline in name"

  fun apply(h: TestHelper) ? =>
    let top = _FileHelper.make_files(h, ["x\ny"; "xy"])?
    try
      let found = Glob.glob(top, "**")
      let names = Array[String]
      for fp in found.values() do
        names.push(Path.rel(top.path, fp.path)?)
      end
      h.assert_array_eq_unordered[String](["x\ny"; "xy"], names)
    then
      h.assert_true(top.remove())
    end

class \nodoc\ iso _TestGlob is UnitTest
  fun name(): String => "files/FilePath.glob"

  fun _rel(top: FilePath, files: Array[FilePath]): Array[String] ? =>
    let res = recover ref Array[String] end
    for fp in files.values() do
      res.push(Path.rel(top.path, fp.path)?)
    end
    res

  fun apply(h: TestHelper) ? =>
    let top = _FileHelper.make_files(h, ["a/1"; "a/2"; "b"; "c/1"; "c/4"])?
    try
      h.assert_array_eq_unordered[String](
        ["a/1"; "c/1"], _rel(top, Glob.glob(top, "*/1"))?)
      h.assert_array_eq_unordered[String](
        Array[String], _rel(top, Glob.glob(top, "1"))?)
    then
      h.assert_true(top.remove())
    end

class \nodoc\ iso _TestIGlob is UnitTest
  fun name(): String => "files/FilePath.iglob"

  fun _rel(top: FilePath, files: Array[FilePath]): Array[String] ? =>
    let res = recover ref Array[String] end
    for fp in files.values() do
      res.push(Path.rel(top.path, fp.path)?)
    end
    res

  fun apply(h: TestHelper) ? =>
    let top =
      _FileHelper.make_files(
        h, ["a/1"; "a/2"; "b"; "c/1"; "c/4"])?
    try
      let seen = Array[String]
      Glob.iglob(
        top,
        "*/1",
        {(f: FilePath, matches: Array[String]) =>
          try
            seen.push(matches(0)?)
            match matches(0)?
            | "a" =>
              h.assert_eq[String](
                Path.rel(top.path, f.path)?, "a/1")
            | "c" =>
              h.assert_eq[String](
                Path.rel(top.path, f.path)?, "c/1")
            else error
            end
          else
            h.fail("Unexpected match: " + f.path)
          end
        })
      h.assert_array_eq_unordered[String](["a"; "c"], seen)
    then
      h.assert_true(top.remove())
    end
