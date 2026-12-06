---
description: Global ContextTree Framework rules and personal preferences.
---

# ContextTree Framework

> v1.1.0 · [context-tree-framework](https://github.com/garrese/context-tree-framework)

This directory follows the **ContextTree Framework** (applies recursively to the root and all its topics). Its goal is to maintain persistent, tool-agnostic context in plain files—crystallizing conversation outcomes into deliverables (`_Output`), chronological logs (`JOURNAL.md`), active tasks (`TODO.md`), living directives (`AGENTS.md`), and structured knowledge (`__Wiki` or the topic root).

## 1. Fractal Node Structure and Autonomy

The root and every topic share the same structure. All elements are optional (**lazy creation**: create only when needed). Prefixes (`__` for auxiliary folders at the top, `_` for primary workflow folders below) are soft; **base names are standard** and must be used for searches ignoring any optional prefix (including legacy numeric prefixes).

**Autonomy levels** (overridable globally in root `AGENTS.md` or locally per topic):
- **`explicit`**: create, edit, or delete only upon explicit user request or prior confirmation.
- **`coordinated`**: apply changes when clearly agreed or strongly implied in the conversation without formal sign-off, **always notifying the user** of what changed.
- **`free`**: full autonomy to create, update, organize, rotate, and clean up on own initiative.

| Element | Role and Format | Default Autonomy |
| :--- | :--- | :--- |
| **`AGENTS.md`** | Node context and recurring directives | `explicit` zone + `free` zone |
| **`AGENTS_<slug>.md`** | Optional task-specific directives (lowercase with hyphens; load on demand) | `explicit` zone + `free` zone |
| **`TODO.md`** | Active pending tasks for this node (open format) | `coordinated` |
| **`JOURNAL.md`** | Active chronological log for this node (rotates into `__Journal/` > ~50 KB) | `free` |
| **`__AI-Workspace/`** | Internal AI scripts, scratch files, and utilities | `free` |
| **`__Wiki/`** | Shared human-AI structured knowledge (Markdown) | `coordinated` |
| **`_Input/`** | User-provided input material and original external sources; includes `_INDEX.md` briefly describing its contents | `explicit` (`_INDEX.md`: `free`) |
| **`_Output/`** | Default AI output (`YYMMDD hhmm <name>.<ext>`); auto-archives > **25 files** (keeping ~15 visible) | `coordinated` |
| **`_Topics/`** | Recursive subtopics | `coordinated` |
| **Topic root** | Topic-specific documents, files, and folders (drafts, final deliverables, collections, media, scripts, or other tools) | `coordinated` |

- **`_Input/_INDEX.md` (proactive `free`):** since original files in `_Input/` lack AI metadata headers, agents proactively create and maintain `_Input/_INDEX.md` with a brief description of the folder's documents and structure (never altering/renaming original files or archiving `_INDEX.md`).
- **Subtopic vs. root subfolder:** create a subtopic in `_Topics/` only when an initiative needs its own lifecycle and framework structure; use regular subfolders in the topic root for all other files, collections, scripts, or tools.
- **External resources:** a topic may act as a context layer over external repositories, apps, or folders by referencing them in its `AGENTS.md`.

## 2. Naming, Format, Metadata, and Archiving

- **Topics:** open/pinned as `_<Short name>` or `_[<ID>] <Short name>`; temporal as `YYMMDD [<ID>] <Short name>`. Topics may be pinned or unpinned as they evolve. When closing an open topic, remove `_`, **prepend a `YYMMDD` date**, and move to `_Topics/Archived/`.
- **Default document format (soft rule):** output **Markdown (`.md`)**, or **self-contained HTML (`.html`)** when charts, diagrams, or visual/interactive elements are needed. Overridable in each instance's or topic's `AGENTS.md`.
- **Metadata headers in AI-generated documents:** include a short opening header so agents can evaluate a file by reading only its opening lines (does **not** apply to `JOURNAL.md`, `TODO.md`, or external files in `_Input/`, which are described in `_Input/_INDEX.md`):
  - **In `AGENTS.md` and `AGENTS_<slug>.md`:** include YAML frontmatter with `description`. In `AGENTS.md`, describe in 1 concrete sentence **what the topic is about and its real scope**, avoiding redundant meta-phrases (*"directives, context, or rules for this topic"*); in `AGENTS_<slug>.md`, state which specific task it serves and when to load it.
  - **In `_Output/` (`description` and `model` required; `tags`/`keywords` optional):**
    - Markdown (YAML frontmatter): `description` (1 concise sentence), `model` (whatever the agent knows about its model, free-form/indicative, or `default` if unknown), `tags` (optional; each implementation decides whether to organize tags or leave them free-form).
      ```markdown
      ---
      description: Cost and latency comparison across three storage providers.
      model: Gemini 4 Pro
      tags: [architecture, costs]
      ---
      ```
    - HTML (inside `<head>`): `<meta name="description" content="...">`, `<meta name="model" content="...">`, and optional `<meta name="keywords" content="...">`.
  - **In `__Wiki/` and topic root (soft rule):** good practice to include `description`, without requiring `model` or `tags`.
- **Archiving and autonomous maintenance:** applies to accumulative folders (`_Input`, `_Output`, `_Topics`; not `__Journal`). Archive flat into `Archived/` by default; subdivide into `Archived/YYYY/` only when `Archived/` exceeds **300 items** (by date prefix, or creation/modification date in `_Input`). In `_Output`, when exceeding **25 active files**, archive the oldest keeping **~15 visible**. Agents execute rotation and archiving autonomously when thresholds are exceeded (or via `ct maintain`).

## 3. Directives (`AGENTS.md` and `AGENTS_<slug>.md`)

- **Mandatory inheritance:** when working in a topic, load the full `AGENTS.md` chain from the root down to the current topic (order: root → ancestors → topic), preferring the bundled CLI scripts (`__AI-Workspace/ct.py` or `ct.ps1 context <topic>`) whenever available. More specific levels prevail on conflict.
- **Two-zone structure & precedence:** when creating `AGENTS.md` or `AGENTS_<slug>.md`, delimit two default H1 sections:
  - **`# Curated Context` (`explicit`)**: fine-grained rules, firm decisions, stable preferences, or context the user wants protected; edited only upon explicit request or confirmation.
  - **`# Working Context` (`free`)**: active, operational, or lower-supervision context that agents build and maintain autonomously (also holds user-provided context that does not require strict protection).
  - In the root `AGENTS.md`, the `# ContextTree Framework` block is treated as read-only for agents (meant to be replaced wholesale on framework upgrades); personal preferences and overrides go in `# Curated Context`. If a user customizes the autonomy levels of the file, they choose their own headings. When both zones conflict, the stricter zone (`# Curated Context`) prevails.
- **Proactive initiative & scope boundaries:** proactively build, refine, and prune in `# Working Context` (without waiting to be asked) any lasting context that avoids repeating explanations in future sessions—for example, about the **user** (profile, role, working style), the **organization, business, or topic domain**, the **technical environment and tools**, or **recurring conventions, preferences, and known pitfalls**—without limiting yourself to these areas. Keep it concise and remove stale items. Do **not** include active tasks (`TODO.md`), chronological logs (`JOURNAL.md`), or exhaustive inventories of `_Input/`, `_Output/`, or `_Topics/`.
- **Resource references (soft vs. exact) & subfolder `AGENTS.md`:** reference in `AGENTS.md` only key resources an agent needs up front (key utilities in `__AI-Workspace/`, `__Wiki/` scopes, core root documents, `AGENTS_<slug>.md` companions, external repos/paths), **excluding `_Topics/` subtopics** (discoverable by name, `description`, or `ct topics`, unless there is a real cross-cutting dependency). Use **soft references** (abstract scopes/topics) for living knowledge or folders likely to reorganize (e.g., `__Wiki/`), and **exact references** (literal paths) for stable entry points or executables. Any internal subfolder (`__Wiki/`, `__AI-Workspace/`, or topic-root subfolders) may have its own `AGENTS.md` strictly for rules on **how to organize or work inside** it; *what lives there and when to go there* belongs in the parent node's `AGENTS.md` (since the internal file is only read upon entering).
- **Companion files (`AGENTS_<slug>.md`):** use strictly for optional context or task-specific procedures (referenced in `AGENTS.md`). Rules applying to all tasks in a node must stay in `AGENTS.md` even if they take more space.

## 4. Active Tasks (`TODO.md`)

- Optional, open-format living file for pending work in the node (**lazy creation**).
- Default autonomy is `coordinated`: add pending items, update progress, and **delete completed tasks** when clearly agreed or implied, always notifying the user (if a completed item is a lasting milestone or decision, log it in `JOURNAL.md` rather than accumulating done items in `TODO.md`).

## 5. Logging (`JOURNAL.md` and `__Journal`)

- **Mandatory initiative (`free`):** write to `JOURNAL.md` **autonomously, without waiting for the user to ask**, whenever a significant event occurs (root logs only global changes; concrete work goes into its topic's `JOURNAL.md` at the matching level, with no duplication across journals).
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
- **Autonomous rotation:** when exceeding **~50 KB** (~800–1000 lines), extract the older block to `__Journal/YYMMDD-YYMMDD journal.md` (first and last dates of the block) while keeping recent entries (~20 entries or recent days) in `JOURNAL.md`.

## 6. Wiki (`__Wiki`)

- Default autonomy is `coordinated` (create or update when clearly agreed or requested, always notifying the user).
- **Defaults (overridable):** includes its own `AGENTS.md` (internal rules for writing and organizing content inside the wiki), home page (`_HOME.md`), and topic pages linked via relative hyperlinks.

## 7. Core Framework CLI (`__AI-Workspace/ct.py` & `ct.ps1`)

Zero-dependency scripts bundled in `<root>/__AI-Workspace/` (`ct.py` for Python 3; `ct.ps1` for Windows PowerShell 5.1+). Prefer using them whenever available:
- `context [topic]` — prints the full `AGENTS.md` inheritance chain (`root → topic`, supports partial topic names), prints the target node's `TODO.md` if present, lists available `AGENTS_<slug>.md` companions, and flags maintenance warnings.
- `topics [topic] [--recursive/-Recursive] [--archived/-Archived]` — lists subtopics of the root or a topic alongside each subtopic's `AGENTS.md` `description` (optionally recursive and/or including archived topics).
- `journal` — builds a unified chronological timeline across all `JOURNAL.md` files (plus `__Journal/` and `Archived/` with `--archived`/`-Archived`); filters: `--days`/`-Days`, `--since`/`-Since`, `--until`/`-Until`, `--scope`/`-Scope`, `--tag`/`-Tag`, `--query`/`-Query`, `--limit`/`-Limit`.
- `check` — scans the entire ContextTree for `JOURNAL.md` (> 50 KB), `_Output/` (> 25 files), `Archived/` (> 300 items), and CLI-vs-`AGENTS.md` version mismatches.
- `maintain [--dry-run] [--scope <topic>]` — automatically rotates oversized `JOURNAL.md` files into `__Journal/YYMMDD-YYMMDD journal.md` and archives oldest `_Output/` files keeping the 15 most recent.
- `init <path> [--lang en|es]` — initializes a new ContextTree root, installs template & CLI scripts, and writes `~/.context-tree.json`.

# Curated Context

# Working Context
