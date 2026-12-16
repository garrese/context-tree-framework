# ContextTree Framework Specification

**Version:** 1.3.0  
**Date:** 2026-12-16  
**Repository:** https://github.com/garrese/context-tree-framework

---

## 1. Purpose and Principles

**ContextTree** is a workspace and context organization framework—built on folder conventions, naming rules, and operational protocols—designed for sustained collaboration with AI agents over a **unified, persistent context**.

### Goals
- **Continuity over ephemeral chats:** replace isolated sessions and scattered folders with persistent knowledge, logs, tasks, memos, and directives stored in plain files.
- **Tool independence (agent-agnostic):** all operational memory and knowledge live in standard files (primarily Markdown), never locked inside a specific AI client (Claude Code, Codex, Antigravity, Cursor, Gemini CLI, etc.).
- **Habit shift:** crystallize conversation outcomes into deliverables (`_Output`), chronological logs (`JOURNAL.md`), active tasks (`TODO.md`), context and directives (`AGENTS.md`), reusable AI spaces (`__AI-Workspace`), and structured knowledge (`__Wiki`).

### Ergonomic Principles
1. **Minimal nesting and lazy creation:** create only the folders and files each node actually needs. Recent or active work stays visible at the first level, while older items move into archive folders solely to keep navigation clean (without becoming obsolete or excluded from consultation).
2. **Natural alphabetical sorting:** the entire layout is designed to read cleanly when sorted by name (`__` for auxiliary framework folders at the top, `_` for primary workflow folders below, `_` to pin open topics, `YYMMDD` / `YYMMDD hhmm` prefixes for chronological order).
3. **Infrastructure-agnostic:** this specification defines only the logical file layout and agent protocols. Any cloud sync, backup, or local environment setup is documented separately inside each instance's `AGENTS.md`.

---

## 2. Fractal Architecture: The Node (Root and Topics)

The **ContextTree root** and every **Topic** share the exact same recursive structural pattern. This lets you work at any scale—from a high-level area down to a concrete sub-task—under a single set of rules.

### Node Structure

```text
<Node>/
├── __AI-Workspace/      # Autonomous internal AI space (scripts, temp files, memos/)
├── __Journal/           # Rotated JOURNAL.md archives (lazy; no Archived/ subfolder)
├── __Wiki/              # Shared human-AI structured knowledge (Markdown)
├── _Input/              # User-provided input material and original external sources
├── _Output/             # AI output (reports, analyses, drafts)
├── _Topics/             # Recursive subtopics
├── AGENTS.md            # Node directives and recurring context
├── AGENTS_<slug>.md     # Optional on-demand companion AGENTS
├── JOURNAL.md           # Active chronological log for this node
├── TODO.md              # Active pending tasks for this node (open format)
└── <topic-specific documents, files, and subfolders>
```

> **Lazy creation rule:** every element above is optional. A simple topic may contain only `_Input/`, `_Output/`, `AGENTS.md`, and its own files; `__Journal/` does not exist until `JOURNAL.md` rotates for the first time.
>
> **Customization:** any framework rule can be adapted by editing the `# ContextTree Framework` block directly in root `AGENTS.md` (`explicit` autonomy; keep this in mind when upgrading versions) or overriding it in `# Curated Context` or a specific topic.

### Autonomy Levels

ContextTree defines three autonomy levels, using common English identifiers across all languages.

| Level | Agent Behavior |
| :--- | :--- |
| **`explicit`** | Act only upon explicit user instruction or prior confirmation. |
| **`coordinated`** | Act without prior permission when a change is agreed, implied by the task, or an obvious fix or maintenance need, **always notifying the user**; ask confirmation for structural, destructive, or uncertain changes. |
| **`free`** | Full autonomy on own initiative, with no permission or notification required. |

### Autonomy by Element

