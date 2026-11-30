# ContextTree Framework Specification

**Version:** 1.0.0  
**Date:** 2026-11-30  
**Repository:** https://github.com/garrese/context-tree-framework

---

## 1. Purpose and Principles

**ContextTree** is a workspace and context organization framework—built on folder conventions, naming rules, and operational protocols—designed for sustained collaboration with AI agents over a **unified, persistent context**.

### Goals
- **Continuity over ephemeral chats:** replace isolated sessions and scattered folders with persistent knowledge, logs, tasks, and directives stored in plain files.
- **Tool independence (agent-agnostic):** all operational memory and knowledge live in standard files (primarily Markdown), never locked inside a specific AI client (Claude Code, Codex, Antigravity, Cursor, Gemini CLI, etc.).
- **Habit shift:** crystallize conversation outcomes into persistent artifacts (`_5 Output`), chronological logs (`JOURNAL.md`), active tasks (`TODO.md`), directives (`AGENTS.md`), and structured knowledge (`_2 Wiki` or the topic root).

### Ergonomic Principles
1. **Minimal nesting and lazy creation:** create only the folders and files each node actually needs. Active work stays visible at the first level; historical items rotate into archive folders.
2. **Natural alphabetical sorting:** the entire layout is designed to read cleanly when sorted by name (`_N` for framework folders, `_` to pin open topics, `YYMMDD` / `YYMMDD hhmm` prefixes for chronological order).
3. **Infrastructure-agnostic:** this specification defines only the logical file layout and agent protocols. Any cloud sync, backup, or local environment setup is documented separately inside each instance's `AGENTS.md`.

---

## 2. Fractal Architecture: The Node (Root and Topics)

The **ContextTree root** and every **Topic** share the exact same recursive structural pattern. This lets you work at any scale—from a high-level area down to a concrete sub-task—under a single set of rules.

### Node Structure and Agent Autonomy

```text
<Node>/
├── _0 Journal/          # Rotated JOURNAL.md archives (lazy; no Archived/ subfolder)
├── _1 AI-Workspace/     # Autonomous internal space for AI scripts & scratch files
├── _2 Wiki/             # Shared human-AI structured knowledge (Markdown)
├── _3 Raw/              # Original external sources (immutable)
├── _4 Input/            # User-to-AI inbox
├── _5 Output/           # Default AI output (reports, analyses, drafts)
├── _6 Topics/           # Recursive subtopics
├── AGENTS.md            # Node directives, context, and key resource map
├── AGENTS_<slug>.md     # Optional on-demand companion directives
├── JOURNAL.md           # Active chronological log for this node
├── TODO.md              # Active pending tasks for this node (open format)
└── <topic-specific documents, files, and subfolders>
```

> **Lazy creation rule:** every element above is optional. A simple topic may contain only `_3 Raw/`, `_5 Output/`, `AGENTS.md`, and its own files; `_0 Journal/` does not exist until `JOURNAL.md` rotates for the first time (placing it at `_0` ensures its late creation never disrupts the visual sequence of the rest).

| Element | Role | Agent Autonomy |
| :--- | :--- | :--- |
| **`AGENTS.md`** | Context, directives, and key resource map (inherited root → topic) | Autonomous for recurring general rules and resource pointers; greater caution closer to root; do not alter consolidated directives without reason or user request. |
| **`AGENTS_<slug>.md`** | On-demand operational companion directives | Read when task requires it; same governance as `AGENTS.md`. |
| **`TODO.md`** | Active pending tasks for the node (open format) | Free to read, add, update, and remove completed tasks in coordination with the user. |
| **`JOURNAL.md` / `_0 Journal`** | Chronological log for the node | **Autonomous by own initiative** applying the relevance criteria; auto-rotates above ~50 KB. |
| **`_1 AI-Workspace`** | AI scripts, tools, and scratch files | Fully autonomous (internal `AGENTS.md` only governs internal layout; key utilities announced in parent `AGENTS.md`). |
| **`_2 Wiki`** | Shared human-AI structured knowledge | **Strictly upon user request.** |
| **`_3 Raw`** | Original external sources (literal archive) | **Strictly read-only** (never modify, rename, or delete). |
| **`_4 Input`** | User-to-AI inbox | Read-only by default; move or process only when requested or defined in `AGENTS.md`. |
| **`_5 Output`** | Default AI output (`YYMMDD hhmm <name>.<ext>`) | Free write; auto-archive into `Archived/` above 25 files keeping ~15 visible (`Archived/YYYY/` above 300 archived items). |
| **`_6 Topics`** | Recursive subtopics | Create, rename, or archive upon user request or consensus. |
| **Topic root** | Topic-specific documents, files, and subfolders | Create, edit, or reorganize only with user consensus. |

