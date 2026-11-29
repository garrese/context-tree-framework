# ContextTree Framework Specification v1

**Status:** v1 (concise specification & getting started guide)  
**Date:** 2026-11-29  
**Language:** English *(complementary to the Spanish edition)*

---

## 1. Purpose and Principles

**ContextTree** is a folder structure, naming convention, and operational protocol designed for sustained work with AI agents over a **unified, persistent context**.

### Goals
- **Continuity over ephemeral chats:** replace isolated conversations and disconnected folders with persistent knowledge, history, and directives stored in plain files.
- **Tool independence (agent-agnostic):** all operational memory and knowledge live in standard files (primarily Markdown), without relying on the opaque internal memory of any specific client (Claude Code, Codex, Antigravity, Cursor, etc.).
- **Habit shift:** crystallize conversation outcomes into persistent artifacts (`_06 Output`), logs (`JOURNAL.md`), directives (`AGENTS.md`), and structured knowledge (`_02 Wiki` or the topic root).

### Ergonomic Principles
1. **Minimal nesting and lazy creation:** only create folders and files when actually needed in each node. Active items stay visible at the top level; historical items move into archive folders.
2. **Natural alphabetical sorting:** the entire structure is designed to stay naturally sorted by filename (`_NN` for framework folders, `_` to pin open topics, `YYYYMMDD` / `YYYYMMDD hhmm` timestamps for chronological order).
3. **Infrastructure-agnostic:** this specification defines only the logical file model and protocols. Any details about cloud sync, backups, or corporate setups belong in separate annexes or in each instance's `AGENTS.md`.

---

## 2. Fractal Architecture: The Node (Root and Topics)

The **ContextTree root** and any **Topic** share the exact same recursive structural pattern. This lets you work at any scale (from a broad life/work area down to a specific subproject) with a single set of rules.

### Node Structure

```text
<Node>/
├── _00 AI-Workspace/    # Internal, autonomous workspace for AI agents
├── _01 Apps/            # Finished applications and utilities built for the user
├── _02 Wiki/            # Shared human-AI structured knowledge (Markdown)
├── _03 Journal/         # Rotated JOURNAL.md archives (lazy; no Archived/ subfolder)
├── _04 Raw/             # Original external sources (immutable)
├── _05 Input/           # User-to-AI inbox
├── _06 Output/          # Default AI output folder (reports, analyses, drafts)
├── _07 Topics/          # Recursive subtopics
├── AGENTS.md            # Directives and context for this node
├── AGENTS_<slug>.md     # Optional, on-demand extended directives
├── JOURNAL.md           # Active chronological log for this node
└── <topic-specific final documents and subfolders>
```

> **Lazy creation rule:** every element above is optional. A simple topic may only contain `_04 Raw/`, `_06 Output/`, `AGENTS.md`, and its final deliverables; `_03 Journal/` does not even exist until `JOURNAL.md` rotates for the first time.

### Hard Names vs. Soft Prefixes
- Numeric prefixes (`_00`..`_07`) are **soft**: they visually separate framework folders from topic-specific content and keep the active workflow (`_04 Raw` → `_05 Input` → `_06 Output` → `_07 Topics`) at the bottom next to the topic's own documents, but can be adjusted per instance.
- The English base names (**`AI-Workspace`**, **`Apps`**, **`Wiki`**, **`Journal`**, **`Raw`**, **`Input`**, **`Output`**, **`Topics`**) are **hard specification**. Automated tools and agents must locate these folders by their base name while ignoring any optional prefix (`_NN `).

### Subtopic (`_07 Topics`) vs. Regular Subfolder in the Topic Root
- **Topic root (free documents and subfolders):** the place for final documents, deliverables, or structured collections belonging to the topic (e.g., `2026/Q1/` inside `_Photos`, or `Songs/Beginner/` inside `_Learn Piano`). Internal organization is completely free and topic-specific.
- **Subtopic inside `_07 Topics`:** create only when an initiative inside the topic needs its own lifecycle and framework structure (`_04 Raw`, `_06 Output`, `JOURNAL.md`, `AGENTS.md`, etc.).

