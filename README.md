# ContextTree

**A fractal, plain-file context framework for working with AI agents.**

ContextTree is a lightweight folder structure, naming convention, and operational protocol that gives AI agents—and humans—a **unified, persistent, tool-agnostic workspace** built entirely on plain files and Markdown.

---

## Why ContextTree?

- **Persistent across sessions and tools:** stop losing context in ephemeral chats or locking your memory inside a single AI client (Claude Code, Codex, Antigravity, Cursor, Gemini CLI, etc.).
- **Fractal node design:** the root folder and every sub-project (`Topic`) share the exact same recursive structure, so one small set of rules works at every scale.
- **Lazy creation & clean ergonomics:** create only the folders you actually need; active workflow folders sit at the bottom right next to your deliverables, while historical files rotate automatically into `Archived/`.
- **Zero lock-in, infrastructure-agnostic:** plain files and Markdown—sync it with Git, cloud storage, or keep it purely local.

---

## Node Structure at a Glance

```text
<Node>/
├── _00 AI-Workspace/    # Autonomous internal space for AI scripts & scratch files
├── _01 Apps/            # Finished apps/utilities built for the user
├── _02 Wiki/            # Shared human-AI structured knowledge (on request)
├── _03 Journal/         # Rotated JOURNAL.md archives (lazy, no Archived/)
├── _04 Raw/             # Original external sources (strictly read-only for agents)
├── _05 Input/           # User-to-AI inbox
├── _06 Output/          # Default AI deliverables (YYYYMMDD hhmm <name>.<ext>)
├── _07 Topics/          # Recursive subtopics (_Open or YYYYMMDD Temporal)
├── AGENTS.md            # Inherited directives & context (root → ancestors → topic)
├── AGENTS_<slug>.md     # Optional task-specific companion directives
├── JOURNAL.md           # Active compact chronological log
└── <your structured topic documents and subfolders>
```

Numeric prefixes (`_00`..`_07`) are soft; the English base folder names are the hard standard.

---

## Quick Start

### Option 1 — Open Your ContextTree Root Directly as a Project / Workspace (Zero Config)

In harnesses that let you open a folder as a project/workspace (Antigravity, Codex, Claude Code, Cursor, etc.), you don't need global config or any skill at all if you work directly inside your ContextTree folder:

1. Create a root folder for your ContextTree (e.g., `~/ContextTree`) and copy the canonical `AGENTS.md` template into it:
   - **English:** [`skills/context-tree/templates/AGENTS.md`](skills/context-tree/templates/AGENTS.md)
   - **Español:** [`skills/context-tree/templates/AGENTS.es.md`](skills/context-tree/templates/AGENTS.es.md)
2. *(Optional)* Copy [`ct.py`](skills/context-tree/scripts/ct.py) and/or [`ct.ps1`](skills/context-tree/scripts/ct.ps1) into `<root>/_00 AI-Workspace/`.
3. Open that root folder as your project/workspace in your AI harness. It will automatically load `<root>/AGENTS.md` and operate under ContextTree rules.

### Option 2 — Global Harness Instructions (Recommended When Working Across External Repos)

If you often open sessions inside external code repositories outside your ContextTree folder and want every session connected to it automatically, configure your harness's global instructions file (`~/.codex/AGENTS.md`, `~/.claude/CLAUDE.md`, `~/.gemini/GEMINI.md`, global Cursor rules, etc.):

1. Initialize your ContextTree folder as in Option 1.
2. Paste this snippet into your harness's global instructions file, replacing `<ABSOLUTE_PATH_TO_CONTEXT_TREE>`:

```markdown
## ContextTree
- My ContextTree root is located at `<ABSOLUTE_PATH_TO_CONTEXT_TREE>`.
- At the start of every session, load `<ABSOLUTE_PATH_TO_CONTEXT_TREE>/AGENTS.md` and follow its rules.
- When working on a specific topic (or an external repo referenced by a topic), load the full `AGENTS.md` inheritance chain from `<ABSOLUTE_PATH_TO_CONTEXT_TREE>` down to that topic.
```

All framework rules stay in one place (`<root>/AGENTS.md`); your global harness file only holds this 4-line pointer.

### Option 3 — Install as an Agent Skill (Guided Onboarding & Fallback Discovery)

Copy [`skills/context-tree/`](skills/context-tree/) into your harness's skills directory (e.g., `~/.agents/skills/`, `~/.claude/skills/`, `~/.codex/skills/`, or `~/.gemini/antigravity/skills/`).

The skill serves two purposes:
- **Guided first-time setup:** initializes your ContextTree root, copies the `AGENTS.md` template, installs `ct.py`/`ct.ps1` into `_00 AI-Workspace/`, creates your first `JOURNAL.md`, and saves the path in `~/.context-tree.json`.
- **Automatic discovery fallback:** for harnesses without a global instructions file, it locates your ContextTree root at the start of every session.

> **Tip:** once your ContextTree is initialized and you switch to Option 1 or Option 2, you can **uninstall the skill** to keep your agent's skill list clean and noise-free.

---

## Core Framework CLI (`ct.py` / `ct.ps1`)

ContextTree remains 100% usable with plain files alone, and bundles a zero-dependency core CLI in [`skills/context-tree/scripts/`](skills/context-tree/scripts/) — **`ct.py`** (Python 3, cross-platform) and **`ct.ps1`** (Windows PowerShell 5.1+, no Python required) — installed into `<root>/_00 AI-Workspace/` and documented directly in the root `AGENTS.md`:

| Subcommand | Purpose |
| :--- | :--- |
| `context [topic]` | Prints the full `AGENTS.md` inheritance chain (`root → ancestors → topic`), lists on-demand `AGENTS_<slug>.md` companions, and flags maintenance warnings. |
| `journal [filters]` | Builds a unified chronological timeline across all `JOURNAL.md` files (and optional rotated `_03 Journal/` archives), filterable by date range, topic scope, `#tag`, or text query. |
| `check` | Scans the entire ContextTree for maintenance thresholds (`JOURNAL.md` > 50 KB, `_06 Output/` > 50 files, `Archived/` > 300 flat items). |
| `init <path>` | Initializes a new ContextTree root from the canonical template, installs `ct.py` / `ct.ps1` into `_00 AI-Workspace/`, and saves `~/.context-tree.json`. |

---

## Documentation (v1)

- **Full Specification & Getting Started (English):** [`skills/context-tree/references/specification-v1.md`](skills/context-tree/references/specification-v1.md)
- **Especificación completa y guía inicial (Español):** [`skills/context-tree/references/specification-v1.es.md`](skills/context-tree/references/specification-v1.es.md)

---

## Repository Layout

```text
context-tree-skill/
├── README.md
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
            ├── specification-v1.md        # Full specification & working tree example (EN)
            └── specification-v1.es.md     # Full specification & working tree example (ES)
```
