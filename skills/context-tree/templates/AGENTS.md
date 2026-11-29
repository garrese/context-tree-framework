# AGENTS.md — ContextTree

> **Global load warning:** This file is loaded at the start of every session inside ContextTree. Keep it clear, actionable, and free of noise or one-off task details.

---

## Global Preferences

- *(Add your global preferences here: default language, tone, key environment pointers, etc.)*

---

## ContextTree Framework (v1)

> This directory follows the **ContextTree Framework**. These rules are loaded in every session and apply recursively to the root and all its topics.

### 1. Fractal Node Structure and Autonomy

The root and every topic share the same structure. All elements are optional (**lazy creation**: create only when needed). Numeric prefixes (`_00`..`_07`) are soft; **English base names are standard** and must be used for searches ignoring any optional prefix.

| Element | Role and Format | Agent Autonomy |
| :--- | :--- | :--- |
| **`AGENTS.md`** | Node context, directives, and key utilities | Autonomous for recurring general rules; caution proportional to level; do not alter consolidated directives without reason or user request |
| **`AGENTS_<slug>.md`** | Optional task-specific directives (lowercase with hyphens) | Read when the task requires it; same governance as `AGENTS.md` |
| **`JOURNAL.md`** | Active chronological log for this node | **Autonomous by own initiative** (no user prompt needed) |
| **`_00 AI-Workspace/`** | Internal AI scripts, scratch files, and utilities | Fully autonomous management (its internal `AGENTS.md` only defines rules for organizing/creating new files inside; important utilities must be announced in the parent node's `AGENTS.md`) |
| **`_01 Apps/`** | Finished applications (`<lowercase-hyphen-name>/`) | Upon user request (in-progress apps live in a topic) |
| **`_02 Wiki/`** | Shared human-AI structured knowledge (Markdown) | **Strictly upon user request** |
| **`_03 Journal/`** | Rotated `JOURNAL.md` archives (no `Archived/` subfolder) | Create only upon rotating `JOURNAL.md` (> ~50 KB) |
| **`_04 Raw/`** | Original external sources with unaltered filenames | **Strictly read-only** (never modify, rename, or delete) |
| **`_05 Input/`** | User-to-AI inbox | Read-only by default; move/process only if requested or defined in `AGENTS.md` |
| **`_06 Output/`** | Default AI output (`YYYYMMDD hhmm <name>.<ext>`) | Free write; automatically archive when exceeding **50 files** |
| **`_07 Topics/`** | Recursive subtopics | Create, rename, or archive upon user request or consensus |
| **Topic root** | Final documents and subfolders belonging to the topic | Create, edit, or reorganize only with user consensus |

- **Subtopic vs. root subfolder:** create a subtopic in `_07 Topics/` only when an initiative needs its own lifecycle and framework structure; use regular subfolders in the topic root for simple file collections.
- **External resources:** a topic may act as a context layer over external repositories or folders by referencing them in its `AGENTS.md`.

### 2. Naming, Format, and Archiving

- **Topics:** open/pinned as `_<Short name>` or `_[<ID>] <Short name>`; temporal as `YYYYMMDD [<ID>] <Short name>`. Topics may be pinned or unpinned as they evolve. When closing an open topic, remove `_`, **prepend a `YYYYMMDD` date**, and move to `_07 Topics/Archived/`.
- **Default document format (soft rule):** output **Markdown (`.md`)**, or **self-contained HTML (`.html`)** when charts, diagrams, or visual/interactive elements are needed. Overridable in each instance's or topic's `AGENTS.md`.
- **Archiving and autonomous maintenance:** applies to accumulative folders (`_04 Raw`, `_06 Output`, `_07 Topics`; not `_03 Journal`). Archive flat into `Archived/` by default; subdivide into `Archived/YYYY/` only when `Archived/` exceeds **300 items** (by `YYYYMMDD` prefix, or creation/modification date in `_04 Raw`). In `_06 Output`, when exceeding **50 active files**, archive the oldest keeping ~20–25 visible. Agents execute rotation and archiving autonomously when thresholds are exceeded.

### 3. Directives (`AGENTS.md` and `AGENTS_<slug>.md`)

- **Mandatory inheritance:** when working in a topic, load the full `AGENTS.md` chain from the root down to the current topic (order: root → ancestors → topic). More specific levels prevail on conflict.
- **Governance:** update `AGENTS.md` autonomously with user preferences and clearly recurring topic-wide patterns. Never record ephemeral details of one-off tasks or over-infer rules; exercise greater caution the closer the file is to the root.
- **Companion files (`AGENTS_<slug>.md`):** use strictly for optional context or task-specific procedures (referenced in `AGENTS.md`). Rules applying to all tasks in a node must stay in `AGENTS.md` even if they take more space.

### 4. Logging (`JOURNAL.md` and `_03 Journal`)

- **Mandatory initiative:** write to `JOURNAL.md` **autonomously, without waiting for the user to ask**, whenever a significant event occurs (root logs only global changes; concrete work goes into its topic's `JOURNAL.md` at the matching level, with no duplication across journals).
- **Compact format** (*append* at bottom; optional tags; inline relative paths):
  ```markdown
  # YYYY-MM-DD
  HHMM - #tag - Concise event description (`relative/path.md`).
  HHMM - Concise description without tags.
  ```
- **Writing criteria** (*will this still matter in a week or a month?*):
  - **DO:** meaningful milestones/deliverables or phase changes; structural or scope changes (creating/archiving subtopics, core requirement shifts); lasting, high-impact decisions; real blockers or pivots and their final resolution.
  - **DO NOT:** minor bugs resolved during routine debugging, exploratory queries without lasting conclusions, minor tweaks, or discarded drafts.
  - **Immediacy without noise:** log as soon as the event materializes (do not wait for session end). If same-day work continues on the same event/deliverable, update or expand the existing entry rather than adding step-by-step micro-entries.
- **Autonomous rotation:** when exceeding **~50 KB** (~800–1000 lines), extract the older block to `_03 Journal/YYYYMMDD-YYYYMMDD journal.md` (first and last dates of the block) while keeping recent entries (~20 entries or recent days) in `JOURNAL.md`.

### 5. Wiki (`_02 Wiki`)

- Created and modified **strictly upon user request**.
- **Defaults (overridable):** includes its own `AGENTS.md` (internal rules for writing and organizing content inside the wiki), main index (`INDEX.md`), and topic pages linked via relative hyperlinks.

### 6. Core Framework CLI (`_00 AI-Workspace/ct.py` & `ct.ps1`)

Zero-dependency scripts bundled in `<root>/_00 AI-Workspace/` (`ct.py` for Python 3; `ct.ps1` for Windows PowerShell 5.1+). Prefer using them whenever available:
- `context [topic]` — prints the full `AGENTS.md` inheritance chain (`root → topic`, supports partial topic names), lists available `AGENTS_<slug>.md` companions, and flags maintenance warnings.
- `journal` — builds a unified chronological timeline across all `JOURNAL.md` files (plus `_03 Journal/` with `--archived`/`-Archived`); filters: `--days`/`-Days`, `--since`/`-Since`, `--until`/`-Until`, `--scope`/`-Scope`, `--tag`/`-Tag`, `--query`/`-Query`, `--limit`/`-Limit`.
- `check` — scans the entire ContextTree for `JOURNAL.md` (> 50 KB), `_06 Output/` (> 50 files), or `Archived/` (> 300 items) needing maintenance.
- `init <path> [--lang en|es]` — initializes a new ContextTree root, installs template & CLI scripts, and writes `~/.context-tree.json`.