### Internal Content vs. External Resources
A topic can host its own files directly or act as a **context layer** over content located outside ContextTree (such as code repositories or heavy photo/video libraries). In that case, the topic's `AGENTS.md` references the external paths or locations.

---

## 3. Naming, Format, and Archiving Conventions

| Element | Naming Pattern | Example |
| :--- | :--- | :--- |
| **Root folder** | Free and distinctive | `ContextTree`, `My-ContextTree` |
| **Framework folders** | `_[NN] <Name>` | `_06 Output`, `_07 Topics` |
| **Open topic (pinned)** | `_<Short name>` or `_[<ID>] <Short name>` | `_Consulting` |
| **Temporal topic** | `YYYYMMDD [<ID>] <Short name>` | `20261118 OPS-112 DB Migration` |
| **Files in `_06 Output`** | `YYYYMMDD hhmm <short name>.<ext>` | `20261128 1913 Architecture Report.md` |
| **Node directives** | `AGENTS.md` | `AGENTS.md` |
| **Extended directives** | `AGENTS_<lowercase-hyphen-slug>.md` | `AGENTS_deployment-checklist.md` |
| **Active log** | `JOURNAL.md` | `JOURNAL.md` |
| **Rotated log** | `YYYYMMDD-YYYYMMDD journal.md` | `20250312-20260415 journal.md` |
| **Folders in `_01 Apps`** | `<lowercase-hyphen-name>` | `rate-simulator/` |

### Default Document Format (Soft Rule)
- By default, generated documents use **Markdown (`.md`)**, or **self-contained HTML (`.html`)** when charts, diagrams, or visual/interactive elements are needed beyond what Markdown handles cleanly.
- This is a **soft rule**: any instance or topic may override it in its `AGENTS.md`.

### Topic Lifecycle
- **Pinning / unpinning:** prefixing `_` pins an open topic at the top in alphabetical sorting. A topic may transition between open and temporal (gaining or losing `_` and date) as it evolves.
- **Closing and archiving:** when closing a temporal topic, move it to `_07 Topics/Archived/`. When closing a previously open (pinned) topic, remove `_`, **prepend a `YYYYMMDD` date**, and move it to `_07 Topics/Archived/`.

### Archiving System (`Archived/` and `Archived/YYYY/`)
- Applies to accumulative folders: `_04 Raw`, `_06 Output`, `_07 Topics` (does **not** apply to `_03 Journal`, which stores rotated files directly without an `Archived/` subfolder).
- **Flat by default:** archived items are moved directly into `Archived/`.
- **Annual subfolders only at high volume:** only when an `Archived/` folder exceeds **300 items**, organize it into yearly subfolders `Archived/YYYY/` (by `YYYYMMDD` filename prefix; in `_04 Raw`, where original names are preserved, by creation/modification year or topic convention).
- **Active limit in `_06 Output`:** threshold of **50 active files** in the root of `_06 Output`. When exceeded, move the oldest files to `_06 Output/Archived/` keeping the ~20–25 most recent files visible.
- **Autonomous maintenance:** agents should proactively perform `JOURNAL.md` rotation and `_06 Output` (or other accumulative folder) archiving whenever they detect that thresholds have been exceeded.

---

## 4. Directives System: `AGENTS.md`

`AGENTS.md` serves as the living contract of context and rules for agents at each node.

### Context Inheritance
- When working inside a topic, the agent must load the **entire `AGENTS.md` inheritance chain**, from the ContextTree root down to the current topic (order: root → ancestors → current topic).
- **Precedence:** on conflict between levels, the more specific level overrides higher levels (unless explicitly constrained globally).
- **Root `AGENTS.md` warning:** loaded in every session. It must contain clear, complete day-to-day operational rules—avoiding both being too sparse (losing effectiveness) and accumulating noise or niche instructions.