| Element | Role | Autonomy |
| :--- | :--- | :--- |
| **`AGENTS.md`** | Node context and recurring directives (inherited root → topic) | `explicit` zone + `free` zone (default) |
| **`AGENTS_<slug>.md`** | **Companion AGENTS** with on-demand operational directives | `explicit` zone + `free` zone (default) |
| **`TODO.md`** | Active pending tasks for the node (open format) | `coordinated` |
| **`JOURNAL.md`** | Active chronological log for the node (rotates into `__Journal/` > ~50 KB) | `free` |
| **`__AI-Workspace/`** | AI scripts, tools, temp files, and memos (`memos/YYMMDD <name>.md`; archives > 25 → 15) | `free` |
| **`__Wiki/`** | Shared human-AI structured knowledge (Markdown) | `coordinated` |
| **`_Input/`** | User-provided input material and original external sources; includes `_INDEX.md` briefly describing its contents | `explicit` (`_INDEX.md`: `free`) |
| **`_Output/`** | AI output (`YYMMDD hhmm <name>.<ext>`); auto-archives into `Archived/` > 25 files keeping ~15 visible | `coordinated` |
| **`_Topics/`** | Recursive subtopics | `coordinated` |
| **Topic root** | Topic-specific documents, files, and subfolders | `coordinated` |

### Hard Base Names vs. Soft Prefixes
- Prefix conventions (**`__`** for auxiliary folders at the top, **`_`** for primary workflow folders right above topic content) are **soft**: they keep folders cleanly grouped without requiring users to memorize numbers, while allowing individual instances to adjust prefixes if needed.
- Base names (**`AI-Workspace`**, **`Journal`**, **`Wiki`**, **`Input`**, **`Output`**, **`Topics`**) are the **hard specification**. Automated tooling and agent searches must match these folders by base name ignoring any optional prefix (including legacy `_N ` numeric prefixes).

### Subtopic (`_Topics`) vs. Root Subfolder
- **Topic root (free documents and subfolders):** the place for topic-specific documents, files, and folders—such as drafts, final deliverables, structured collections, media files, scripts, or other tools. Its internal organization is completely free.
- **Subtopic in `_Topics`:** create a subtopic only when an initiative inside the topic needs its own lifecycle and framework structure (`_Input`, `_Output`, `TODO.md`, `JOURNAL.md`, `AGENTS.md`, etc.).

### Internal Content vs. External Resources
A topic may store files directly or act as a **context layer** over resources located outside ContextTree (for example, external code repositories, installed applications, or heavy media libraries). In that case, the topic's `AGENTS.md` references those external paths or URLs.

---

## 3. Naming, Format, Metadata, and Archiving

| Element | Naming Format | Example |
| :--- | :--- | :--- |
| **Root folder** | Free and distinctive | `ContextTree`, `My-ContextTree` |
| **Auxiliary framework folders** | `__<BaseName>` | `__AI-Workspace`, `__Journal`, `__Wiki` |
| **Primary framework folders** | `_<BaseName>` | `_Input`, `_Output`, `_Topics` |
| **Open topic (pinned)** | `_<Short name>` or `_[<ID>] <Short name>` | `_Consulting` |
| **Temporal topic** | `YYMMDD [<ID>] <Short name>` | `261118 OPS-112 DB Migration` |
| **Files in `_Output`** | `YYMMDD hhmm <short name>.<ext>` | `261130 1913 Architecture report.md` |
| **Node directives** | `AGENTS.md` | `AGENTS.md` |
| **Companion AGENTS** | `AGENTS_<lowercase-hyphen-slug>.md` | `AGENTS_deploy-checklist.md` |
| **Active tasks** | `TODO.md` | `TODO.md` |
| **Active log** | `JOURNAL.md` | `JOURNAL.md` |
| **Rotated log** | `YYMMDD-YYMMDD journal.md` | `250312-260415 journal.md` |
| **Memo (temporary working note)** | `__AI-Workspace/memos/YYMMDD <name>.md` | `261119 gps-latency-debug.md` |

### Document Format
- AI-generated documents use **Markdown (`.md`)**, or **self-contained HTML (`.html`)** when charts, diagrams, or visual/interactive elements are needed beyond what Markdown offers.

### Metadata Headers in AI-Generated Documents
Inspired by Agent Skills' *progressive disclosure*, documents include a compact opening header so agents (and humans) can inspect what a file contains by reading only its first few lines before loading the full document.