### Hard Base Names vs. Soft Prefixes
- Numeric prefixes (`_0`..`_6`) are **soft**: they visually separate framework folders from topic content, place the lazily created `_0 Journal` first so it never disrupts the sequence, and keep the active workflow (`_3 Raw` → `_4 Input` → `_5 Output` → `_6 Topics`) at the bottom right next to the topic's own documents, while allowing individual instances to adjust numbering if needed.
- Base names (**`Journal`**, **`AI-Workspace`**, **`Wiki`**, **`Raw`**, **`Input`**, **`Output`**, **`Topics`**) are the **hard specification**. Automated tooling and agent searches must match these folders by base name ignoring any optional `_N ` prefix.

### Subtopic (`_6 Topics`) vs. Root Subfolder
- **Topic root (free documents and subfolders):** the place for topic-specific documents, files, and folders—such as drafts, final deliverables, structured collections, media files, scripts, or other tools. Its internal organization is completely free.
- **Subtopic in `_6 Topics`:** create a subtopic only when an initiative inside the topic needs its own lifecycle and framework structure (`_3 Raw`, `_5 Output`, `TODO.md`, `JOURNAL.md`, `AGENTS.md`, etc.).

### Internal Content vs. External Resources
A topic may store files directly or act as a **context layer** over resources located outside ContextTree (for example, external code repositories, installed applications, or heavy media libraries). In that case, the topic's `AGENTS.md` references those external paths or URLs.

---

## 3. Naming, Format, Metadata, and Archiving

| Element | Naming Format | Example |
| :--- | :--- | :--- |
| **Root folder** | Free and distinctive | `ContextTree`, `My-ContextTree` |
| **Framework folders** | `_[N] <BaseName>` | `_5 Output`, `_6 Topics` |
| **Open topic (pinned)** | `_<Short name>` or `_[<ID>] <Short name>` | `_Consulting` |
| **Temporal topic** | `YYMMDD [<ID>] <Short name>` | `261118 OPS-112 DB Migration` |
| **Files in `_5 Output`** | `YYMMDD hhmm <short name>.<ext>` | `261130 1913 Architecture report.md` |
| **Node directives** | `AGENTS.md` | `AGENTS.md` |
| **Companion directives** | `AGENTS_<lowercase-hyphen-slug>.md` | `AGENTS_deploy-checklist.md` |
| **Active tasks** | `TODO.md` | `TODO.md` |
| **Active log** | `JOURNAL.md` | `JOURNAL.md` |
| **Rotated log** | `YYMMDD-YYMMDD journal.md` | `250312-260415 journal.md` |

### Default Document Format (Soft Rule)
- By default, AI-generated documents use **Markdown (`.md`)**, or **self-contained HTML (`.html`)** when charts, diagrams, or visual/interactive elements are needed beyond what Markdown offers.
- This is a **soft rule**: any instance or topic may override it in its `AGENTS.md`.

### Metadata Headers in AI-Generated Documents
Inspired by Agent Skills' *progressive disclosure*, documents include a compact opening header so agents (and humans) can inspect what a file contains by reading only its first few lines before loading the full document.

- **In `AGENTS.md` and `AGENTS_<slug>.md`:** include YAML frontmatter with `description` — in `AGENTS.md`, describing the topic it belongs to in general terms; in `AGENTS_<slug>.md`, describing its scope and when to load it.
- **In `_5 Output/` (single-generation outputs):** because many files accumulate here, opening headers make it easy to build quick description indexes and filter results. `description` and `model` are **required**; `tags` is **optional**.
- **In other `.md` and `.html` files (`_2 Wiki/` and topic root):** the rule is much softer, as these files are often edited iteratively by multiple agents or the user and their role is usually clear from context. Including at least `description` is considered **good practice**, without requiring `model` or `tags`.
- **Does NOT apply to:** `JOURNAL.md`, `TODO.md`, or immutable `_3 Raw/` files.

