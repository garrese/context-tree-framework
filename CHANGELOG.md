# Changelog

All notable changes to the **ContextTree Framework** are tracked here. Detailed per-version release notes and agent migration guides live in [`releases/`](releases/).

## [1.3.0] — 2026-12-16

See full release notes and migration guide in [`releases/v1.3.0.md`](releases/v1.3.0.md).

- Added **`ct search [query]`** to `ct.py` and `ct.ps1`: layered content search (`agents`, `wiki`, `root`, `outputs`, `memos`, `input`, `input-raw`, `journal`, `workspace`; default `agents,wiki`) and metadata catalog (`description`, YAML `tags`, HTML `<meta keywords>`), with `--layers`, `--include`, `--deep`, `--all`, `--tag`, `--meta-only`, `-C`/`--context`, `--max-matches`, and `--limit` (default 20, `0` unlimited, reporting truncated totals).
- Clarified in templates and specifications (EN/ES) that `Archived/` exists solely for first-level navigation hygiene and does not imply obsolescence or discard; included `Archived/` (and `__Journal/`) by default in `ct search` and `ct journal` (active results ordered first in `search`) with `--not-archived`/`-NotArchived` to exclude them.
- Extended `--scope`/`-Scope` to accept multiple topics (comma-separated and/or repeatable) across `search`, `journal`, and `maintain`, and updated `ct context` partial topic lookup to prioritize active topics with fallback to `Archived/`.
- Refined autonomy level definitions (`explicit`, `coordinated`, `free`) without closed verb lists, allowing obvious fixes and maintenance under `coordinated` while always notifying the user and requiring confirmation for structural, destructive, or uncertain changes.

## [1.2.2] — 2026-12-08

See full release notes and migration guide in [`releases/v1.2.2.md`](releases/v1.2.2.md).

- Clarified operation in environments without script execution or CLI access (e.g., web or cloud agents operating through connectors): all framework rules and conventions—including loading the full `AGENTS.md` inheritance chain—still apply in full using available tools.
- Restricted autonomous threshold maintenance (`JOURNAL.md` rotation and archiving of `_Output/` and `__AI-Workspace/memos/`) specifically to environments capable of running scripts (avoiding assumptions about local vs. cloud script capability).
- Bumped `SKILL.md`, `ct.py`, and `ct.ps1` to `v1.2.2` for version parity with root `AGENTS.md` (no functional CLI changes).

## [1.2.1] — 2026-12-08

See full release notes and migration guide in [`releases/v1.2.1.md`](releases/v1.2.1.md).

- Clarified two-zone write targeting in `AGENTS.md` and companion AGENTS (`AGENTS_<slug>.md`): `# Working Context` / `# Contexto de trabajo` (`free`) is the default destination for all agent writes, including general user requests to write/add/update in `AGENTS.md` (even for rules, decisions, or preferences).
- Restricted agent edits to `# Curated Context` / `# Contexto curado` (`explicit`) strictly to explicit user instructions targeting that zone (or explicit confirmation), clarifying that asking to edit `AGENTS.md` is not equivalent to authorizing edits to `# Curated Context`.
- Bumped `SKILL.md`, `ct.py`, and `ct.ps1` to `v1.2.1` for version parity with root `AGENTS.md` (no functional CLI changes).

## [1.2.0] — 2026-12-06

See full release notes and migration guide in [`releases/v1.2.0.md`](releases/v1.2.0.md).

- Removed `split(A, B)` as a general autonomy level; kept three clean levels (`explicit`, `coordinated`, `free`), with `AGENTS.md` and companion AGENTS (`AGENTS_<slug>.md` / ES: `AGENTS anexo`) divided into `# Curated Context` / `# Working Context` (`# Contexto curado` / `# Contexto de trabajo`) included directly in the root templates.
- Clarified that the root `# ContextTree Framework` block has `explicit` autonomy and can be customized directly (or via `# Curated Context`), removing scattered "default / overridable" clutter and tightening prose.
- Added open-ended proactive guidance for `# Working Context`, tightened `AGENTS.md` `description` frontmatter to avoid meta-phrases, restored soft vs. exact resource references (excluding `_Topics/`), and generalized internal subfolder `AGENTS.md` visibility rules.
- Added on-demand working **memos** in `__AI-Workspace/memos/` (`YYMMDD <name>.md`, `free`, archived > 25 → 15 into `memos/Archived/`, never auto-deleted), proactive `_Input/_INDEX.md` (`free`), and renamed wiki `INDEX.md` to `_HOME.md`.
- Switched `JOURNAL.md` to reverse chronological order (*prepend* at top: newest dates and entries first).
- Updated `ct.py` and `ct.ps1` to `v1.2.0` with `ct topics` (`--recursive`/`-Recursive`, `--archived`/`-Archived`), memo listing in `context` and archiving (> 25 → 15) in `check`/`maintain`, and order-independent newest-first journal rotation.

