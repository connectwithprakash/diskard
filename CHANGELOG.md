# Changelog

## [1.0.0](https://github.com/connectwithprakash/diskard/compare/v0.3.0...v1.0.0) (2026-12-29)


### CLI and terminal interface

* Use configured scan risk and minimum size in interactive sessions. Use `diskard interactive` for filtered sessions. The `-i` shortcut rejects subcommands and JSON requires `scan`.
* Keep ignored descendants safe from enclosing cleanup candidates. Check age across the tree for built-in findings. Invalid sizes and overflowing durations return errors.
* Refuse cleanup through symbolic links, report incomplete cleanup with a failing exit status and preserve existing configuration during initialization.
* Restore terminal state on errors and skip symbolic links when drilling into results.

### Rust libraries

* When upgrading from 0.3, update exhaustive Inventory literals and patterns for the new groups and categories fields. Use `..Default::default()` for remaining fields during construction and `..` when matching.
* Inspect scoped file counts and bytes by category on Unix. Observe counted files using `inventory::scan_with_files`.
* Group system and developer paths with `artifacts::group` and rank eligible npm cache entries with `planning::Suggestions`. Neither operation authorizes deletion.
* Review the [1.0 migration guide](https://github.com/connectwithprakash/diskard/blob/main/docs/v1.0.md) for path requirements, estimates and the three-package upgrade. The Mac app has its own approval and distribution steps.

## [0.3.0](https://github.com/connectwithprakash/diskard/compare/v0.2.0...v0.3.0) (2026-12-14)


### Features

* **core:** measure scoped storage and verify sandboxed Mac access ([2bf255c](https://github.com/connectwithprakash/diskard/commit/2bf255cd1c4d119e1e10b3446865c18ba7236603))


### Bug Fixes

* **ci:** exclude component prefix from release tags ([739b69b](https://github.com/connectwithprakash/diskard/commit/739b69bf7c719d4b190658fc77a2adcc6c555e19))
* separate planned, trashed and deleted bytes in terminal reports ([df2fdf6](https://github.com/connectwithprakash/diskard/commit/df2fdf64cca51f763bb2bb225680e6c074031c58))

## [0.2.0](https://github.com/connectwithprakash/diskard/compare/diskard-v0.1.2...diskard-v0.2.0) (2026-02-19)


### Features

* add -i flag as shortcut for interactive TUI mode ([d70bf23](https://github.com/connectwithprakash/diskard/commit/d70bf2371eb135b7934cce82326675a3038b487e))
* add interactive TUI, shell completions, and comprehensive tests ([4fd4099](https://github.com/connectwithprakash/diskard/commit/4fd40993d29bc9aa7a8f96f7a786414828ce0889))
* add recognizers, category filter, sort, and age filter ([484e284](https://github.com/connectwithprakash/diskard/commit/484e2841f992174ac57fdf3106ca89be9e53dd27))
* initial project scaffold for diskard ([eef7cbf](https://github.com/connectwithprakash/diskard/commit/eef7cbfe8541aee2b92f6dff1c25ef86a08ee414))
* **tui:** add drill-down directory inspector ([#1](https://github.com/connectwithprakash/diskard/issues/1)) ([64510e1](https://github.com/connectwithprakash/diskard/commit/64510e1bcba4354159df6531015116f218967421))


### Bug Fixes

* rustfmt formatting and update README with install/completions docs ([eb60617](https://github.com/connectwithprakash/diskard/commit/eb6061708aa7c47dd2ad1a60d354a719f5264454))