**Markdown (`.md`) — YAML Frontmatter:**
```markdown
---
description: Cost and latency comparison across three storage providers for NordCargo.
model: Gemini 4 Pro
tags: [architecture, costs, storage]
---

# Storage Provider Comparison
```
- `description`: one concise sentence explaining what the file contains and what it is useful for *(required in `_5 Output/`; good practice elsewhere)*.
- `model`: free-form, indicative name based on whatever the agent knows about its own model, no rigid format; if unknown, use `default` *(required in `_5 Output/`; optional elsewhere)*.
- `tags`: short list of topical keywords *(optional; each framework implementation decides whether to organize/constrain tags or leave them free-form)*.

**Self-contained HTML (`.html`) — `<meta>` tags inside `<head>`:**
```html
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="description" content="Interactive risk and impact matrix for the database migration.">
  <meta name="model" content="Gemini 4 Pro">
  <meta name="keywords" content="migration, risks, database">
  <title>Risk Matrix — DB Migration</title>
```
- `description` and `model` *(required in `_5 Output/`, using `default` if the agent does not know its model; `description` good practice elsewhere)*, `keywords` *(optional; each implementation decides whether to organize tags or leave them free-form)*.

### Topic Lifecycle
- **Pin / unpin:** prefixing `_` pins an open topic at the top in alphabetical sorting. A topic may switch state (gain or drop `_` and date) as it evolves.
- **Closing and archiving:** when closing a temporal topic, move it to `_6 Topics/Archived/`. When closing an open (pinned) topic, remove `_`, **prepend a `YYMMDD` date**, and move it to `_6 Topics/Archived/`.

### Archiving System (`Archived/` and `Archived/YYYY/`)
- Applies to accumulative folders: `_3 Raw`, `_5 Output`, `_6 Topics` (does not apply to `_0 Journal`, which stores rotated files directly without an `Archived/` subfolder).
- **Flat by default:** archived items go directly into `Archived/`.
- **Annual subfolders only at high volume:** subdivide into `Archived/YYYY/` only when `Archived/` exceeds **300 items** (using the date prefix, or creation/modification year in `_3 Raw`).
- **Active limit in `_5 Output`:** threshold of **25 active files** in the root of `_5 Output/`. When exceeded, archive the oldest files into `_5 Output/Archived/`, keeping the **~15 most recent** visible.
- **Autonomous maintenance:** agents execute `JOURNAL.md` rotation and `_5 Output/` archiving autonomously when thresholds are exceeded (or by invoking `ct maintain`).

---

## 4. Directives System: `AGENTS.md` and `AGENTS_<slug>.md`

`AGENTS.md` acts as the living contract of context, rules, and key resources for agents in each node.

### Context Inheritance
- When working in a topic, the agent must load the **full `AGENTS.md` inheritance chain** from the ContextTree root down to the active topic (order: root → ancestors → current topic). Prefer using the bundled framework CLI scripts (`_1 AI-Workspace/ct.py` or `ct.ps1 context <topic>`) whenever available.
- **Precedence:** on conflict between levels, the more specific level prevails over higher levels (unless explicitly restricted globally).

### What to Include (Node Resource Map) and What NOT to Include
Agents rely on `AGENTS.md` to know what tools and references exist in their working scope.

- **DO include:**
  - Brief purpose/context of the node and recurring rules or preferences.
  - **Key resources of the node:** important scripts/utilities in `_1 AI-Workspace/`, key topics covered in `_2 Wiki/`, core scripts/documents in the topic root, available `AGENTS_<slug>.md` companions, and external repositories/folders.
  - **Progressive detail:** keep pointers brief (one line: *what it is + when to use it + path or scope*) and delegate lengthy usage instructions to the resource itself or to an on-demand `AGENTS_<slug>.md`.
  - **Soft vs. exact references:** use **soft references** (topics or scopes in the abstract, without hardcoding internal filenames) for living knowledge or collections likely to be renamed or reorganized (e.g., themes covered in `_2 Wiki/` or working subfolders), letting agents navigate from the index or directory. Reserve **exact references** (literal paths) for stable entry points or executables that must be invoked unambiguously: key scripts in `_1 AI-Workspace/`, `AGENTS_<slug>.md` companions, external repositories/folders, and fixed core documents.