- **In `AGENTS.md` and companion AGENTS (`AGENTS_<slug>.md`):** include YAML frontmatter with `description`. In `AGENTS.md`, describe in 1 concrete sentence **what the topic is about and its real scope**, avoiding redundant meta-phrases about the file's role (e.g., ✅ `NordCargo database migration from Oracle to PostgreSQL and rollback plan.` vs. ❌ `Directives, working context, and resources for the migration topic.`). In a companion AGENTS, state which specific task it serves and when to load it.
- **In `_Output/` (single-generation outputs):** because many files accumulate here, opening headers make it easy to build quick description indexes and filter results. `description` and `model` are **required**; `tags` is **optional**.
- **In `__AI-Workspace/memos/`:** YAML frontmatter with a 1-sentence `description` (identifying the thread or subtask), used by `ct context` to list active memos without loading their body.
- **In other `.md` and `.html` files (`__Wiki/` and topic root):** the rule is much softer, as these files are often edited iteratively by multiple agents or the user and their role is usually clear from context. Including at least `description` is considered **good practice**, without requiring `model` or `tags`.
- **Does NOT apply to:** `JOURNAL.md`, `TODO.md`, or external files in `_Input/`. To make up for that lack of self-description in `_Input/`, agents proactively create and maintain (**`free`**) an **`_Input/_INDEX.md`** file with a brief description of the folder's documents and structure (without altering original files or archiving `_INDEX.md`).

**Markdown (`.md`) — YAML Frontmatter:**
```markdown
---
description: Cost and latency comparison across three storage providers for NordCargo.
model: Gemini 4 Pro
tags: [architecture, costs, storage]
---

# Storage Provider Comparison
```
- `description`: one concise sentence explaining what the file contains and what it is useful for *(required in `_Output/`; good practice elsewhere)*.
- `model`: free-form, indicative name based on whatever the agent knows about its own model, no rigid format; if unknown, use `default` *(required in `_Output/`; optional elsewhere)*.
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
- `description` and `model` *(required in `_Output/`, using `default` if the agent does not know its model; `description` good practice elsewhere)*, `keywords` *(optional; each implementation decides whether to organize tags or leave them free-form)*.

### Topic Lifecycle
- **Pin / unpin:** prefixing `_` pins an open topic at the top in alphabetical sorting. A topic may switch state (gain or drop `_` and date) as it evolves.
- **Closing and archiving:** when closing a temporal topic, move it to `_Topics/Archived/`. When closing an open (pinned) topic, remove `_`, **prepend a `YYMMDD` date**, and move it to `_Topics/Archived/`.

### Archiving System (`Archived/` and `Archived/YYYY/`)
- **Purpose (navigation hygiene, not obsolescence):** archiving exists solely to keep first-level folders manageable for human browsing (e.g., avoiding hundreds of files directly in `_Output/`). Archived items are **not** obsolete or discarded; they remain consultable knowledge of the node and should not be blindly excluded from searches.
- Applies to accumulative folders: `_Input`, `_Output`, `_Topics`, `__AI-Workspace/memos` (does not apply to `__Journal`, which stores rotated files directly without an `Archived/` subfolder).
- **Flat by default:** archived items go directly into `Archived/`.
- **Annual subfolders only at high volume:** subdivide into `Archived/YYYY/` only when `Archived/` exceeds **300 items** (using the date prefix, or creation/modification year in `_Input`).
- **Active limits:**
  - In `_Output/` and `__AI-Workspace/memos/`: threshold of **25 active files**; when exceeded, archive the oldest into `Archived/` keeping the **15 most recent** visible (never auto-deleted, preserving clues if a project resumes months later).
- **Autonomous maintenance:** agents execute `JOURNAL.md` rotation and archiving of `_Output/` and `__AI-Workspace/memos/` autonomously when thresholds are exceeded (or by invoking `ct maintain`) **only from environments capable of running scripts**.

---

## 4. Directives System: `AGENTS.md` and Companion AGENTS

`AGENTS.md` acts as the living contract of context and recurring rules for agents in each node.

### Context Inheritance
- When working in a topic, the agent must load the **full `AGENTS.md` inheritance chain** from the ContextTree root down to the active topic (order: root → ancestors → current topic), preferring the bundled CLI scripts (`__AI-Workspace/ct.py` or `ct.ps1 context <topic>`) whenever available.
- **Precedence:** on conflict between levels, the more specific level prevails over higher levels.

### Two-Zone Structure and Governance
- When creating `AGENTS.md` (or a companion AGENTS), it is divided into two H1 sections:
  - **`# Curated Context` (`explicit`)**: fine-grained rules, firm decisions, stable preferences, or context the user wants protected from autonomous edits.
  - **`# Working Context` (`free`)**: active, operational, or lower-supervision context that agents build, maintain, and prune freely. When reviewed by the user, lasting items can be promoted to `# Curated Context` and stale notes pruned.
