#!/usr/bin/env python3
"""
ct.py — Optional zero-dependency CLI helper for ContextTree.

Subcommands:
  context [target]   Load the full AGENTS.md inheritance chain for a topic + list companions + check thresholds.
  journal [options]  Build a unified, chronological timeline across all JOURNAL.md (and optional rotated archives).
  check              Scan the whole ContextTree for files/folders exceeding maintenance thresholds.
  init <path>        Initialize a new ContextTree root and save ~/.context-tree.json.
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import re
import shutil
import sys
from pathlib import Path
from typing import Iterable, List, Optional, Tuple

JOURNAL_MAX_BYTES = 50 * 1024  # ~50 KB
JOURNAL_MAX_LINES = 900
OUTPUT_MAX_FILES = 50
ARCHIVED_MAX_ITEMS = 300

FRAMEWORK_DIR_RE = re.compile(r"^(?:_\d+\s+)?(AI-Workspace|Apps|Wiki|Journal|Raw|Input|Output|Topics)$", re.IGNORECASE)
DATE_HEADING_RE = re.compile(r"^#\s*(\d{4}-\d{2}-\d{2})\s*$")
ENTRY_RE = re.compile(r"^(\d{4})\s*-\s*(.*)$")
TAGS_PREFIX_RE = re.compile(r"^((?:#[^\s#]+\s*)+)-\s*(.*)$")


def config_file() -> Path:
    return Path.home() / ".context-tree.json"


ROOT_HEADING_RE = re.compile(r"^#{1,3}\s+(?:ContextTree Framework|Framework ContextTree)\b", re.IGNORECASE | re.MULTILINE)


def has_framework_marker(agents_path: Path) -> bool:
    if not agents_path.is_file():
        return False
    try:
        text = agents_path.read_text(encoding="utf-8", errors="ignore")
    except OSError:
        return False
    return bool(ROOT_HEADING_RE.search(text))


def detect_root_upwards(start: Path) -> Optional[Path]:
    cur = start.resolve()
    if cur.is_file():
        cur = cur.parent
    highest: Optional[Path] = None
    for candidate in [cur, *cur.parents]:
        if dir_base_name(candidate) is not None:
            continue
        if has_framework_marker(candidate / "AGENTS.md"):
            highest = candidate
    return highest


def resolve_root(explicit_root: Optional[str]) -> Path:
    if explicit_root:
        p = Path(explicit_root).expanduser().resolve()
        if p.is_dir():
            return p
        sys.exit(f"Error: specified root directory does not exist: {p}")

    # 1. User config pointer (~/.context-tree.json)
    cfg = config_file()
    if cfg.is_file():
        try:
            data = json.loads(cfg.read_text(encoding="utf-8"))
            root_str = data.get("root")
            if root_str:
                p = Path(root_str).expanduser().resolve()
                if p.is_dir():
                    return p
        except (OSError, json.JSONDecodeError):
            pass

    # 2. Upwards from cwd or script location
    for probe in (Path.cwd(), Path(__file__).resolve().parent):
        found = detect_root_upwards(probe)
        if found:
            return found

    # 3. Environment variable
    env_root = os.environ.get("CONTEXT_TREE_ROOT")
    if env_root:
        p = Path(env_root).expanduser().resolve()
        if p.is_dir():
            return p

    sys.exit(
        "Error: could not locate ContextTree root. "
        "Pass --root <path>, create ~/.context-tree.json, or run 'ct.py init <path>'."
    )


def dir_base_name(path: Path) -> Optional[str]:
    m = FRAMEWORK_DIR_RE.match(path.name)
    return m.group(1).lower() if m else None


def is_in_archived(path: Path, root: Path) -> bool:
    try:
        rel_parts = path.relative_to(root).parts
    except ValueError:
        return False
    return any(part.lower() == "archived" for part in rel_parts)


def resolve_target_dir(root: Path, target: Optional[str]) -> Path:
    if not target:
        cwd = Path.cwd().resolve()
        try:
            cwd.relative_to(root)
            return cwd
        except ValueError:
            return root

    cand = Path(target).expanduser()
    if cand.is_absolute() and cand.is_dir():
        resolved = cand.resolve()
        try:
            resolved.relative_to(root)
            return resolved
        except ValueError:
            sys.exit(f"Error: target path is outside ContextTree root ({root}): {resolved}")

    rel_cand = (root / target).resolve()
    if rel_cand.is_dir():
        return rel_cand

    # Fuzzy match topic/folder name under root (excluding Archived)
    needle = target.lower()
    matches: List[Path] = []
    for dirpath, dirnames, _ in os.walk(root):
        dirnames[:] = [d for d in dirnames if d.lower() != "archived" and not d.startswith(".")]
        p = Path(dirpath)
        if p == root:
            continue
        if dir_base_name(p) is not None:
            continue
        if needle in p.name.lower():
            matches.append(p)

    if len(matches) == 1:
        return matches[0]
    if len(matches) > 1:
        rel_list = "\n  - ".join(str(m.relative_to(root)) for m in sorted(matches))
        sys.exit(f"Error: ambiguous topic match for '{target}'. Matches:\n  - {rel_list}")
    sys.exit(f"Error: target path or topic not found under {root}: {target}")


def node_maintenance_warnings(node_dir: Path, root: Path) -> List[str]:
    warnings: List[str] = []
    rel_node = "[ROOT]" if node_dir == root else str(node_dir.relative_to(root))

    jfile = node_dir / "JOURNAL.md"
    if jfile.is_file():
        size = jfile.stat().st_size
        lines = len(jfile.read_text(encoding="utf-8", errors="ignore").splitlines())
        if size > JOURNAL_MAX_BYTES or lines > JOURNAL_MAX_LINES:
            warnings.append(
                f"{rel_node}/JOURNAL.md exceeds rotation threshold ({size / 1024:.1f} KB, {lines} lines; limit ~50 KB / 900 lines)."
            )

    try:
        children = list(node_dir.iterdir())
    except OSError:
        children = []

    for child in children:
        if not child.is_dir():
            continue
        base = dir_base_name(child)
        if base == "output":
            active_files = [f for f in child.iterdir() if f.is_file()]
            if len(active_files) > OUTPUT_MAX_FILES:
                warnings.append(
                    f"{child.relative_to(root)} has {len(active_files)} active files (limit {OUTPUT_MAX_FILES})."
                )
        if base in ("raw", "output", "topics"):
            arch = child / "Archived"
            if arch.is_dir():
                direct_items = [x for x in arch.iterdir() if not (x.is_dir() and re.fullmatch(r"\d{4}", x.name))]
                if len(direct_items) > ARCHIVED_MAX_ITEMS:
                    warnings.append(
                        f"{arch.relative_to(root)} has {len(direct_items)} flat items (limit {ARCHIVED_MAX_ITEMS}; organize into Archived/YYYY/)."
                    )
    return warnings


def cmd_context(args: argparse.Namespace) -> None:
    root = resolve_root(args.root)
    target = resolve_target_dir(root, args.target)

    chain: List[Path] = []
    rel_parts = target.relative_to(root).parts
    cur = root
    chain.append(cur)
    for part in rel_parts:
        cur = cur / part
        chain.append(cur)

    level = 0
    companions: List[Path] = []
    for node in chain:
        agents = node / "AGENTS.md"
        if agents.is_file():
            label = "AGENTS.md" if node == root else str(agents.relative_to(root))
            print(f"=== [Level {level}] {label} ===")
            print(agents.read_text(encoding="utf-8", errors="ignore").rstrip())
            print()
            level += 1

        try:
            for item in sorted(node.iterdir()):
                if item.is_file() and re.fullmatch(r"AGENTS_.+\.md", item.name):
                    companions.append(item)
        except OSError:
            pass

    if level == 0:
        print(f"(No AGENTS.md files found along path from {root} to {target})")

    if companions:
        print("=== Companion AGENTS_<slug>.md available (on demand) ===")
        for c in companions:
            print(f"- {c.relative_to(root)}")
        print()

    warnings = node_maintenance_warnings(target, root)
    if warnings:
        print("=== Maintenance Warnings ===")
        for w in warnings:
            print(f"- {w}")


def logical_topic_label(journal_file: Path, root: Path) -> str:
    parent = journal_file.parent
    if dir_base_name(parent) == "journal":
        parent = parent.parent
    if parent == root:
        return "[ROOT]"
    parts = [p for p in parent.relative_to(root).parts if not FRAMEWORK_DIR_RE.match(p)]
    return " / ".join(parts) if parts else "[ROOT]"


def parse_journal_file(path: Path, root: Path) -> List[Tuple[str, str, str, List[str], str]]:
    """Returns list of (date, hhmm, topic_label, tags, text)."""
    entries: List[Tuple[str, str, str, List[str], str]] = []
    label = logical_topic_label(path, root)
    current_date: Optional[str] = None

    try:
        lines = path.read_text(encoding="utf-8", errors="ignore").splitlines()
    except OSError:
        return entries

    for raw in lines:
        line = raw.strip()
        if not line:
            continue
        dm = DATE_HEADING_RE.match(line)
        if dm:
            current_date = dm.group(1)
            continue
        em = ENTRY_RE.match(line)
        if em and current_date:
            hhmm = em.group(1)
            rest = em.group(2).strip()
            tags: List[str] = []
            tm = TAGS_PREFIX_RE.match(rest)
            if tm:
                tags = [t.strip() for t in tm.group(1).split() if t.startswith("#")]
                text = tm.group(2).strip()
            else:
                text = rest
            entries.append((current_date, hhmm, label, tags, text))
        elif entries and current_date:
            # Continuation line for previous entry
            d, t, lbl, tgs, txt = entries[-1]
            entries[-1] = (d, t, lbl, tgs, f"{txt} {line}")

    return entries


def iter_journal_files(scope_dir: Path, include_archived: bool) -> Iterable[Path]:
    for dirpath, dirnames, filenames in os.walk(scope_dir):
        p = Path(dirpath)
        dirnames[:] = [
            d for d in dirnames
            if not d.startswith(".") and (include_archived or d.lower() != "archived")
        ]
        if "JOURNAL.md" in filenames:
            yield p / "JOURNAL.md"
        if include_archived and dir_base_name(p) == "journal":
            for fname in sorted(filenames):
                if fname.lower().endswith(".md"):
                    yield p / fname


def cmd_journal(args: argparse.Namespace) -> None:
    root = resolve_root(args.root)
    scope_dir = resolve_target_dir(root, args.scope) if args.scope else root

    since_date: Optional[str] = args.since
    until_date: Optional[str] = args.until
    if args.days is not None:
        cutoff = dt.date.today() - dt.timedelta(days=args.days)
        since_date = cutoff.isoformat()

    tag_filter: Optional[str] = None
    if args.tag:
        tag_filter = args.tag if args.tag.startswith("#") else f"#{args.tag}"
        tag_filter = tag_filter.lower()

    query_filter = args.query.lower() if args.query else None

    all_entries: List[Tuple[str, str, str, List[str], str]] = []
    for jf in iter_journal_files(scope_dir, args.archived):
        all_entries.extend(parse_journal_file(jf, root))

    filtered = []
    for d, hhmm, label, tags, text in all_entries:
        if since_date and d < since_date:
            continue
        if until_date and d > until_date:
            continue
        if tag_filter and tag_filter not in [t.lower() for t in tags]:
            continue
        if query_filter and query_filter not in text.lower() and query_filter not in " ".join(tags).lower() and query_filter not in label.lower():
            continue
        filtered.append((d, hhmm, label, tags, text))

    filtered.sort(key=lambda e: (e[0], e[1], e[2]))
    if args.limit and args.limit > 0:
        filtered = filtered[-args.limit:]

    if not filtered:
        print("No matching journal entries found.")
        return

    for d, hhmm, label, tags, text in filtered:
        tag_col = " ".join(tags) if tags else "-"
        print(f"{d} {hhmm} | {label} | {tag_col} | {text}")


def cmd_check(args: argparse.Namespace) -> None:
    root = resolve_root(args.root)
    warnings: List[str] = []
    journals_checked = 0
    outputs_checked = 0
    archives_checked = 0

    for dirpath, dirnames, filenames in os.walk(root):
        p = Path(dirpath)
        dirnames[:] = [d for d in dirnames if not d.startswith(".")]

        if "JOURNAL.md" in filenames and not is_in_archived(p, root):
            journals_checked += 1
            jfile = p / "JOURNAL.md"
            size = jfile.stat().st_size
            lines = len(jfile.read_text(encoding="utf-8", errors="ignore").splitlines())
            if size > JOURNAL_MAX_BYTES or lines > JOURNAL_MAX_LINES:
                warnings.append(
                    f"[JOURNAL] {jfile.relative_to(root)}: {size / 1024:.1f} KB, {lines} lines (rotate > ~50 KB / 900 lines)."
                )

        base = dir_base_name(p)
        if base == "output" and not is_in_archived(p, root):
            outputs_checked += 1
            active_files = [f for f in p.iterdir() if f.is_file()]
            if len(active_files) > OUTPUT_MAX_FILES:
                warnings.append(
                    f"[OUTPUT]  {p.relative_to(root)}: {len(active_files)} active files (archive oldest > {OUTPUT_MAX_FILES})."
                )

        if p.name.lower() == "archived":
            archives_checked += 1
            direct_items = [x for x in p.iterdir() if not (x.is_dir() and re.fullmatch(r"\d{4}", x.name))]
            if len(direct_items) > ARCHIVED_MAX_ITEMS:
                warnings.append(
                    f"[ARCHIVE] {p.relative_to(root)}: {len(direct_items)} flat items (subdivide into Archived/YYYY/ > {ARCHIVED_MAX_ITEMS})."
                )

    if not warnings:
        print(
            f"OK: checked {journals_checked} journal(s), {outputs_checked} output folder(s), "
            f"{archives_checked} archive folder(s). No maintenance needed."
        )
    else:
        print(f"Found {len(warnings)} maintenance item(s):")
        for w in warnings:
            print(f"- {w}")


def cmd_init(args: argparse.Namespace) -> None:
    target = Path(args.path).expanduser().resolve()
    target.mkdir(parents=True, exist_ok=True)

    script_dir = Path(__file__).resolve().parent
    tpl_name = "AGENTS.es.md" if args.lang.lower() == "es" else "AGENTS.md"
    tpl_path = script_dir.parent / "templates" / tpl_name

    dest_agents = target / "AGENTS.md"
    if not dest_agents.exists() or args.force:
        if tpl_path.is_file():
            shutil.copyfile(tpl_path, dest_agents)
            print(f"Created {dest_agents} from {tpl_name}")
        else:
            sys.exit(f"Error: template not found at {tpl_path}")
    else:
        print(f"Kept existing {dest_agents} (use --force to overwrite)")

    dest_journal = target / "JOURNAL.md"
    if not dest_journal.exists():
        now = dt.datetime.now()
        msg = (
            f"# {now:%Y-%m-%d}\n{now:%H%M} - #milestone - Initialized ContextTree root.\n"
            if args.lang.lower() != "es"
            else f"# {now:%Y-%m-%d}\n{now:%H%M} - #hito - Inicializada la raíz de ContextTree.\n"
        )
        dest_journal.write_text(msg, encoding="utf-8")
        print(f"Created {dest_journal}")

    ai_ws = target / "_00 AI-Workspace"
    ai_ws.mkdir(parents=True, exist_ok=True)
    for script_name in ("ct.py", "ct.ps1"):
        src_script = script_dir / script_name
        if src_script.is_file():
            dst_script = ai_ws / script_name
            if not dst_script.exists() or args.force:
                shutil.copyfile(src_script, dst_script)
                print(f"Installed {dst_script}")

    cfg = config_file()
    cfg.write_text(json.dumps({"root": str(target)}, indent=2) + "\n", encoding="utf-8")
    print(f"Saved pointer in {cfg}")
    print("\nOptional snippet for your global harness instructions (AGENTS.md / CLAUDE.md / GEMINI.md):")
    print(
        f"\n## ContextTree\n"
        f"- My ContextTree root is located at `{target}`.\n"
        f"- At the start of every session, load `{target}/AGENTS.md` and follow its rules.\n"
        f"- When working on a specific topic (or an external repo referenced by a topic), load the full `AGENTS.md` inheritance chain from `{target}` down to that topic.\n"
    )


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(prog="ct.py", description="ContextTree CLI helper (zero dependencies).")
    parser.add_argument("--root", help="Explicit ContextTree root directory (overrides auto-detection).")
    sub = parser.add_subparsers(dest="command", required=True)

    p_ctx = sub.add_parser("context", help="Load full AGENTS.md inheritance chain for a topic.")
    p_ctx.add_argument("target", nargs="?", help="Topic path (relative/absolute) or partial folder name.")
    p_ctx.set_defaults(func=cmd_context)

    p_jrn = sub.add_parser("journal", help="Unified chronological timeline across journals.")
    p_jrn.add_argument("--days", type=int, help="Include entries from the last N days.")
    p_jrn.add_argument("--since", help="Start date (YYYY-MM-DD, inclusive).")
    p_jrn.add_argument("--until", help="End date (YYYY-MM-DD, inclusive).")
    p_jrn.add_argument("--scope", help="Limit to a topic path or partial topic name.")
    p_jrn.add_argument("--tag", help="Filter by tag (with or without #).")
    p_jrn.add_argument("--query", help="Case-insensitive text search across entry text, tags, and topic.")
    p_jrn.add_argument("--archived", action="store_true", help="Also include rotated journals in _03 Journal/ and Archived/.")
    p_jrn.add_argument("--limit", type=int, help="Show only the last N matching entries.")
    p_jrn.set_defaults(func=cmd_journal)

    p_chk = sub.add_parser("check", help="Check maintenance thresholds across the whole ContextTree.")
    p_chk.set_defaults(func=cmd_check)

    p_ini = sub.add_parser("init", help="Initialize a new ContextTree root and save ~/.context-tree.json.")
    p_ini.add_argument("path", help="Target directory for the new ContextTree root.")
    p_ini.add_argument("--lang", choices=["en", "es"], default="en", help="Template language (default: en).")
    p_ini.add_argument("--force", action="store_true", help="Overwrite existing AGENTS.md if present.")
    p_ini.set_defaults(func=cmd_init)

    return parser


def main() -> None:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    parser = build_parser()
    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()