### Governance and Autonomous Maintenance
- Agents update `AGENTS.md` files autonomously as they receive new user preferences or observe clearly recurring patterns within the topic's scope.
- **Caution proportional to level:** the closer an `AGENTS.md` file is to the root, the more carefully the agent should act before adding or editing rules.
- **Topic-wide scope (avoid over-inference):** record only general rules applicable over time within the topic, never ephemeral details of a one-off task. Established directives must not be altered or removed without user-requested changes or a clear reason consistent with new instructions.

### Extended Directives (`AGENTS_<slug>.md`)
- Used for **optional context or task-specific procedures** that do not need to be loaded in every session (e.g., how to fill out a recurring form or a deployment checklist). Stored as `AGENTS_<slug>.md` in the same node and referenced with a one-line pointer in `AGENTS.md`.
- Agents read these companion files only when the task requires them.
- **Criterion vs. main `AGENTS.md`:** do not offload rules to a companion file merely because of length. Any directive or ruleset that applies to **all** tasks in a node (such as the core framework rules at the root) must remain in the main `AGENTS.md`, even if it takes more space.
- **Difference from `_02 Wiki`:** `AGENTS_<slug>.md` files are **scoped operational instructions for AI agents**; `_02 Wiki` is **shared structured knowledge** intended for both human and agent reference.

---

## 5. Logging System: `JOURNAL.md` and `_03 Journal`

Each node maintains its own **local log** (`JOURNAL.md`): the root records only global ContextTree changes, and concrete work is logged in its topic's `JOURNAL.md` at the appropriate level—therefore, each entry is recorded in **one journal only, with no duplication**. This allows humans to inspect any topic's history at a glance while agents can reconstruct cross-topic timelines by searching across all `JOURNAL.md` and `_03 Journal/` files.

### Location and Rotation
- The active log always lives in the node root as **`JOURNAL.md`**.
- The **`_03 Journal/`** folder is created only upon the first rotation of `JOURNAL.md` and stores rotated files directly (no `Archived/` subfolder).
- **Size-based rotation (not calendar-based):** do not rotate on year change if the file is still small. Rotate only when `JOURNAL.md` exceeds **~50 KB** (approx. **800–1000 lines**).
- **Autonomous execution:** agents should detect when `JOURNAL.md` exceeds this threshold and rotate it autonomously:
  1. Extract the older date block into `_03 Journal/YYYYMMDD-YYYYMMDD journal.md` (first and last dates covered in the extracted block).
  2. Keep recent entries in `JOURNAL.md` (e.g., the last few days or ~20 entries) so the active log is never left empty and retains immediate context.

### Compact Format
Natural chronological order (*append* at the bottom). Multiple entries on the same day group under a single date heading:

```markdown
# 2026-11-28
1015 - #decision - Chose phased migration approach to reduce production risk.
1840 - #milestone - Delivered final security report (`Final Executive Report.pdf`).
1910 - Added updated architecture diagrams to `_04 Raw/`.
```

- **Date:** `# YYYY-MM-DD`.
- **Entry:** `HHMM - [#tag1 #tag2 - ]<concise text>`.
- **Tags:** optional; use only when they add consistent, useful classification (e.g., `#milestone`, `#decision`, `#blocker`, `#change`).
- **References:** include relative paths inline in backticks when helpful to locate key artifacts.

