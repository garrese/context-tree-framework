---
name: context-tree
description: MANDATORY skill to initialize or locate the user's ContextTree root. Load at the start of every session unless the ContextTree root path is already defined in the harness's global instructions (e.g., global AGENTS.md, CLAUDE.md, or GEMINI.md).
---

# ContextTree Skill (v1.2.0)

Use this skill to initialize a **ContextTree** workspace on first use, or to locate it automatically on harnesses without global instructions.

> **Path note:** all `templates/...`, `references/...`, and `scripts/...` paths below are **relative to this skill's directory** (the folder containing this `SKILL.md`), not the user's workspace.

## 1. Locate the ContextTree Root

If the user's global harness instructions already specify the ContextTree root path, stop using this skill for discovery and go straight to Step 2. Otherwise, resolve it in this order:

1. **Current workspace detection:** inspect the current working directory and its parent directories for an `AGENTS.md` declaring `ContextTree Framework` or `Framework ContextTree`. If found, use that folder (and optionally offer to save it in `~/.context-tree.json` if none is configured).
2. **User config pointer:** check `~/.context-tree.json` (`{"root": "<absolute path>"}`). If present and the directory exists, use it.
3. **Environment variable:** check `CONTEXT_TREE_ROOT`. If set and the directory exists, use it.
4. **First-time onboarding (if none found):** ask the user two concise questions:
   - Do you already have a ContextTree folder on this machine (provide the path), or would you like to initialize a new one (where should it be created)?
   - Preferred language for the root `AGENTS.md` (`EN` default, or `ES`)?

   Then complete setup:
   - **Existing folder:** verify it exists and write `{"root": "<absolute path>"}` to `~/.context-tree.json`.
   - **New folder:** run `scripts/ct.py init <root> --lang <en|es>` (or `scripts/ct.ps1 init <root> -Lang <en|es>` on Windows without Python) — or manually create `<root>`, copy `templates/AGENTS.md` (or `templates/AGENTS.es.md`) to `<root>/AGENTS.md`, copy `scripts/ct.py` and `scripts/ct.ps1` to `<root>/__AI-Workspace/`, create an initial `<root>/JOURNAL.md`, and write `{"root": "<absolute path>"}` to `~/.context-tree.json`.
   - **Recommended next step for harnesses with global instructions:** offer to add (or give the user to paste) this snippet in their global harness instructions (`AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, etc.) with `<root>` filled in:
     ```markdown
     ## ContextTree
     - My ContextTree root is located at `<root>`.
     - At the start of every session, load `<root>/AGENTS.md` and follow its rules.
     - When working on a specific topic (or an external repo referenced by a topic), load the full `AGENTS.md` inheritance chain from `<root>` down to that topic.
     ```
     Inform the user that once this pointer is set in their global harness instructions, this skill is no longer required and can be uninstalled to keep the skill list clean.

## 2. Load the Full `AGENTS.md` Inheritance Chain

- Always read `<root>/AGENTS.md` first (it contains the canonical ContextTree operational rules, core CLI usage, and the user's global preferences).
- When working inside a specific topic—or on an external repository linked from a topic—read every `AGENTS.md` along the path from `<root>` down to the active topic (order: root → ancestors → active topic), or run `__AI-Workspace/ct.py context <topic>` / `ct.ps1 context <topic>`. More specific levels prevail on conflict.
- Check the active node's `TODO.md` if present.
- Only read companion AGENTS (`AGENTS_<slug>.md`) or active scratchpads (`__AI-Workspace/scratch/`) when the current task specifically requires them.
- Follow all rules defined in the loaded `AGENTS.md` chain.

## 3. Reference Specification & Upgrades (On Demand Only)

For daily agent operation, `<root>/AGENTS.md` (including the core CLI commands in `__AI-Workspace/`) is sufficient—do **not** load the full specification by default.

Read the full reference only when the user asks for detailed explanations, the complete working-tree example, or the full specification:
- English: `references/specification.md`
- Spanish: `references/specification.es.md`

For version-to-version changes and migration guides (e.g., when `ct check` reports a version mismatch), see the repository release notes:
- https://github.com/garrese/context-tree-framework/tree/main/releases
