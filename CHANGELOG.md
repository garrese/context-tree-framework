# Changelog

All notable changes to the **ContextTree Framework** are documented in this file.

## [1.0.0] — 2026-11-30

First stable release of the ContextTree Framework (`context-tree-framework`).

### Structure & Conventions
- Simplified canonical folders from `_00.._07` to `_00.._06` by removing `_01 Apps/` (topic-specific scripts, templates, and mini-tools live in regular subfolders at the topic root; larger applications live externally and are referenced in `AGENTS.md`).
- Added canonical optional **`TODO.md`** per node (lazy creation, open format, free agent collaboration with user, removing completed items instead of accumulating history).
- Shortened file and topic date prefixes from `YYYYMMDD` to **`YYMMDD`** (`YYMMDD [<ID>] <Short name>`, `YYMMDD hhmm <name>.<ext>`, `YYMMDD-YYMMDD journal.md`), while preserving ISO-8601 `# YYYY-MM-DD` inside `JOURNAL.md` and `Archived/YYYY/`.
- Lowered `_05 Output/` active rotation threshold from 50 to **25 active files**, archiving the oldest to keep **~15 visible**.

### Directives & Metadata
- Added **metadata headers** for AI-generated content documents (`.md` YAML frontmatter and `.html` `<meta>` tags in `<head>`) with `description` (required), `model` (optional, free-form indicative name), and `tags`/`keywords` (optional) for fast progressive disclosure.
- Formalized **`AGENTS.md` node resource mapping** guidelines (what to include vs. what belongs in `TODO.md`, `JOURNAL.md`, or `AGENTS_<slug>.md`).
- Restructured root `AGENTS.md` template: removed redundant global load warning, placed the ContextTree Framework block first (with discreet version + repository link and purpose/habit-shift summary), and moved Global Preferences and Root Resources to the bottom.
- Dropped `-v1` from specification filenames (`references/specification.md` and `references/specification.es.md`) for stable URLs across releases.

### Core CLI (`ct.py` & `ct.ps1`)
- Added **`maintain`** subcommand (`--dry-run` / `-DryRun`, `--scope` / `-Scope`) to automatically rotate oversized `JOURNAL.md` files into `_02 Journal/YYMMDD-YYMMDD journal.md` and archive oldest `_05 Output/` files keeping 15 active.
- Updated **`context`** to print the target node's `TODO.md` when present.
- Fixed multi-instance root resolution order to prioritize upward detection from `cwd` / script location before `~/.context-tree.json`.
- Added CLI `--version` / `-Version` (`1.0.0`) and version-mismatch detection against root `AGENTS.md` in `check`.
