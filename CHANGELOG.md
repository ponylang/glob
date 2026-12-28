# Change Log

All notable changes to this library will be documented in this file. This project adheres to [Semantic Versioning](http://semver.org/) and [Keep a CHANGELOG](http://keepachangelog.com/).

## [unreleased] - unreleased

### Fixed


### Added


### Changed

- Update to work with ponyc 0.79.0 ([PR #107](https://github.com/ponylang/glob/pull/107))

## [3.0.0] - 2026-12-03

### Fixed

- Fix `]` right after `[!` closing a bracket expression ([PR #92](https://github.com/ponylang/glob/pull/92))
- Fix patterns with non-ASCII characters never matching ([PR #94](https://github.com/ponylang/glob/pull/94))
- Fix how patterns match names that contain a newline ([PR #95](https://github.com/ponylang/glob/pull/95))
- Reduce memory use of `fnmatch`, `fnmatchcase`, `filter`, `glob`, and `iglob` ([PR #96](https://github.com/ponylang/glob/pull/96))
- Fix bracket expressions that contain POSIX class syntax or a reversed range ([PR #98](https://github.com/ponylang/glob/pull/98))
- Speed up `fnmatch` and `fnmatchcase` ([PR #99](https://github.com/ponylang/glob/pull/99))
- Speed up `filter` for short lists of names ([PR #101](https://github.com/ponylang/glob/pull/101))

### Changed

- Stop matching names and paths that are not valid UTF-8 ([PR #90](https://github.com/ponylang/glob/pull/90))
- Update ponylang/regex dependency to 3.0.0 ([PR #90](https://github.com/ponylang/glob/pull/90))
- Require ponyc 0.78.0 or later ([PR #102](https://github.com/ponylang/glob/pull/102))

## [2.0.0] - 2026-10-14

### Changed

- Update to work with ponyc 0.76.0 ([PR #84](https://github.com/ponylang/glob/pull/84))

## [1.0.7] - 2024-12-05

### Changed

- Update ponylang/regex Dependency ([PR #49](https://github.com/ponylang/glob/pull/48))

## [1.0.6] - 2022-02-26

### Fixed

- Update to work with PonyTest change introduced in 0.49.0 ([PR #31](https://github.com/ponylang/glob/pull/31))

### Changed

- Update to work with object capabilities changes in Pony 0.49.0 ([PR #30](https://github.com/ponylang/glob/pull/30))

## [1.0.5] - 2022-01-16

### Fixed

- Update to work with Pony 0.46.0 ([PR #28](https://github.com/ponylang/glob/pull/28))

## [1.0.4] - 2021-09-03

### Fixed

- Update to work with ponyc 0.44.0 ([PR #23](https://github.com/ponylang/glob/pull/23))

## [1.0.3] - 2021-05-04

### Fixed

- Update regex dependency ([PR #22](https://github.com/ponylang/glob/pull/22))

## [1.0.2] - 2021-02-08

## [1.0.1] - 2020-11-21

### Changed

- Update ponylang/regex dependency to version 1.1.0 ([PR #19](https://github.com/ponylang/glob/pull/19))

## [1.0.0] - 2019-09-01

### Added

- Initial version