## [1.1.0] — 2026-12-02

See full release notes and migration guide in [`releases/v1.1.0.md`](releases/v1.1.0.md).

- Removed numeric folder prefixes (`_0`..`_6`) in favor of a 3+3 grouping: auxiliary folders with `__` (`__AI-Workspace`, `__Journal`, `__Wiki`) and primary workflow folders with `_` (`_Input`, `_Output`, `_Topics`).
- Merged `_Raw` into `_Input` (`explicit` by default).
- Replaced ad-hoc autonomy descriptions with 3 common English levels (`explicit`, `coordinated`, `free`) plus compositional `split(A, B)` (`# <Level A> Notes` / `# <Level B> Notes` in `AGENTS.md`).
- Removed the "Node resource map" section from `AGENTS.md` and simplified the root template to the framework block alone (`# ContextTree Framework` / `# Framework ContextTree`).
- Updated `ct.py` and `ct.ps1` to `v1.1.0` with backward-compatible prefix matching (`__`, `_`, and legacy `_0`..`_6`) and a release-notes link on version mismatch.

## [1.0.0] — 2026-11-30

First stable release of the ContextTree Framework (`context-tree-framework`).

### Structure & Conventions
- Simplified canonical folders to single-digit prefixes **`_0`..`_6`** (`_0 Journal`, `_1 AI-Workspace`, `_2 Wiki`, `_3 Raw`, `_4 Input`, `_5 Output`, `_6 Topics`) — placing the lazily created `_0 Journal` first so it never breaks the visual sequence — and removed `Apps` (topic-specific drafts, final documents, media, scripts, and tools live freely in the topic root; larger applications live externally and are referenced in `AGENTS.md`).
- Added canonical optional **`TODO.md`** per node (lazy creation, open format, free agent collaboration with user, removing completed items instead of accumulating history).
- Shortened file and topic date prefixes from `YYYYMMDD` to **`YYMMDD`** (`YYMMDD [<ID>] <Short name>`, `YYMMDD hhmm <name>.<ext>`, `YYMMDD-YYMMDD journal.md`), while preserving ISO-8601 `# YYYY-MM-DD` inside `JOURNAL.md` and `Archived/YYYY/`.
- Lowered `_5 Output/` active rotation threshold from 50 to **25 active files**, archiving the oldest to keep **~15 visible**.

### Directives & Metadata
- Added **metadata headers** for AI-generated documents (`.md` YAML frontmatter and `.html` `<meta>` tags in `<head>`): in `_5 Output/`, `description` and `model` (free-form indicative name or `default` if unknown) are required and `tags`/`keywords` are optional (each implementation decides whether to organize tags or leave them free-form); in `AGENTS.md` and `AGENTS_<slug>.md`, YAML frontmatter `description` describes the topic or companion scope; in `_2 Wiki/` and the topic root, adding `description` is a soft good practice.
- Formalized **`AGENTS.md` node resource mapping** and **soft vs. exact references** (use abstract topic references for living knowledge like `_2 Wiki/`, and literal paths only for stable entry points/executables).
- Restructured root `AGENTS.md` template: removed redundant global load warning, placed the ContextTree Framework block first (with discreet version + repository link and purpose/habit-shift summary), and moved Global Preferences and Root Resources to the bottom.
- Merged the Agent Autonomy Matrix into Section 2 of the specification and dropped `-v1` from specification filenames (`references/specification.md` and `references/specification.es.md`).

### Core CLI (`ct.py` & `ct.ps1`)
- Added **`maintain`** subcommand (`--dry-run` / `-DryRun`, `--scope` / `-Scope`) to automatically rotate oversized `JOURNAL.md` files into `_0 Journal/YYMMDD-YYMMDD journal.md` and archive oldest `_5 Output/` files keeping 15 active.
- Updated **`context`** to print the target node's `TODO.md` when present.
- Fixed multi-instance root resolution order to prioritize upward detection from script location / `cwd` before `~/.context-tree.json`.
- Added CLI `--version` / `-Version` (`1.0.0`) and version-mismatch detection against root `AGENTS.md` in `check`.