- **DO NOT include:**
  - Active tasks or to-do lists (belong in `TODO.md`).
  - Chronological change logs or session histories (belong in `JOURNAL.md`).
  - Exhaustive file inventories of `_3 Raw/` or `_5 Output/`.
  - One-off ephemeral task details.

### Governance and Autonomous Maintenance
- Agents update `AGENTS.md` autonomously as user preferences, recurring topic-wide patterns, or key node resources emerge.
- **Caution proportional to level:** exercise greater care the closer the file is to the root. Never alter or remove established directives without a user request or clear alignment with new instructions.

### Companion Directives (`AGENTS_<slug>.md`)
- Used strictly for **optional context or task-specific procedures** not needed in every session (e.g., how to fill a recurring form or a deployment checklist). Placed in the same node and referenced in one line in `AGENTS.md`.
- Agents read companions only when the task requires them.
- **Rule vs. length:** do not move rules into a companion purely because they are long. Rules applying to **all** tasks in a node belong in `AGENTS.md`.
- **Difference from `_2 Wiki`:** `AGENTS_<slug>.md` holds **scoped operational instructions for AI**; `_2 Wiki` holds **shared structured knowledge** for both humans and agents.

---

## 5. Active Tasks: `TODO.md`

Each node may optionally contain a **`TODO.md`** file (**lazy creation**) for active pending tasks within that node's scope.

- **Open format:** no rigid syntax is mandated—use plain checklists, sections, priorities, or notes as best fits the topic.
- **Agent autonomy:** agents may freely consult, add pending items, update progress, and **delete completed tasks** in coordination with the user.
- **Keep it lean:** `TODO.md` represents *what remains to be done*, not history. Remove completed items instead of letting done checkboxes accumulate; if completing a task represents a lasting milestone or decision, log it in `JOURNAL.md`.

---

## 6. Logging System: `JOURNAL.md` and `_0 Journal`

Each node has its own **local chronological log** (`JOURNAL.md`): the root logs only global ContextTree changes, and concrete work goes into its topic's `JOURNAL.md` at the matching level (no duplication across journals). Users can scan any topic's history directly, and agents can build cross-topic timelines via `ct journal`.

### Location and Rotation
- The active log always lives at the node root as **`JOURNAL.md`**.
- **`_0 Journal/`** is created lazily on the first rotation and stores historical log files directly (no `Archived/` subfolder).
- **Size-based rotation (not yearly):** rotate only when `JOURNAL.md` exceeds **~50 KB** (roughly **800–1000 lines**).
- **Autonomous execution:** when the threshold is exceeded (or via `ct maintain`):
  1. Extract the older date blocks to `_0 Journal/YYMMDD-YYMMDD journal.md` (first and last date in the extracted block).
  2. Keep recent entries (e.g., recent days or ~20 latest entries) in `JOURNAL.md` so the active log never loses immediate context.

### Compact Format
Chronological *append* order at the end of the file. Multiple entries on the same day share a single date heading:

```markdown
# 2026-11-30
1015 - #decision - Chose phased migration approach to reduce production risk.
1840 - #milestone - Delivered final security report (`Final executive report.pdf`).
1910 - Added new batch of diagrams in `_3 Raw/`.
```

- **Date heading:** `# YYYY-MM-DD` (ISO-8601 inside the file for unambiguous reading and CLI date filtering).
- **Entry:** `HHMM - [#tag1 #tag2 - ]<concise text>`.
- **Tags:** optional; use only when they add consistent value (e.g., `#milestone`, `#decision`, `#blocker`, `#change`).
- **References:** cite relative paths inline in backticks when helpful.

### Initiative and Writing Criteria
- **Mandatory agent initiative:** agents must write to `JOURNAL.md` **autonomously, without waiting to be asked**, whenever a significant event occurs.
- **Filter rule (*deferred usefulness test*):** before logging, ask whether **it will still matter to remember this when returning to the topic in a week or a month**.
- **DO log:**
  1. **Milestone or deliverable:** a meaningful deliverable is completed, approved, or shipped, or the topic changes phase/status.
  2. **Structural or scope change:** a subtopic is created/archived, the topic structure changes, or core requirements shift.
  3. **Lasting decision:** an approach, architecture, vendor, criterion, or major discard that shapes future work.
  4. **Real blocker or pivot (and its final resolution):** a serious impediment halting progress or forcing a change of direction, plus its resolution.
