## Fix patterns with non-ASCII characters never matching

A pattern that contained a non-ASCII character outside a `[...]` bracket expression never matched anything. For example, `Glob.fnmatchcase("café", "café")` was `false`, and `Glob.glob` found nothing for the pattern `café` even when a file with that name existed. A non-ASCII character in a pattern now matches the same character in a name.