### Initiative and Writing Criteria
- **Mandatory agent initiative:** agents must take the initiative and write to `JOURNAL.md` **autonomously, without waiting for the user to ask**, whenever a significant event occurs.
- **Filter rule (*deferred utility test*):** before writing an entry, ask: **will this still matter when resuming the topic in a week or a month?**
- **DO write:**
  1. **Milestone or deliverable:** a meaningful deliverable is completed, approved, or shipped, or the topic changes phase/status.
  2. **Structural or scope change:** a subtopic is created or archived, the topic is reorganized, or core goals/requirements change.
  3. **Lasting, high-impact decision:** choice of approach, architecture, vendor, criterion, or key rejection that shapes future work (not minor, easily reversible tweaks).
  4. **Real blocker or pivot (and its final resolution):** serious impediment halting progress (external dependency, structural constraint) or forcing a change in strategy, plus its definitive resolution.
- **DO NOT write:**
  - Minor technical errors or routine bugs resolved during normal debugging.
  - Exploratory queries with no lasting conclusions.
  - Minor formatting tweaks, typos, or discarded intermediate drafts.
- **Immediacy without noise:** record each significant event as soon as it materializes (do not wait for an explicit "end of session" that may never happen). If work on the same day continues on the same event or deliverable, update or expand that entry instead of fragmenting it into step-by-step micro-entries.

---

## 6. Knowledge System: `_02 Wiki`

`_02 Wiki/` stores structured Markdown knowledge shared between humans and agents within the node's scope.

- **On-request maintenance:** agents only create or update documentation in `_02 Wiki/` when requested by the user (to avoid documenting trivial noise uncontrollably).
- **Default structural conventions** *(overridable by the user in `AGENTS.md`)*:
  - **Dedicated `AGENTS.md`:** reserved strictly for internal rules on how to write, organize, and add new content inside the wiki.
  - **Main index (`INDEX.md`):** entry point linking to the main sections and pages of the wiki.
  - **Structured navigability:** documents should be organized by topic and linked together using **relative hyperlinks**, avoiding orphan pages or flat unindexed dumps.

---

## 7. AI Workspace (`_00 AI-Workspace`) & Core Framework CLI

`_00 AI-Workspace/` is the autonomous workspace managed by agents for scripts, scratch files, and internal utilities.

- **Visibility rule (same mechanic as `_02 Wiki`):** any important, stable utility available in `_00 AI-Workspace/` must be announced and documented in the **parent node's `AGENTS.md`** so agents know about it immediately. The internal `AGENTS.md` inside `_00 AI-Workspace/` is reserved strictly for internal conventions on how to organize or create new files inside that folder.

### Core CLI (`ct.py` & `ct.ps1`)
The framework includes a zero-dependency CLI in two equivalent editions (`ct.py` for Python 3 and `ct.ps1` for Windows PowerShell 5.1+), installed in `<root>/_00 AI-Workspace/` and documented in the root `AGENTS.md`:

| Subcommand | Purpose |
| :--- | :--- |
| **`context [topic]`** | Prints the full `AGENTS.md` inheritance chain (`root → ancestors → topic`, supports partial topic names), lists on-demand `AGENTS_<slug>.md` companions, and flags maintenance warnings. |
| **`journal [filters]`** | Builds a unified chronological timeline across all `JOURNAL.md` files (plus `_03 Journal/` with `--archived`/`-Archived`), filterable by days (`--days`/`-Days`), dates (`--since`/`--until`), topic scope (`--scope`), `#tag` (`--tag`), text (`--query`), and limit (`--limit`). |
| **`check`** | Scans the entire ContextTree for `JOURNAL.md` (> 50 KB / 900 lines), `*Output` folders (> 50 active files), and `Archived/` (> 300 flat items). |
| **`init <path>`** | Initializes a new ContextTree root, copies the `AGENTS.md` template (`--lang en\|es`), installs `ct.py`/`ct.ps1` into `_00 AI-Workspace/`, and writes `~/.context-tree.json`. |

*(The framework remains 100% functional with plain files and no scripts; the CLI accelerates and makes repetitive agent tasks deterministic).*

---

## 8. Agent Autonomy Matrix