- **Write target (`AGENTS.md` vs. `# Curated Context`):** `# Working Context` is the default destination for all agent writes. A general request to *"write/add/update something in `AGENTS.md`"* is **not** an explicit instruction to edit `# Curated Context`—even for rules, decisions, or preferences; `# Curated Context` is edited only by the user or by an agent upon explicit instruction targeting that zone (or prior confirmation). This prevents agents from prematurely locking context into the protected zone where future sessions cannot refine or prune it autonomously.
- If a user customizes the file's autonomy levels, they choose their own headings to delimit zones.
- In the **root `AGENTS.md`**, the framework block lives under **`# ContextTree Framework`** (`explicit` autonomy), followed by the root node's **`# Curated Context`** and **`# Working Context`**. Users can adapt the framework by editing that block directly (keeping upgrades in mind) or overriding rules in `# Curated Context`.
- **Zone precedence:** if both zones conflict, the stricter zone (`# Curated Context`) always prevails.
- **Proactive initiative & scope boundaries:** agents should proactively build, refine, and prune in `# Working Context` (without waiting to be asked) any lasting context that avoids repeating explanations in future sessions—for example, context about the **user** (profile, role, working style), the **organization, business, or topic domain**, the **technical environment and tools**, or **recurring conventions, preferences, and known pitfalls**—without limiting themselves to these areas. Keep active tasks in `TODO.md` and chronological history in `JOURNAL.md`, and avoid exhaustive inventories of `_Input/`, `_Output/`, or `_Topics/`.

### Resource References and Subfolder `AGENTS.md`
- **What to reference in `AGENTS.md`:** mention only key resources an agent needs up front (key utilities/scripts in `__AI-Workspace/`, `__Wiki/` scopes, core root documents, companion AGENTS, or external repos/paths), **excluding `_Topics/` subtopic listings** (discoverable directly by name, `description`, or `ct topics`, unless there is a real cross-cutting dependency).
- **Soft vs. exact references:** use **soft references** (abstract themes or scopes) for living knowledge or folders likely to reorganize (e.g., topics in `__Wiki/`), letting the agent search inside them; reserve **exact references** (literal paths) for stable entry points or executables (key scripts in `__AI-Workspace/`, companion AGENTS, external repos/paths, and fixed core documents).
- **Internal subfolders with their own `AGENTS.md` (`__Wiki/`, `__AI-Workspace/`, or topic-root subfolders):** their internal `AGENTS.md` is reserved strictly for rules on **how to organize or work inside** that folder; *what lives there and when to go there* belongs in the parent node's `AGENTS.md`, since agents do not read a subfolder's internal `AGENTS.md` until deciding to enter it.

### Companion AGENTS (`AGENTS_<slug>.md`)
- Used strictly for **optional context or task-specific procedures** not needed in every session (e.g., how to fill a recurring form or a deployment checklist). Placed in the same node and referenced in one line in `AGENTS.md`.
- Agents read companion AGENTS only when the task requires them.
- **Rule vs. length:** do not move rules into a companion AGENTS purely because they are long. Rules applying to **all** tasks in a node belong in `AGENTS.md`.
- **Difference from `__Wiki`:** a companion AGENTS holds **scoped operational instructions for AI**; `__Wiki` holds **shared structured knowledge** for both humans and agents.

---

## 5. Active Tasks: `TODO.md`

Each node may optionally contain an open-format **`TODO.md`** file for active pending tasks within that node's scope (`coordinated`).

- **Keep it lean:** add pending items, update progress, and **delete completed tasks** instead of letting done checkboxes accumulate; if completing a task represents a lasting milestone or decision, log it in `JOURNAL.md`.

---

## 6. Logging System: `JOURNAL.md` and `__Journal`

Each node has its own **local chronological log** (`JOURNAL.md`): the root logs only global ContextTree changes, and concrete work goes into its topic's `JOURNAL.md` at the matching level (no duplication across journals). Users can scan any topic's history directly, and agents can build cross-topic timelines via `ct journal`.

