## Speed up `filter` for short lists of names

`Glob.filter` is now faster when it gets fewer than 50 names. Before, `filter` always JIT-compiled its pattern. A JIT compile takes more time than it saves when the pattern runs against only a few names. Now `filter` uses JIT only for 50 names or more. In one measurement, filtering lists of 10 names, 100,000 names in total, took about 200 milliseconds before and about 70 milliseconds now.
