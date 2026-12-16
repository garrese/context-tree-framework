---
description: ContextTree Framework rules and global workspace context.
---

# ContextTree Framework

> v1.3.0 · [context-tree-framework](https://github.com/garrese/context-tree-framework)

This directory follows the **ContextTree Framework** (applies recursively to the root and all topics) to keep persistent, tool-agnostic context in plain files: deliverables (`_Output`), logs (`JOURNAL.md`), active tasks (`TODO.md`), context and directives (`AGENTS.md`), reusable AI spaces (`__AI-Workspace`), and structured knowledge (`__Wiki`).

Any framework rule can be adapted by editing this block directly in the root `AGENTS.md` (`explicit` autonomy; keep this in mind when upgrading versions) or overriding it in `# Curated Context` or a specific topic.

## 1. Fractal Node Structure and Autonomy

Root and topics share the same structure. Every element is optional (**lazy creation**). Prefixes (`__` auxiliary folders at the top, `_` primary workflow below) are soft; **base names are standard** for searches ignoring any optional prefix (including legacy numeric ones).

**Autonomy levels:**
- **`explicit`**: act only upon explicit user instruction or prior confirmation.
- **`coordinated`**: act without prior permission when a change is agreed, implied by the task, or an obvious fix or maintenance need, **always notifying the user**; ask confirmation for structural, destructive, or uncertain changes.
- **`free`**: full autonomy on own initiative, with no permission or notification required.

| Element | Role and Format | Autonomy |
| :--- | :--- | :--- |
| **`AGENTS.md`** | Node context and recurring directives | `explicit` zone + `free` zone (default) |
| **`AGENTS_<slug>.md`** | **Companion AGENTS** for specific tasks (lowercase with hyphens; on demand) | `explicit` zone + `free` zone (default) |
| **`TODO.md`** | Active pending tasks for this node (open format) | `coordinated` |
| **`JOURNAL.md`** | Active chronological log for this node (rotates into `__Journal/` > ~50 KB) | `free` |
| **`__AI-Workspace/`** | Internal AI scripts, utilities, temp files, and memos (`memos/YYMMDD <name>.md`; archives > **25** → **15**) | `free` |
| **`__Wiki/`** | Shared human-AI structured knowledge (Markdown) | `coordinated` |
| **`_Input/`** | User-provided input material and original external sources | `explicit` (`_INDEX.md`: `free`) |
| **`_Output/`** | AI output (`YYMMDD hhmm <name>.<ext>`); archives > **25 files** (keeps ~15) | `coordinated` |
| **`_Topics/`** | Recursive subtopics | `coordinated` |
| **Topic root** | Topic-specific documents, files, and folders (drafts, final deliverables, collections, media, scripts, or tools) | `coordinated` |

- **`_Input/_INDEX.md` (proactive `free`):** since original files in `_Input/` lack metadata headers, agents proactively create and maintain `_Input/_INDEX.md` with a brief description of its documents and structure (never altering originals or archiving `_INDEX.md`).
- **Subtopic vs. root subfolder:** create a subtopic in `_Topics/` only when an initiative needs its own lifecycle and structure; use regular subfolders in the topic root for everything else.
- **External resources:** a topic may act as a context layer over external repos, apps, or folders by referencing them in its `AGENTS.md`.

## 2. Naming, Format, Metadata, and Archiving

- **Topics:** open/pinned as `_<Short name>` or `_[<ID>] <Short name>`; temporal as `YYMMDD [<ID>] <Short name>` (may be pinned or unpinned). When closing an open topic, remove `_`, **prepend `YYMMDD`**, and move to `_Topics/Archived/`.
- **Document format:** **Markdown (`.md`)**, or **self-contained HTML (`.html`)** when charts, diagrams, or visual/interactive elements are needed.
- **Metadata headers in AI-generated documents:** short opening header to evaluate files without reading them in full (does **not** apply to `JOURNAL.md`, `TODO.md`, or external files in `_Input/`):
  - **In `AGENTS.md` and companion AGENTS (`AGENTS_<slug>.md`):** YAML frontmatter with `description`. In `AGENTS.md`, describe in 1 concrete sentence **what the topic is about and its real scope**, avoiding meta-phrases (*"directives, context, or rules for this topic"*); in a companion AGENTS, state which task it serves and when to load it.
  - **In `_Output/` (`description` and `model` required; `tags`/`keywords` optional):**
    - Markdown (YAML frontmatter): `description` (1 sentence), `model` (indicative model name or `default` if unknown), `tags` (optional, free-form or organized per instance).
      ```markdown
      ---
      description: Cost and latency comparison across three storage providers.
      model: Gemini 4 Pro
      tags: [architecture, costs]
      ---
      ```
    - HTML (inside `<head>`): `<meta name="description" content="...">`, `<meta name="model" content="...">`, and optional `<meta name="keywords" content="...">`.
  - **In `__Wiki/`, `__AI-Workspace/memos/`, and topic root:** include a 1-sentence `description` in `memos/` (identifying the thread) and good practice in `__Wiki/` and root, without requiring `model` or `tags`.
- **Archiving and autonomous maintenance:** applies to accumulative folders (`_Input`, `_Output`, `_Topics`, `__AI-Workspace/memos`; not `__Journal`). Archiving exists solely to keep first-level navigation clean and **does not imply obsolescence or discard**: archived content remains consultable knowledge of the node. Archive flat into `Archived/` and subdivide into `Archived/YYYY/` only above **300 items** (by date prefix, or file date in `_Input`). Execute `JOURNAL.md` rotation and archiving of `_Output/` and `__AI-Workspace/memos/` (> 25 → ~15 visible) autonomously when thresholds are exceeded (or via `ct maintain`) **only from environments capable of running scripts**.

## 3. Directives (`AGENTS.md` and Companion AGENTS)

- **Mandatory inheritance:** when working in a topic, load the full `root → ancestors → topic` chain (preferring `ct context <topic>`). More specific levels prevail on conflict.
- **Two-zone structure & precedence:** when creating `AGENTS.md` or a companion AGENTS, delimit two H1 sections:
  - **`# Curated Context` (`explicit`)**: fine-grained rules, firm decisions, stable preferences, or context the user wants protected.
  - **`# Working Context` (`free`)**: active, operational, or lower-supervision context that agents build and maintain autonomously.
  - **Write target & precedence:** `# Working Context` is the default destination for agents (including any general request to add rules, decisions, or preferences to `AGENTS.md`); `# Curated Context` is edited only by the user or by an agent upon explicit instruction targeting that zone (or prior confirmation). If a user customizes autonomy levels, they choose their own headings. On conflict between zones, `# Curated Context` prevails.
- **Proactive initiative & scope boundaries:** proactively build, refine, and prune in `# Working Context` any lasting context that avoids repeating explanations in future sessions—for example, about the **user** (profile, role, working style), the **organization, business, or topic domain**, the **technical environment and tools**, or **recurring conventions, preferences, and known pitfalls**—without limiting yourself to these areas. Keep it concise and remove stale items. Do **not** include active tasks (`TODO.md`), logs (`JOURNAL.md`), inventories of `_Input/`, `_Output/`, or `_Topics/`, or memos for a single in-flight thread (`__AI-Workspace/memos/`).
- **Resource references (soft vs. exact) & subfolder `AGENTS.md`:** reference in `AGENTS.md` only key resources an agent needs up front (utilities in `__AI-Workspace/`, `__Wiki/` scopes, core root documents, companion AGENTS, external repos/paths), **excluding `_Topics/` subtopics** (discoverable by name, `description`, or `ct topics`, unless there is a real cross-cutting dependency). Use **soft references** (abstract scopes) for living knowledge or reorganizable folders (`__Wiki/`) and **exact references** (literal paths) for stable entry points or executables. Any internal subfolder (`__Wiki/`, `__AI-Workspace/`, or root subfolders) may have its own `AGENTS.md` strictly for rules on **how to organize or work inside** it; *what lives there and when to go there* belongs in the parent node's `AGENTS.md`.
- **Companion AGENTS (`AGENTS_<slug>.md`):** use strictly for optional context or task-specific procedures (referenced in `AGENTS.md`). Rules applying to all tasks in a node stay in `AGENTS.md` even if they take more space.

## 4. Active Tasks (`TODO.md`)

- Open-format living file for active pending work (`coordinated`): add items, update progress, and **delete completed tasks** (if a completed item is a lasting milestone or decision, log it in `JOURNAL.md` instead of accumulating done items here).

## 5. Logging (`JOURNAL.md` and `__Journal`)

- **Mandatory initiative (`free`):** log autonomously as soon as a significant event occurs (root logs only global changes; concrete work goes into its topic's `JOURNAL.md`, with no duplication across levels).
- **Compact format** (reverse chronological order, *prepend* at top: newest dates and entries first, oldest at bottom; optional tags; inline relative paths):
  ```markdown
  # YYYY-MM-DD
  HHMM - #tag - Concise description of the latest event (`relative/path.md`).
  HHMM - Earlier same-day event without tags.
  ```
- **Criteria** (*will this still matter in a week or a month?*):
  - **DO:** meaningful milestones/deliverables or phase changes; structural or scope changes (creating/archiving subtopics, core requirements); lasting decisions; real blockers or pivots and their resolution.
  - **DO NOT:** minor routine debugging fixes, exploratory queries without lasting conclusions, minor tweaks, or discarded drafts.
  - **Immediacy without noise:** log when the event materializes; if same-day work continues on the same item, update or expand the entry instead of fragmenting it.
- **Autonomous rotation:** above **~50 KB** (~800–1000 lines), extract the older block to `__Journal/YYMMDD-YYMMDD journal.md` keeping recent entries (~20 entries or recent days) in `JOURNAL.md`.

## 6. Wiki (`__Wiki`)

- Shared Markdown knowledge (`coordinated`): home page (`_HOME.md`), topic pages linked via relative hyperlinks, and optionally its own `AGENTS.md` with internal writing and organization rules.

## 7. AI Space (`__AI-Workspace`)

### Memos (`__AI-Workspace/memos/`)

- **Purpose & writing (`free`, loaded on demand):** temporary working memory for a specific in-flight thread (investigation, complex debugging, open design) whose intermediate context would be costly to reconstruct if the chat ends abruptly. One `YYMMDD <name>.md` file per thread (with `description` frontmatter), updated incrementally in-place during the turn (rewriting/condensing the current state: progress, discarded paths and why, live clues and hypotheses; no step-by-step chat transcripts or raw log dumps).
- **Boundary with other elements:** if context will still be useful when opening the topic for *another* future task, put it in `AGENTS.md` (`# Working Context`); if it only matters when resuming *this* thread, put it in `memos/`. **Does NOT belong here:** lasting context (`AGENTS.md`), clean task checklists (`TODO.md`), closed milestones (`JOURNAL.md`), or user deliverables (`_Output/`).
- **Archiving (never delete):** when noticing a clearly closed or superseded thread, promote lasting learnings and move the file to `memos/Archived/`; above **25 active files**, archive the oldest keeping **15 visible**.

### Core CLI (`ct.py` and `ct.ps1`)

Zero-dependency scripts in `<root>/__AI-Workspace/` (`ct.py` Python 3; `ct.ps1` PowerShell 5.1+). Prefer using them when available. In environments without script execution or CLI access (e.g., web or cloud agents via connectors), still follow all framework rules—including loading the full `AGENTS.md` chain—using available tools, omitting only autonomous threshold maintenance (rotation and archiving):
- `context [topic]` — prints the `AGENTS.md` chain (`root → topic`, supports partial names), target `TODO.md`, available companion AGENTS and active memos (`__AI-Workspace/memos/`), and maintenance warnings.
- `topics [topic] [--recursive/-Recursive] [--archived/-Archived]` — lists subtopics of the root or a topic with each subtopic's `AGENTS.md` `description`.
- `search [query]` — layered content search and metadata catalog (`description`, `tags`/`keywords`). Defaults to `agents,wiki` including `Archived/` (active results first; `--not-archived`/`-NotArchived` to exclude). Supports `--layers`, `--include`, `--deep`, `--all`, `--scope` (comma-separated multi-topic), `--tag`, `--meta-only`, `-C`/`--context`, `--max-matches`, and `--limit` (default 20, `0` unlimited). Without `query`, lists matching metadata entries.
- `journal` — unified chronological timeline (includes `__Journal/` and `Archived/` by default; `--not-archived`/`-NotArchived` to exclude; filters `--days`, `--since`, `--until`, multi-topic `--scope`, `--tag`, `--query`, `--limit`).
- `check` — checks thresholds (`JOURNAL.md`, `_Output/`, `memos/`, `Archived/`) and CLI-vs-root `AGENTS.md` version mismatches.
- `maintain [--dry-run] [--scope <topics>]` — rotates `JOURNAL.md` and archives `_Output/` and `__AI-Workspace/memos/` keeping the 15 most recent.
- `init <path> [--lang en|es]` — initializes a new ContextTree root, installs template/scripts, and writes `~/.context-tree.json`.

# Curated Context

# Working Context