### Location and Rotation
- The active log always lives at the node root as **`JOURNAL.md`**.
- **`__Journal/`** is created lazily on the first rotation and stores historical log files directly (no `Archived/` subfolder).
- **Size-based rotation (not yearly):** rotate only when `JOURNAL.md` exceeds **~50 KB** (roughly **800–1000 lines**).
- **Autonomous execution (`free`):** when the threshold is exceeded (or via `ct maintain`):
  1. Extract the older date blocks to `__Journal/YYMMDD-YYMMDD journal.md` (first and last date in the extracted block).
  2. Keep recent entries (e.g., recent days or ~20 latest entries) in `JOURNAL.md` so the active log never loses immediate context.

### Compact Format
Reverse chronological order (*prepend* at the top of the file: newest dates and entries first, oldest at bottom). Multiple entries on the same day share a single date heading:

```markdown
# 2026-12-06
1910 - Added new batch of diagrams in `_Input/`.
1840 - #milestone - Delivered final security report (`Final executive report.pdf`).
1015 - #decision - Chose phased migration approach to reduce production risk.

# 2026-12-02
1620 - #change - Created initial structure for the security audit topic.
```

- **Date heading:** `# YYYY-MM-DD` (ISO-8601 inside the file for unambiguous reading and CLI date filtering).
- **Entry:** `HHMM - [#tag1 #tag2 - ]<concise text>`.
- **Tags:** optional; use only when they add consistent value (e.g., `#milestone`, `#decision`, `#blocker`, `#change`).
- **References:** cite relative paths inline in backticks when helpful.

### Initiative and Writing Criteria
- **Mandatory agent initiative (`free`):** agents must write to `JOURNAL.md` **autonomously, without waiting to be asked**, whenever a significant event occurs.
- **Filter rule (*deferred usefulness test*):** before logging, ask whether **it will still matter to remember this when returning to the topic in a week or a month**.
- **DO log:**
  1. **Milestone or deliverable:** a meaningful deliverable is completed, approved, or shipped, or the topic changes phase/status.
  2. **Structural or scope change:** a subtopic is created/archived, the topic structure changes, or core requirements shift.
  3. **Lasting decision:** an approach, architecture, vendor, criterion, or major discard that shapes future work.
  4. **Real blocker or pivot (and its final resolution):** a serious impediment halting progress or forcing a change of direction, plus its resolution.
- **DO NOT log:** minor technical bugs resolved during routine debugging, exploratory queries without lasting conclusions, minor formatting tweaks, or discarded drafts.
- **Immediacy without noise:** log as soon as the event materializes. If same-day work continues on the same event/deliverable, update or expand the existing entry instead of fragmenting into micro-entries.

---

## 7. Knowledge System: `__Wiki`

`__Wiki/` stores shared human-AI structured Markdown knowledge scoped to the node (`coordinated`):

- **Own `AGENTS.md` (optional):** solely for internal rules on how to author and organize wiki pages.
- **Home page (`_HOME.md`):** top-sorted entry point linking to major sections and pages.
- **Structured navigability:** organize pages by theme and connect them via **relative hyperlinks**, avoiding orphaned pages or flat unindexed dumps.

---

## 8. AI Space (`__AI-Workspace`)

`__AI-Workspace/` is the autonomous space (`free`) for agent scripts, temporary files, internal utilities, and working memos. Its internal `AGENTS.md` (if present) only defines rules for organizing or creating files inside that folder.

### Memos (`__AI-Workspace/memos/`)

**Memos** are temporary working memory (loaded **on demand**) for a specific in-flight thread—investigations, complex debugging, open designs, or subtasks whose intermediate context would be costly to reconstruct if the chat ends abruptly—without opening a full subtopic in `_Topics/`.

**Boundary across AI context elements:**

| | **Cross-cutting (ALWAYS loaded on topic entry)** | **Scoped to 1 task/thread (loaded ON DEMAND)** |
| :--- | :--- | :--- |
| **Stable / reusable** | **`AGENTS.md`** *(topic context and rules)* | **Companion AGENTS** (`AGENTS_<slug>.md`) *(recurring procedures)* |
| **Temporary / in flight** | **`TODO.md`** *(concise list of active pending items)* | **`__AI-Workspace/memos/`** *(working memory for that thread)* |

