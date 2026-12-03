## Fix how patterns match names that contain a newline

`**` did not match a newline, and a name with one extra newline at the end matched a pattern without it. Now `**` matches a newline like any other character, and a pattern must match the whole name. `Glob.fnmatchcase("a\nb", "**")` was `false` and is now `true`. `Glob.glob` with the pattern `**` now finds a file whose name contains a newline. `Glob.fnmatchcase("abc\n", "abc")` was `true` and is now `false`.