| Element | Role | Agent Autonomy |
| :--- | :--- | :--- |
| **`AGENTS.md`** | Node context, directives & key utilities (full root → topic inheritance) | Autonomous for recurring general rules; caution proportional to level; do not alter consolidated directives without reason or user request. |
| **`AGENTS_<slug>.md`** | Optional task-specific operational directives | Read when the task requires it; same governance as `AGENTS.md`. |
| **`JOURNAL.md` / `_03 Journal`** | Node chronological log | **Autonomous by own initiative** (no user prompt needed) applying relevance criteria; rotates automatically above ~50 KB. |
| **`_00 AI-Workspace`** | AI scripts, tools, and scratch files | Fully autonomous AI management (its internal `AGENTS.md` only governs organizing/creating files inside; important utilities belong in the parent `AGENTS.md`). |
| **`_01 Apps`** | Finished applications for the user | Upon user request (finished products only; in-progress apps live in a topic). |
| **`_02 Wiki`** | Shared human-AI structured knowledge | **Strictly upon user request.** |
| **`_04 Raw`** | Original external sources (literal archive) | **Strictly read-only** (never modify, rename, or delete). |
| **`_05 Input`** | User-to-AI inbox | Read-only by default; move or process files only when requested or specified in `AGENTS.md`. |
| **`_06 Output`** | Default AI output (`YYYYMMDD hhmm <name>.<ext>`) | Free write by default; automatically archive to `Archived/` above 50 files (`Archived/YYYY/` above 300 archived items). |
| **`_07 Topics`** | Recursive subtopics | Create, rename, or archive upon user request or consensus. |
| **Topic root** | Structured topic documents and subfolders | Create, edit, or reorganize only with user consensus. |

---

## 9. Example Working Tree