- **DO NOT log:** minor technical bugs resolved during routine debugging, exploratory queries without lasting conclusions, minor formatting tweaks, or discarded drafts.
- **Immediacy without noise:** log as soon as the event materializes. If same-day work continues on the same event/deliverable, update or expand the existing entry instead of fragmenting into micro-entries.

---

## 7. Knowledge System: `_2 Wiki`

`_2 Wiki/` stores shared human-AI structured Markdown knowledge scoped to the node.

- **On-request maintenance:** agents create or update `_2 Wiki/` **strictly upon user request**.
- **Default structural conventions** *(overridable in `AGENTS.md`)*:
  - **Own `AGENTS.md`:** solely for internal rules on how to author and organize wiki pages.
  - **Main index (`INDEX.md`):** entry point linking to major sections and pages.
  - **Structured navigability:** organize pages by theme and connect them via **relative hyperlinks**, avoiding orphaned pages or flat unindexed dumps.

---

## 8. AI Space (`_1 AI-Workspace`) and Core Framework CLI

`_1 AI-Workspace/` is the autonomous space for agent scripts, temporary scratch files, and internal utilities.

- **Visibility rule (same pattern as `_2 Wiki`):** any important, stable utility in `_1 AI-Workspace/` must be announced in the **parent node's `AGENTS.md`** so agents discover it immediately. The internal `_1 AI-Workspace/AGENTS.md` only defines rules for organizing/creating files inside that folder.

### Core CLI (`ct.py` and `ct.ps1`)
ContextTree ships a zero-dependency CLI in two equivalent versions (`ct.py` for Python 3 and `ct.ps1` for Windows PowerShell 5.1+), installed in `<root>/_1 AI-Workspace/` and documented in the root `AGENTS.md`:

| Subcommand | Purpose |
| :--- | :--- |
| **`context [topic]`** | Prints the full `AGENTS.md` inheritance chain (`root → ancestors → topic`, supports partial names), prints the target node's `TODO.md` if present, lists available `AGENTS_<slug>.md` companions, and flags maintenance warnings. |
| **`journal [filters]`** | Builds a unified chronological timeline across all `JOURNAL.md` files (plus `_0 Journal/` and `Archived/` with `--archived`/`-Archived`), filterable by `--days`, `--since`/`--until`, `--scope`, `--tag`, `--query`, and `--limit`. |
| **`check`** | Scans the entire ContextTree for `JOURNAL.md` (> 50 KB / 900 lines), `*Output` folders (> 25 active files), `Archived/` (> 300 flat items), and CLI-vs-`AGENTS.md` version mismatches. |
| **`maintain [options]`** | Automatically rotates oversized `JOURNAL.md` files into `_0 Journal/YYMMDD-YYMMDD journal.md` and archives oldest `*Output` files leaving the 15 most recent active. Supports `--dry-run`/`-DryRun` and `--scope`/`-Scope`. |
| **`init <path>`** | Initializes a new ContextTree root from the canonical template (`--lang en\|es`), installs `ct.py`/`ct.ps1` into `_1 AI-Workspace/`, and writes `~/.context-tree.json`. |

*(Root resolution order in the CLI: `--root` → upward auto-detection from current working directory or script location → `~/.context-tree.json` → `CONTEXT_TREE_ROOT`. This ensures safe operation when multiple ContextTree instances—such as work and personal—exist on the same machine.)*

*(The framework remains 100% usable with plain files alone; the CLI simply makes repetitive agent operations fast and deterministic.)*

---

## 9. Working Tree Example

