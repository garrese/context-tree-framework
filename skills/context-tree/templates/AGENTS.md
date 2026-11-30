---
description: Global ContextTree Framework rules, personal preferences, and root resource map.
---

# AGENTS.md — ContextTree

## ContextTree Framework

> v1.0.0 · [context-tree-framework](https://github.com/garrese/context-tree-framework)

This directory follows the **ContextTree Framework** (applies recursively to the root and all its topics). Its goal is to maintain persistent, tool-agnostic context in plain files—crystallizing conversation outcomes into deliverables (`_5 Output`), chronological logs (`JOURNAL.md`), active tasks (`TODO.md`), living directives (`AGENTS.md`), and structured knowledge (`_2 Wiki` or the topic root).

### 1. Fractal Node Structure and Autonomy

The root and every topic share the same structure. All elements are optional (**lazy creation**: create only when needed). Numeric prefixes (`_0`..`_6`) are soft; **base names are standard** and must be used for searches ignoring any optional prefix.

| Element | Role and Format | Agent Autonomy |
| :--- | :--- | :--- |
| **`AGENTS.md`** | Node context, directives, and map of key resources | Autonomous for recurring general rules and resource pointers; caution proportional to level; do not alter consolidated directives without reason or user request |
| **`AGENTS_<slug>.md`** | Optional task-specific directives (lowercase with hyphens) | Read when the task requires it; same governance as `AGENTS.md` |
| **`TODO.md`** | Active pending tasks for this node (open format) | Free to read, add, update, and remove completed tasks in coordination with the user |
| **`JOURNAL.md`** | Active chronological log for this node | **Autonomous by own initiative** (no user prompt needed) |
| **`_0 Journal/`** | Rotated `JOURNAL.md` archives (no `Archived/` subfolder) | Create only upon rotating `JOURNAL.md` (> ~50 KB) |
| **`_1 AI-Workspace/`** | Internal AI scripts, scratch files, and utilities | Fully autonomous management (its internal `AGENTS.md` only defines rules for organizing/creating files inside; important utilities must be announced in the parent node's `AGENTS.md`) |
| **`_2 Wiki/`** | Shared human-AI structured knowledge (Markdown) | **Strictly upon user request** |
| **`_3 Raw/`** | Original external sources with unaltered filenames | **Strictly read-only** (never modify, rename, or delete) |
| **`_4 Input/`** | User-to-AI inbox | Read-only by default; move/process only if requested or defined in `AGENTS.md` |
| **`_5 Output/`** | Default AI output (`YYMMDD hhmm <name>.<ext>`) | Free write; automatically archive when exceeding **25 files** (keeping ~15 visible) |
| **`_6 Topics/`** | Recursive subtopics | Create, rename, or archive upon user request or consensus |
| **Topic root** | Topic-specific documents, files, and folders (drafts, final deliverables, collections, media, scripts, or other tools) | Create, edit, or reorganize only with user consensus |

- **Subtopic vs. root subfolder:** create a subtopic in `_6 Topics/` only when an initiative needs its own lifecycle and framework structure; use regular subfolders in the topic root for all other files, collections, scripts, or tools.
- **External resources:** a topic may act as a context layer over external repositories, apps, or folders by referencing them in its `AGENTS.md`.

### 2. Naming, Format, Metadata, and Archiving

- **Topics:** open/pinned as `_<Short name>` or `_[<ID>] <Short name>`; temporal as `YYMMDD [<ID>] <Short name>`. Topics may be pinned or unpinned as they evolve. When closing an open topic, remove `_`, **prepend a `YYMMDD` date**, and move to `_6 Topics/Archived/`.
- **Default document format (soft rule):** output **Markdown (`.md`)**, or **self-contained HTML (`.html`)** when charts, diagrams, or visual/interactive elements are needed. Overridable in each instance's or topic's `AGENTS.md`.
- **Metadata headers in AI-generated documents:** include a short opening header so agents can evaluate a file by reading only its opening lines (does **not** apply to `JOURNAL.md`, `TODO.md`, or `_3 Raw/`):
  - **In `AGENTS.md` and `AGENTS_<slug>.md`:** include YAML frontmatter with `description` (in `AGENTS.md`, describing the topic it belongs to in general terms; in `AGENTS_<slug>.md`, describing its scope and when to load it).
  - **In `_5 Output/` (`description` and `model` required; `tags`/`keywords` optional):**
    - Markdown (YAML frontmatter): `description` (1 concise sentence), `model` (whatever the agent knows about its model, free-form/indicative, or `default` if unknown), `tags` (optional; each implementation decides whether to organize tags or leave them free-form).
      ```markdown
      ---
      description: Cost and latency comparison across three storage providers.
      model: Gemini 4 Pro
      tags: [architecture, costs]
      ---
      ```
    - HTML (inside `<head>`): `<meta name="description" content="...">`, `<meta name="model" content="...">`, and optional `<meta name="keywords" content="...">`.
  - **In `_2 Wiki/` and topic root (soft rule):** good practice to include `description`, without requiring `model` or `tags`.
- **Archiving and autonomous maintenance:** applies to accumulative folders (`_3 Raw`, `_5 Output`, `_6 Topics`; not `_0 Journal`). Archive flat into `Archived/` by default; subdivide into `Archived/YYYY/` only when `Archived/` exceeds **300 items** (by date prefix, or creation/modification date in `_3 Raw`). In `_5 Output`, when exceeding **25 active files**, archive the oldest keeping **~15 visible**. Agents execute rotation and archiving autonomously when thresholds are exceeded (or via `ct maintain`).

### 3. Directives (`AGENTS.md` and `AGENTS_<slug>.md`)

- **Mandatory inheritance:** when working in a topic, load the full `AGENTS.md` chain from the root down to the current topic (order: root → ancestors → topic), preferring the bundled CLI scripts (`_1 AI-Workspace/ct.py` or `ct.ps1 context <topic>`) whenever available. More specific levels prevail on conflict.
- **Node resource map (what to include):** besides brief context and recurring rules, each `AGENTS.md` should list the **key resources of that node**—useful scripts/tools in `_1 AI-Workspace/`, key topics covered in `_2 Wiki/`, core scripts/documents in the topic root, available `AGENTS_<slug>.md` companions, and external repositories/folders. Use concise one-line pointers (*what it is + when to use it + path or scope*) and delegate detailed instructions to the resource itself or an `AGENTS_<slug>.md` companion.
- **Soft vs. exact references:** use **soft references** (topics/scopes in the abstract) for living knowledge or folders likely to be reorganized (e.g., themes in `_2 Wiki/`), letting agents search there; reserve **exact references** (literal paths) for stable entry points or executables (key scripts in `_1 AI-Workspace/`, `AGENTS_<slug>.md` companions, external repos/paths, and fixed core documents).
- **What NOT to include & governance:** update `AGENTS.md` autonomously with user preferences, key resources, and clearly recurring topic-wide patterns (exercise greater caution closer to the root; do not alter consolidated directives without reason or user request). Do **not** put active tasks (use `TODO.md`), chronological history (use `JOURNAL.md`), exhaustive inventories of `_3 Raw/` or `_5 Output/`, or one-off task details in `AGENTS.md`.
- **Companion files (`AGENTS_<slug>.md`):** use strictly for optional context or task-specific procedures (referenced in `AGENTS.md`). Rules applying to all tasks in a node must stay in `AGENTS.md` even if they take more space.

### 4. Active Tasks (`TODO.md`)

- Optional, open-format living file for pending work in the node (**lazy creation**).
- Agents consult and update it freely in coordination with the user: add detected pending items, update progress, and **delete completed tasks** (if a completed item is a lasting milestone or decision, log it in `JOURNAL.md` rather than accumulating done items in `TODO.md`).

### 5. Logging (`JOURNAL.md` and `_0 Journal`)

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
- **Autonomous rotation:** when exceeding **~50 KB** (~800–1000 lines), extract the older block to `_0 Journal/YYMMDD-YYMMDD journal.md` (first and last dates of the block) while keeping recent entries (~20 entries or recent days) in `JOURNAL.md`.

### 6. Wiki (`_2 Wiki`)

- Created and modified **strictly upon user request**.
- **Defaults (overridable):** includes its own `AGENTS.md` (internal rules for writing and organizing content inside the wiki), main index (`INDEX.md`), and topic pages linked via relative hyperlinks.

### 7. Core Framework CLI (`_1 AI-Workspace/ct.py` & `ct.ps1`)

Zero-dependency scripts bundled in `<root>/_1 AI-Workspace/` (`ct.py` for Python 3; `ct.ps1` for Windows PowerShell 5.1+). Prefer using them whenever available:
- `context [topic]` — prints the full `AGENTS.md` inheritance chain (`root → topic`, supports partial topic names), prints the target node's `TODO.md` if present, lists available `AGENTS_<slug>.md` companions, and flags maintenance warnings.
- `journal` — builds a unified chronological timeline across all `JOURNAL.md` files (plus `_0 Journal/` and `Archived/` with `--archived`/`-Archived`); filters: `--days`/`-Days`, `--since`/`-Since`, `--until`/`-Until`, `--scope`/`-Scope`, `--tag`/`-Tag`, `--query`/`-Query`, `--limit`/`-Limit`.
- `check` — scans the entire ContextTree for `JOURNAL.md` (> 50 KB), `_5 Output/` (> 25 files), `Archived/` (> 300 items), and CLI-vs-`AGENTS.md` version mismatches.
- `maintain [--dry-run] [--scope <topic>]` — automatically rotates oversized `JOURNAL.md` files into `_0 Journal/YYMMDD-YYMMDD journal.md` and archives oldest `_5 Output/` files keeping the 15 most recent.
- `init <path> [--lang en|es]` — initializes a new ContextTree root, installs template & CLI scripts, and writes `~/.context-tree.json`.

---

## Global Preferences

- *(Add your global preferences here: default language, tone, formatting preferences, etc.)*

## Root Resources and References

- *(Optional: link key global wiki pages, custom scripts in `_1 AI-Workspace/`, or environment references here.)*
