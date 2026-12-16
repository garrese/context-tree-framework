# ContextTree Framework

**Version:** `1.3.0`

**ContextTree** is a workspace and context organization framework—built on folder conventions, naming rules, and operational protocols—designed for sustained collaboration with AI agents over a **unified, persistent context**.

---

## Purpose and Principles

### Goals
- **Continuity over ephemeral chats:** replace isolated sessions and scattered folders with persistent knowledge, logs, tasks, memos, and directives stored in plain files.
- **Tool independence (agent-agnostic):** all operational memory and knowledge live in standard files (primarily Markdown), never locked inside a specific AI client (Claude Code, Codex, Antigravity, Cursor, Gemini CLI, etc.).
- **Habit shift:** crystallize conversation outcomes into deliverables (`_Output`), chronological logs (`JOURNAL.md`), active tasks (`TODO.md`), context and directives (`AGENTS.md`), reusable AI spaces (`__AI-Workspace`), and structured knowledge (`__Wiki`).

### Ergonomic Principles
1. **Minimal nesting and lazy creation:** create only the folders and files each node actually needs. Recent or active work stays visible at the first level, while older items move into archive folders solely to keep navigation clean (without becoming obsolete).
2. **Natural alphabetical sorting:** designed to stay ordered cleanly by name (`__` for auxiliary framework folders at the top, `_` for primary workflow folders below, `_` to pin open topics, `YYMMDD` / `YYMMDD hhmm` prefixes for chronological order).
3. **Infrastructure-agnostic:** plain files and Markdown only—sync with Git, cloud storage, or keep it purely local.

---

## Simplified Multi-Level Example

The **root** and every **topic** share the exact same recursive structure. Create only what each node actually needs:

```text
ContextTree/
├── __AI-Workspace/              # Autonomous AI scripts, memos (memos/) & core CLI (ct.py / ct.ps1)
├── __Journal/                   # Rotated JOURNAL.md archives (lazy)
├── __Wiki/                      # Shared human-AI structured knowledge (_HOME.md + pages)
├── _Input/                      # User-provided input material & original external sources (+ _INDEX.md)
├── _Output/                     # Default AI output (YYMMDD hhmm <name>.<ext>)
├── _Topics/
│   ├── _Consulting/             # Level 1 — open/pinned area
│   │   ├── _Topics/
│   │   │   ├── _NordCargo Platform/           # Level 2 — open project
│   │   │   │   ├── __AI-Workspace/
│   │   │   │   │   └── memos/
│   │   │   │   │       └── 261119 gps-latency-debug.md
│   │   │   │   ├── __Wiki/
│   │   │   │   │   └── _HOME.md
│   │   │   │   ├── _Topics/
│   │   │   │   │   └── 261118 OPS-112 DB Migration/   # Level 3 — temporal task
│   │   │   │   │       ├── _Input/
│   │   │   │   │       │   └── _INDEX.md
│   │   │   │   │       ├── _Output/
│   │   │   │   │       │   └── 261119 1605 Rollback plan.md
│   │   │   │   │       ├── AGENTS.md          # Inherits Root → _Consulting → _NordCargo → this task
│   │   │   │   │       ├── JOURNAL.md
│   │   │   │   │       ├── TODO.md
│   │   │   │   │       └── Migration procedure v2.md
│   │   │   │   ├── AGENTS.md
│   │   │   │   └── JOURNAL.md
│   │   │   └── 260915 FinCore Audit/          # Level 2 — temporal project
│   │   │       ├── _Output/
│   │   │       ├── AGENTS.md
│   │   │       └── Final executive report.pdf
│   │   ├── AGENTS.md
│   │   └── JOURNAL.md
│   └── 260301 Home Renovation/  # Level 1 — simple topic with own subfolders
│       ├── _Output/
│       ├── Blueprints/
│       ├── AGENTS.md
│       └── TODO.md
├── AGENTS.md                    # Framework rules & global preferences
└── JOURNAL.md                   # Global log
```

Prefixes (`__` and `_`) are soft; the base folder names are the hard standard.

---

## Quick Start

### Option 1 — Open Your ContextTree Root Directly as a Project / Workspace (Zero Config)

In harnesses that let you open a folder as a project/workspace (Antigravity, Codex, Claude Code, Cursor, etc.), you don't need global config or any skill at all if you work directly inside your ContextTree folder:

1. Create a root folder for your ContextTree (e.g., `~/ContextTree`) and copy the canonical `AGENTS.md` template into it:
   - **English:** [`skills/context-tree/templates/AGENTS.md`](skills/context-tree/templates/AGENTS.md)
   - **Español:** [`skills/context-tree/templates/AGENTS.es.md`](skills/context-tree/templates/AGENTS.es.md)
2. *(Optional)* Copy [`ct.py`](skills/context-tree/scripts/ct.py) and/or [`ct.ps1`](skills/context-tree/scripts/ct.ps1) into `<root>/__AI-Workspace/`.
3. Open that root folder as your workspace in your AI harness. It will automatically load `<root>/AGENTS.md` and operate under ContextTree rules.

### Option 2 — Global Harness Instructions (Recommended When Working Across External Repos)