- **Cutoff rule (`AGENTS.md` vs. `memos/`):** if you open this topic next month to work on *something else* and still need that information loaded automatically, it belongs in `AGENTS.md` (`# Working Context`); if it only matters when resuming *this* specific thread, it belongs in `memos/`. **Does NOT belong here:** lasting context (`AGENTS.md`), clean task checklists (`TODO.md`), closed milestones (`JOURNAL.md`), or user deliverables (`_Output/`).
- **Creation and format:** one `YYMMDD <name>.md` file per thread (with 1-sentence `description` frontmatter). Do **not** create for trivial tasks or facts easily rediscoverable from project files; reuse an existing active memo when continuing the same thread.
- **Incremental in-place updates:** update during the turn whenever a costly-to-reconstruct finding appears (never relying on "session close"). **Rewrite and condense** the current state: progress, **discarded paths and why**, live clues and hypotheses, rough design sketches. Do not transcribe the chat step by step or paste full console logs.
- **Discovery and archiving (never delete):** `ct context [topic]` lists active memos (`filename — description`) without loading their body. When noticing a clearly closed or superseded thread, promote lasting learnings to their proper place and move the file to `memos/Archived/`; above **25 active files**, archive the oldest keeping **15 visible** (autonomously or via `ct maintain`).

### Core CLI (`ct.py` and `ct.ps1`)
ContextTree ships a zero-dependency CLI in two equivalent versions (`ct.py` for Python 3 and `ct.ps1` for Windows PowerShell 5.1+), installed in `<root>/__AI-Workspace/` and documented in the root `AGENTS.md`:

| Subcommand | Purpose |
| :--- | :--- |
| **`context [topic]`** | Prints the full `AGENTS.md` inheritance chain (`root → ancestors → topic`, supports partial names prioritizing active topics with fallback to `Archived/`), prints the target node's `TODO.md` if present, lists available companion AGENTS and active memos (`__AI-Workspace/memos/`), and flags maintenance warnings. |
| **`topics [topic]`** | Lists subtopics of the root or a topic alongside each subtopic's `AGENTS.md` frontmatter `description`. Supports `--recursive`/`-Recursive` (`-r`) to walk the full tree and `--archived`/`-Archived` to include archived topics. |
| **`search [query]`** | Layered content search and metadata catalog (`description`, `tags`/`keywords`). Layers: `agents`, `wiki`, `root`, `outputs`, `memos`, `input` (`_Input/_INDEX.md`), `input-raw`, `journal`, `workspace`. Defaults to `agents,wiki` and includes `Archived/` (active results first; use `--not-archived`/`-NotArchived` to exclude). Supports `--layers`, `--include`, `--deep` (`agents,wiki,root,outputs,memos,input`), `--all`, multi-topic `--scope` (comma-separated or repeatable), `--tag`, `--meta-only`, `-C`/`--context`, `--max-matches`, and `--limit` (default 20, `0` unlimited, reporting truncated totals). Without `query`, lists matching metadata entries. |
| **`journal [filters]`** | Builds a unified chronological timeline across all `JOURNAL.md` files, `__Journal/`, and `Archived/` by default (use `--not-archived`/`-NotArchived` to exclude rotated/archived logs), filterable by `--days`, `--since`/`--until`, multi-topic `--scope`, `--tag`, `--query`, and `--limit`. |
| **`check`** | Scans the entire ContextTree for `JOURNAL.md` (> 50 KB / 900 lines), `*Output` and `__AI-Workspace/memos/` folders (> 25 active), `Archived/` (> 300 flat items), and CLI-vs-`AGENTS.md` version mismatches (linking to `releases/` for migration notes). |
| **`maintain [options]`** | Automatically rotates oversized `JOURNAL.md` files into `__Journal/YYMMDD-YYMMDD journal.md` and archives oldest `*Output` and `__AI-Workspace/memos/` files keeping the 15 most recent active. Supports `--dry-run`/`-DryRun` and multi-topic `--scope`/`-Scope`. |
| **`init <path>`** | Initializes a new ContextTree root from the canonical template (`--lang en\|es`), installs `ct.py`/`ct.ps1` into `__AI-Workspace/`, and writes `~/.context-tree.json`. |

*(Root resolution order in the CLI: `--root` → upward auto-detection from current working directory or script location → `~/.context-tree.json` → `CONTEXT_TREE_ROOT`. This ensures safe operation when multiple ContextTree instances—such as work and personal—exist on the same machine.)*