```text
ContextTree/
├── _0 Journal/
│   └── 250201-260730 journal.md                # Created after first root journal rotation
├── _1 AI-Workspace/
│   ├── AGENTS.md                               # Internal layout rules for _1 AI-Workspace
│   ├── ct.ps1                                  # Core CLI (Windows PowerShell)
│   └── ct.py                                   # Core CLI (Python 3)
├── _2 Wiki/
│   ├── AGENTS.md
│   ├── INDEX.md
│   └── tooling/
│       └── useful-commands.md
├── _4 Input/
│   └── pending-ideas.txt
├── _5 Output/
│   ├── Archived/
│   │   ├── 251018 1420 Q3 reading summary.md
│   │   └── 251102 1000 Annual review.md
│   ├── 261104 0915 Work laptop comparison.html
│   └── 261128 1830 Quick shortcuts guide.md
├── _6 Topics/
│   ├── _Consulting/                            # Level 1 (open area)
│   │   ├── _6 Topics/
│   │   │   ├── _NordCargo Logistics Platform/  # Level 2 (open project)
│   │   │   │   ├── _2 Wiki/
│   │   │   │   │   ├── AGENTS.md
│   │   │   │   │   ├── INDEX.md
│   │   │   │   │   └── customs-api.md
│   │   │   │   ├── _3 Raw/
│   │   │   │   │   └── nordcargo-master-contract.pdf
│   │   │   │   ├── _4 Input/
│   │   │   │   │   └── october-meeting-notes.txt
│   │   │   │   ├── _5 Output/
│   │   │   │   │   ├── 261002 1105 Kickoff summary.md
│   │   │   │   │   └── 261014 1640 Integration risk matrix.html
│   │   │   │   ├── _6 Topics/
│   │   │   │   │   ├── _tracking-module/       # Level 3 (external code repo)
│   │   │   │   │   │   ├── _5 Output/
│   │   │   │   │   │   │   └── 261112 0930 GPS latency analysis.html
│   │   │   │   │   │   ├── AGENTS.md           # Points to external local repo
│   │   │   │   │   │   ├── JOURNAL.md
│   │   │   │   │   │   └── TODO.md
│   │   │   │   │   ├── 261118 OPS-112 DB Migration/  # Level 3 (temporal task)
│   │   │   │   │   │   ├── _3 Raw/
│   │   │   │   │   │   │   └── prod-schema.sql
│   │   │   │   │   │   ├── _5 Output/
│   │   │   │   │   │   │   ├── 261119 1045 Downtime estimate.html
│   │   │   │   │   │   │   └── 261119 1605 Rollback plan.md
│   │   │   │   │   │   ├── AGENTS.md
│   │   │   │   │   │   ├── AGENTS_deploy-checklist.md
│   │   │   │   │   │   ├── JOURNAL.md
│   │   │   │   │   │   ├── TODO.md
│   │   │   │   │   │   └── Migration procedure v2.md
│   │   │   │   │   └── Archived/
│   │   │   │   │       └── 260410 Routing Engine PoC/
│   │   │   │   │           ├── AGENTS.md
│   │   │   │   │           └── 260428 PoC conclusions.md
│   │   │   │   ├── scripts/                    # Topic-specific scripts in topic root
│   │   │   │   │   └── rate-simulator.html
│   │   │   │   ├── AGENTS.md
│   │   │   │   ├── JOURNAL.md
│   │   │   │   └── TODO.md
│   │   │   └── 260915 FinCore Security Audit/  # Level 2 (temporal project)
│   │   │       ├── _3 Raw/
│   │   │       │   └── fincore-architecture.pdf
│   │   │       ├── _5 Output/
│   │   │       │   └── 260922 1140 Vulnerability report.html
│   │   │       ├── AGENTS.md
│   │   │       ├── JOURNAL.md
│   │   │       └── Final executive report.pdf
│   │   ├── AGENTS.md
│   │   └── JOURNAL.md
│   └── 260301 Home Renovation/                 # Level 1 (no subtopics; own subfolders)
│       ├── _2 Wiki/
│       │   ├── AGENTS.md
│       │   ├── INDEX.md
│       │   └── materials-and-vendors.md
│       ├── _3 Raw/
│       │   └── contractor-A-quote.pdf
│       ├── _5 Output/
│       │   └── 260318 1920 Quote comparison.html
│       ├── AGENTS.md
│       ├── JOURNAL.md
│       ├── TODO.md
│       ├── Permits/
│       │   └── Approved minor works permit.pdf
│       └── Blueprints/
│           └── Final floorplan.pdf
├── AGENTS.md                                   # Framework rules, global prefs & root map
├── JOURNAL.md                                  # Global ContextTree log
└── TODO.md                                     # Optional root-level pending tasks
```