If you frequently open sessions inside external code repositories outside your ContextTree folder and want every session connected to it automatically, add a 4-line pointer to your harness's global instructions file (`~/.codex/AGENTS.md`, `~/.claude/CLAUDE.md`, `~/.gemini/GEMINI.md`, global Cursor rules, etc.):

1. Initialize your ContextTree folder as in Option 1 (or via `ct.py init <path>`).
2. Paste this snippet into your global instructions file, replacing `<ABSOLUTE_PATH_TO_CONTEXT_TREE>`:

```markdown
## ContextTree
- My ContextTree root is located at `<ABSOLUTE_PATH_TO_CONTEXT_TREE>`.
- At the start of every session, load `<ABSOLUTE_PATH_TO_CONTEXT_TREE>/AGENTS.md` and follow its rules.
- When working on a specific topic (or an external repo referenced by a topic), load the full `AGENTS.md` inheritance chain from `<ABSOLUTE_PATH_TO_CONTEXT_TREE>` down to that topic.
```

All framework rules stay in one place (`<root>/AGENTS.md`); your global harness file only holds this pointer.

### Option 3 — Install as an Agent Skill (Guided Onboarding & Fallback Discovery)

Copy [`skills/context-tree/`](skills/context-tree/) into your harness's skills directory (e.g., `~/.agents/skills/`, `~/.claude/skills/`, `~/.codex/skills/`, or `~/.gemini/antigravity/skills/`).

The skill provides guided first-time initialization (`init`) and automatic root discovery on harnesses without global instructions. Once initialized and pointed via Option 1 or Option 2, you can **uninstall the skill** to keep your skill list clean.

---

## Core Framework CLI (`ct.py` / `ct.ps1`)

ContextTree works 100% with plain files alone, and bundles a zero-dependency core CLI in [`skills/context-tree/scripts/`](skills/context-tree/scripts/) — **`ct.py`** (Python 3, cross-platform) and **`ct.ps1`** (Windows PowerShell 5.1+, no Python required) — installed in `<root>/__AI-Workspace/`:

| Subcommand | Purpose |
| :--- | :--- |
| `context [topic]` | Prints the full `AGENTS.md` inheritance chain (`root → ancestors → topic`), prints the target node's `TODO.md` if present, lists on-demand companion AGENTS and active memos (`__AI-Workspace/memos/`), and flags maintenance warnings. |
| `topics [topic]` | Lists subtopics of the root or a topic with each subtopic's `AGENTS.md` `description` (`--recursive`/`-Recursive`, `--archived`/`-Archived`). |
| `search [query]` | Layered content search (`agents,wiki` by default; `--layers`, `--include`, `--deep`, `--all`) and metadata catalog (`description`, `tags`/`keywords`) across active and archived content (`--not-archived`/`-NotArchived` to exclude), with multi-topic `--scope`, `--tag`, `--meta-only`, `-C`/`--context`, and `--limit`. |
| `journal [filters]` | Builds a unified chronological timeline across all `JOURNAL.md`, `__Journal/`, and `Archived/` logs by default (`--not-archived`/`-NotArchived` to exclude), filterable by date range, multi-topic `--scope`, `#tag`, or text query. |
| `check` | Scans the entire ContextTree for maintenance thresholds (`JOURNAL.md` > 50 KB, `_Output/` and `memos/` > 25 files, `Archived/` > 300 flat items) and CLI-vs-`AGENTS.md` version mismatches. |
| `maintain [options]` | Automatically rotates oversized `JOURNAL.md` files into `__Journal/YYMMDD-YYMMDD journal.md` and archives oldest `_Output/` and `__AI-Workspace/memos/` files keeping the 15 most recent (`--dry-run` / `-DryRun` and multi-topic `--scope` supported). |
| `init <path>` | Initializes a new ContextTree root from the canonical template, installs `ct.py` / `ct.ps1` into `__AI-Workspace/`, and saves `~/.context-tree.json`. |

---

## Documentation

- **Full Specification (English):** [`skills/context-tree/references/specification.md`](skills/context-tree/references/specification.md)
- **Especificación completa (Español):** [`skills/context-tree/references/specification.es.md`](skills/context-tree/references/specification.es.md)
- **Release Notes & Migration Guides:** [`releases/`](releases/) (latest: [`releases/v1.3.0.md`](releases/v1.3.0.md))
- **Changelog:** [`CHANGELOG.md`](CHANGELOG.md)

---

## Repository Layout

```text
context-tree-framework/
├── README.md
├── CHANGELOG.md
├── releases/
│   ├── v1.1.0.md                          # Per-version release notes & migration guide
│   ├── v1.2.0.md
│   ├── v1.2.1.md
│   ├── v1.2.2.md
│   └── v1.3.0.md
└── skills/
    └── context-tree/                      # Self-contained installable Agent Skill
        ├── SKILL.md
        ├── templates/
        │   ├── AGENTS.md                  # Canonical root AGENTS.md template (EN)
        │   └── AGENTS.es.md               # Canonical root AGENTS.md template (ES)
        ├── scripts/
        │   ├── ct.py                      # Optional zero-dependency CLI (Python 3)
        │   └── ct.ps1                     # Optional zero-dependency CLI (Windows PowerShell)
        └── references/
            ├── specification.md           # Full specification & working tree example (EN)
            └── specification.es.md        # Full specification & working tree example (ES)
```
