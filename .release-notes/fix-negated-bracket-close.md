## Fix `]` right after `[!` closing a bracket expression

In a pattern, a `]` right after `[!` now belongs to the bracket expression, as a `]` right after `[` already did. Before, that `]` closed the bracket expression, so the pattern matched the wrong names, and often matched none at all. For example, `Glob.fnmatchcase("a", "[!]]")` and `Glob.fnmatchcase(")", "[!]x[ab]")` were `false` and are now `true`. A `[!]` with no closing `]` now matches the literal text `[!]`.
