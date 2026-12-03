## Speed up `fnmatch` and `fnmatchcase`

`Glob.fnmatch` and `Glob.fnmatchcase` are now several times faster. Each call compiles its pattern and matches one name with it. Before, each call also JIT-compiled the pattern, and the JIT compile took more time than the single match saved. In one measurement, 100,000 calls to `Glob.fnmatchcase` took about 2.0 seconds before and about 0.3 seconds now.