*(In environments without script execution or CLI access—for example, web or cloud agents operating through connectors—the framework still applies in full: agents must follow all rules and conventions, including loading the full `AGENTS.md` chain, using available tools, omitting only autonomous threshold maintenance such as `JOURNAL.md` rotation and folder archiving, which is reserved for environments capable of running scripts.)*

---

## 9. Working Tree Example

```text
ContextTree/
├── __AI-Workspace/
│   ├── AGENTS.md                               # Internal layout rules for __AI-Workspace
│   ├── ct.ps1                                  # Core CLI (Windows PowerShell)
│   └── ct.py                                   # Core CLI (Python 3)
├── __Journal/
│   └── 250201-260730 journal.md                # Created after first root journal rotation
├── __Wiki/
│   ├── _HOME.md
│   ├── AGENTS.md
│   └── tooling/
│       └── useful-commands.md
├── _Input/
│   ├── _INDEX.md                               # Descriptive index proactively maintained by agents (free)
│   └── pending-ideas.txt
├── _Output/
│   ├── Archived/
│   │   ├── 251018 1420 Q3 reading summary.md
│   │   └── 251102 1000 Annual review.md
│   ├── 261104 0915 Work laptop comparison.html
│   └── 261128 1830 Quick shortcuts guide.md
├── _Topics/
│   ├── _Consulting/                            # Level 1 (open area)
│   │   ├── _Topics/
│   │   │   ├── _NordCargo Logistics Platform/  # Level 2 (open project)
│   │   │   │   ├── __Wiki/
│   │   │   │   │   ├── _HOME.md
│   │   │   │   │   ├── AGENTS.md
│   │   │   │   │   └── customs-api.md
│   │   │   │   ├── _Input/
│   │   │   │   │   ├── _INDEX.md
│   │   │   │   │   ├── nordcargo-master-contract.pdf
│   │   │   │   │   └── october-meeting-notes.txt
│   │   │   │   ├── _Output/
│   │   │   │   │   ├── 261002 1105 Kickoff summary.md
│   │   │   │   │   └── 261014 1640 Integration risk matrix.html
│   │   │   │   ├── _Topics/
│   │   │   │   │   ├── _tracking-module/       # Level 3 (external code repo)
│   │   │   │   │   │   ├── __AI-Workspace/
│   │   │   │   │   │   │   └── memos/
│   │   │   │   │   │   │       └── 261119 gps-latency-debug.md
│   │   │   │   │   │   ├── _Output/
│   │   │   │   │   │   │   └── 261112 0930 GPS latency analysis.html
│   │   │   │   │   │   ├── AGENTS.md           # Points to external local repo
│   │   │   │   │   │   ├── JOURNAL.md
│   │   │   │   │   │   └── TODO.md
│   │   │   │   │   ├── 261118 OPS-112 DB Migration/  # Level 3 (temporal task)
│   │   │   │   │   │   ├── _Input/
│   │   │   │   │   │   │   └── prod-schema.sql
│   │   │   │   │   │   ├── _Output/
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
│   │   │       ├── _Input/
│   │   │       │   └── fincore-architecture.pdf
│   │   │       ├── _Output/
│   │   │       │   └── 260922 1140 Vulnerability report.html
│   │   │       ├── AGENTS.md
│   │   │       ├── JOURNAL.md
│   │   │       └── Final executive report.pdf
│   │   ├── AGENTS.md
│   │   └── JOURNAL.md
│   └── 260301 Home Renovation/                 # Level 1 (no subtopics; own subfolders)
│       ├── __Wiki/
│       │   ├── _HOME.md
│       │   ├── AGENTS.md
│       │   └── materials-and-vendors.md
│       ├── _Input/
│       │   └── contractor-A-quote.pdf
│       ├── _Output/
│       │   └── 260318 1920 Quote comparison.html
│       ├── AGENTS.md
│       ├── JOURNAL.md
│       ├── TODO.md
│       ├── Permits/
│       │   └── Approved minor works permit.pdf
│       └── Blueprints/
│           └── Final floorplan.pdf
├── AGENTS.md                                   # Framework rules & global preferences
├── JOURNAL.md                                  # Global ContextTree log
└── TODO.md                                     # Optional root-level pending tasks
```