```text
ContextTree/
├── _00 AI-Workspace/
│   ├── AGENTS.md                               # Internal rules for organizing files in _00 AI-Workspace
│   ├── ct.ps1                                  # Core CLI (Windows PowerShell)
│   └── ct.py                                   # Core CLI (Python 3)
├── _01 Apps/
│   └── invoice-converter/
│       └── app.py
├── _02 Wiki/
│   ├── AGENTS.md
│   ├── INDEX.md
│   ├── context-tree-guide.md
│   └── tools/
│       └── useful-commands.md
├── _03 Journal/
│   └── 20250201-20260730 journal.md            # Created after first root journal rotation
├── _05 Input/
│   └── pending-ideas.txt
├── _06 Output/
│   ├── Archived/
│   │   ├── 20251018 1420 Q3 Reading Notes.md
│   │   └── 20251102 1000 Annual Review.md
│   ├── 20261104 0915 Work Laptop Comparison.html
│   ├── 20261119 1940 Domain Renewal Email Draft.md
│   └── 20261128 1830 Keyboard Shortcuts Cheatsheet.md
├── _07 Topics/
│   ├── _Consulting/                            # Topic 1.1 (open area)
│   │   ├── _07 Topics/
│   │   │   ├── _NordCargo Logistics Platform/             # Topic 1.1.1 (open project)
│   │   │   │   ├── _01 Apps/
│   │   │   │   │   └── rate-simulator/
│   │   │   │   │       └── index.html
│   │   │   │   ├── _02 Wiki/
│   │   │   │   │   ├── AGENTS.md
│   │   │   │   │   ├── INDEX.md
│   │   │   │   │   ├── logistics-domain.md
│   │   │   │   │   └── integrations/
│   │   │   │   │       └── customs-api.md
│   │   │   │   ├── _04 Raw/
│   │   │   │   │   └── nordcargo-master-agreement.pdf
│   │   │   │   ├── _05 Input/
│   │   │   │   │   └── october-meeting-notes.txt
│   │   │   │   ├── _06 Output/
│   │   │   │   │   ├── 20261002 1105 Kickoff Summary.md
│   │   │   │   │   ├── 20261005 1715 Q4 Roadmap.md
│   │   │   │   │   ├── 20261014 1640 Integration Risk Matrix.html
│   │   │   │   │   └── 20261028 0950 Support SLA Proposal.md
│   │   │   │   ├── _07 Topics/
│   │   │   │   │   ├── _tracking-module/                  # Topic 1.1.1.1 (external repo)
│   │   │   │   │   │   ├── _06 Output/
│   │   │   │   │   │   │   ├── 20261108 1310 Bottleneck Trace.md
│   │   │   │   │   │   │   └── 20261112 0930 GPS Latency Analysis.html
│   │   │   │   │   │   ├── AGENTS.md                      # References external local code repo
│   │   │   │   │   │   └── JOURNAL.md
│   │   │   │   │   ├── 20261118 OPS-112 DB Migration/     # Topic 1.1.1.2 (temporal task)
│   │   │   │   │   │   ├── _04 Raw/
│   │   │   │   │   │   │   └── production-schema.sql
│   │   │   │   │   │   ├── _05 Input/
│   │   │   │   │   │   │   └── maintenance-window.txt
│   │   │   │   │   │   ├── _06 Output/
│   │   │   │   │   │   │   ├── 20261118 1220 Large Tables Impact.md
│   │   │   │   │   │   │   ├── 20261119 1045 Downtime Estimates.html
│   │   │   │   │   │   │   └── 20261119 1605 Rollback Plan.md
│   │   │   │   │   │   ├── AGENTS.md
│   │   │   │   │   │   ├── AGENTS_deployment-checklist.md
│   │   │   │   │   │   ├── JOURNAL.md
│   │   │   │   │   │   └── Migration Procedure v2.md
│   │   │   │   │   └── Archived/
│   │   │   │   │       └── 20260410 Routing Engine PoC/
│   │   │   │   │           ├── AGENTS.md
│   │   │   │   │           └── 20260428 PoC Conclusions.md
│   │   │   │   ├── AGENTS.md
│   │   │   │   └── JOURNAL.md
│   │   │   └── 20260915 FinCore Security Audit/           # Topic 1.1.2 (temporal project)
│   │   │       ├── _04 Raw/
│   │   │       │   └── fincore-current-architecture.pdf
│   │   │       ├── _06 Output/
│   │   │       │   ├── 20260916 1015 Architecture Review Notes.md
│   │   │       │   ├── 20260919 1730 Preliminary Findings.md
│   │   │       │   └── 20260922 1140 Vulnerability Report.html
│   │   │       ├── AGENTS.md
│   │   │       ├── JOURNAL.md
│   │   │       └── Final Executive Report.pdf
│   │   ├── AGENTS.md
│   │   └── JOURNAL.md
│   └── 20260301 Home Renovation/               # Topic 1.2 (no subtopics; uses own subfolders)
│       ├── _02 Wiki/
│       │   ├── AGENTS.md
│       │   ├── INDEX.md
│       │   └── materials-and-vendors.md
│       ├── _04 Raw/
│       │   ├── contractor-A-quote.pdf
│       │   └── contractor-B-quote.pdf
│       ├── _05 Input/
│       │   └── architect-visit-notes.txt
│       ├── _06 Output/
│       │   ├── 20260308 1810 Questions for Contractor A.md
│       │   ├── 20260318 1920 Quote Comparison.html
│       │   └── 20260325 2015 Estimated Timeline.md
│       ├── AGENTS.md
│       ├── JOURNAL.md
│       ├── Permits/
│       │   └── Approved Minor Works Permit.pdf
│       └── Floorplans/
│           └── Final Layout Plan.pdf
├── AGENTS.md                                   # Global directives and top-level map
└── JOURNAL.md                                  # Global ContextTree log
```

---

## 10. Planned Evolution (Out of Scope for v1)

- **Extended human guide:** a more didactic, step-by-step introduction for newcomers (this v1 prioritizes operational conciseness for agents and already-familiar users).
- **Infrastructure annexes** (cloud synchronization, multi-machine setups, corporate environments).
