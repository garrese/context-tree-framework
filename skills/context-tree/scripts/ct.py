#!/usr/bin/env python3
"""
ct.py — Optional zero-dependency CLI helper for ContextTree Framework.

Subcommands:
  context [target]    Load full AGENTS.md inheritance chain + target TODO.md + companions + warnings.
  topics [target]     List subtopics with their AGENTS.md description (--recursive, --archived).
  journal [options]   Build a unified chronological timeline across JOURNAL.md (and optional rotated archives).
  check               Scan the whole ContextTree for maintenance thresholds and version mismatches.
  maintain [options]  Rotate oversized JOURNAL.md files and archive oldest *_Output files (keep 15).
  init <path>         Initialize a new ContextTree root and save ~/.context-tree.json.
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

VERSION = "1.2.0"
RELEASES_URL = "https://github.com/garrese/context-tree-framework/tree/main/releases"

JOURNAL_MAX_BYTES = 50 * 1024  # ~50 KB
JOURNAL_MAX_LINES = 900
JOURNAL_KEEP_ENTRIES = 20
OUTPUT_MAX_FILES = 25
OUTPUT_KEEP_FILES = 15
SCRATCH_MAX_FILES = 25
SCRATCH_KEEP_FILES = 15
ARCHIVED_MAX_ITEMS = 300

FRAMEWORK_DIR_RE = re.compile(r"^(?:_\d+\s+|_+)?(AI-Workspace|Wiki|Journal|Raw|Input|Output|Topics)$", re.IGNORECASE)
DATE_HEADING_RE = re.compile(r"^#\s*(\d{4}-\d{2}-\d{2})\s*$")
ENTRY_RE = re.compile(r"^(\d{4})\s*-\s*(.*)$")
TAGS_PREFIX_RE = re.compile(r"^((?:#[^\s#]+\s*)+)-\s*(.*)$")
ROOT_HEADING_RE = re.compile(r"^#{1,3}\s+(?:ContextTree Framework|Framework ContextTree)\b", re.IGNORECASE | re.MULTILINE)
AGENTS_VERSION_RE = re.compile(r"^>\s*v?(\d+\.\d+\.\d+)\b", re.IGNORECASE | re.MULTILINE)
FILE_DATE_PREFIX_RE = re.compile(r"^(\d{6}|\d{8})(?:\s+(\d{4}))?\b")


def config_file() -> Path:
    return Path.home() / ".context-tree.json"


def dir_base_name(path: Path) -> Optional[str]:
    m = FRAMEWORK_DIR_RE.match(path.name)
    return m.group(1).lower() if m else None


def has_framework_marker(agents_path: Path) -> bool:
    if not agents_path.is_file():
        return False
    try:
        text = agents_path.read_text(encoding="utf-8-sig", errors="ignore")
    except OSError:
        return False
    return bool(ROOT_HEADING_RE.search(text))


def get_agents_version(agents_path: Path) -> Optional[str]:
    if not agents_path.is_file():
        return None
    try:
        text = agents_path.read_text(encoding="utf-8-sig", errors="ignore")
    except OSError:
        return None
    m = AGENTS_VERSION_RE.search(text)
    return m.group(1) if m else None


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

    # 1. Upwards from script location (if bundled inside a tree) or cwd (safe for multi-instance setups)
    for probe in (Path(__file__).resolve().parent, Path.cwd()):
        found = detect_root_upwards(probe)
        if found:
            return found

    # 2. User config pointer (~/.context-tree.json)
    cfg = config_file()
    if cfg.is_file():
        try:
            data = json.loads(cfg.read_text(encoding="utf-8-sig"))
            root_str = data.get("root")
            if root_str:
                p = Path(root_str).expanduser().resolve()
                if p.is_dir():
                    return p
        except (OSError, json.JSONDecodeError):
            pass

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
        lines = len(jfile.read_text(encoding="utf-8-sig", errors="ignore").splitlines())
        if size > JOURNAL_MAX_BYTES or lines > JOURNAL_MAX_LINES:
            warnings.append(
                f"{rel_node}/JOURNAL.md exceeds rotation threshold ({size / 1024:.1f} KB, {lines} lines; limit ~50 KB / {JOURNAL_MAX_LINES} lines)."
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
                    f"{child.relative_to(root)} has {len(active_files)} active files (limit {OUTPUT_MAX_FILES}; archive oldest keeping {OUTPUT_KEEP_FILES})."
                )
        if base == "ai-workspace":
            scratch = find_scratch_dir(node_dir)
            if scratch is not None:
                s_files = [f for f in scratch.iterdir() if f.is_file()]
                if len(s_files) > SCRATCH_MAX_FILES:
                    warnings.append(
                        f"{scratch.relative_to(root)} has {len(s_files)} active scratchpads (limit {SCRATCH_MAX_FILES}; archive oldest keeping {SCRATCH_KEEP_FILES})."
                    )
                s_arch = scratch / "Archived"
                if s_arch.is_dir():
                    direct_items = [x for x in s_arch.iterdir() if not (x.is_dir() and re.fullmatch(r"\d{4}", x.name))]
                    if len(direct_items) > ARCHIVED_MAX_ITEMS:
                        warnings.append(
                            f"{s_arch.relative_to(root)} has {len(direct_items)} flat items (limit {ARCHIVED_MAX_ITEMS}; organize into Archived/YYYY/)."
                        )
        if base in ("input", "raw", "output", "topics"):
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
            print(agents.read_text(encoding="utf-8-sig", errors="ignore").rstrip())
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

    todo_file = target / "TODO.md"
    if todo_file.is_file():
        todo_text = todo_file.read_text(encoding="utf-8-sig", errors="ignore").strip()
        if todo_text:
            todo_label = "TODO.md" if target == root else str(todo_file.relative_to(root))
            print(f"=== Active TODO ({todo_label}) ===")
            print(todo_text)
            print()

    if companions:
        print("=== Companion AGENTS_<slug>.md available (on demand) ===")
        for c in companions:
            print(f"- {c.relative_to(root)}")
        print()

    scratch_dir = find_scratch_dir(target)
    if scratch_dir is not None:
        s_files = [f for f in scratch_dir.iterdir() if f.is_file() and not f.name.startswith(".")]
        if s_files:
            s_files.sort(key=output_sort_key, reverse=True)
            print(f"=== Scratchpads ({scratch_dir.relative_to(root)}) ===")
            for sf in s_files:
                desc = extract_md_description(sf)
                print(f"- {sf.name} — {desc}")
            print()

    warnings = node_maintenance_warnings(target, root)
    if warnings:
        print("=== Maintenance Warnings ===")
        for w in warnings:
            print(f"- {w}")


def find_scratch_dir(node_dir: Path) -> Optional[Path]:
    try:
        children = sorted(node_dir.iterdir(), key=lambda p: p.name.lower())
    except OSError:
        return None
    for child in children:
        if child.is_dir() and dir_base_name(child) == "ai-workspace":
            try:
                for sub in child.iterdir():
                    if sub.is_dir() and sub.name.lower() == "scratch":
                        return sub
            except OSError:
                pass
    return None


def extract_md_description(md_file: Path) -> str:
    text = md_file.read_text(encoding="utf-8-sig", errors="ignore")
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        return "(no description)"
    end_idx = None
    for i in range(1, min(len(lines), 40)):
        if lines[i].strip() == "---":
            end_idx = i
            break
    if end_idx is None:
        return "(no description)"
    for i in range(1, end_idx):
        m = re.match(r"^\s*description\s*:\s*(.*)$", lines[i], re.IGNORECASE)
        if m:
            val = m.group(1).strip()
            if val in (">", "|", ">-", "|-"):
                parts: List[str] = []
                for j in range(i + 1, end_idx):
                    if lines[j].startswith((" ", "\t")):
                        parts.append(lines[j].strip())
                    else:
                        break
                val = " ".join(parts).strip()
            elif len(val) >= 2 and val[0] == val[-1] and val[0] in ('"', "'"):
                val = val[1:-1].strip()
            return val if val else "(no description)"
    return "(no description)"


def extract_agents_description(node_dir: Path) -> str:
    agents = node_dir / "AGENTS.md"
    if not agents.is_file():
        return "(no AGENTS.md)"
    return extract_md_description(agents)


def collect_subtopics(node_dir: Path, include_archived: bool) -> List[Tuple[Path, bool]]:
    active: List[Path] = []
    archived: List[Path] = []
    try:
        children = sorted(node_dir.iterdir(), key=lambda p: p.name.lower())
    except OSError:
        return []

    for child in children:
        if not child.is_dir() or dir_base_name(child) != "topics":
            continue
        try:
            t_children = sorted(child.iterdir(), key=lambda p: p.name.lower())
        except OSError:
            continue
        for item in t_children:
            if not item.is_dir() or item.name.startswith("."):
                continue
            if item.name.lower() == "archived":
                if include_archived:
                    try:
                        arch_items = sorted(item.iterdir(), key=lambda p: p.name.lower())
                    except OSError:
                        arch_items = []
                    for a in arch_items:
                        if not a.is_dir() or a.name.startswith("."):
                            continue
                        if re.fullmatch(r"\d{4}", a.name):
                            try:
                                for sub in sorted(a.iterdir(), key=lambda p: p.name.lower()):
                                    if sub.is_dir() and not sub.name.startswith("."):
                                        archived.append(sub)
                            except OSError:
                                pass
                        else:
                            archived.append(a)
                continue
            active.append(item)

    result: List[Tuple[Path, bool]] = [(p, False) for p in sorted(active, key=lambda p: p.name.lower())]
    if include_archived:
        result.extend((p, True) for p in sorted(archived, key=lambda p: p.name.lower()))
    return result


def cmd_topics(args: argparse.Namespace) -> None:
    root = resolve_root(args.root)
    target = resolve_target_dir(root, args.target)
    label = "[ROOT]" if target == root else str(target.relative_to(root))
    print(f"=== Topics ({label}) ===")

    count = 0

    def walk_topics(node_dir: Path, depth: int) -> None:
        nonlocal count
        subtopics = collect_subtopics(node_dir, args.archived)
        indent = "  " * depth
        for sub_dir, is_arch in subtopics:
            count += 1
            desc = extract_agents_description(sub_dir)
            arch_tag = " [archived]" if is_arch else ""
            print(f"{indent}- {sub_dir.name}{arch_tag} — {desc}")
            if args.recursive:
                walk_topics(sub_dir, depth + 1)

    walk_topics(target, 0)
    if count == 0:
        print("(No subtopics found)")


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
        lines = path.read_text(encoding="utf-8-sig", errors="ignore").splitlines()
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
    scratch_checked = 0
    archives_checked = 0

    root_ver = get_agents_version(root / "AGENTS.md")
    if root_ver and root_ver != VERSION:
        warnings.append(
            f"[VERSION] CLI is v{VERSION} while root AGENTS.md declares v{root_ver}. "
            f"See migration notes: {RELEASES_URL}"
        )

    for dirpath, dirnames, filenames in os.walk(root):
        p = Path(dirpath)
        dirnames[:] = [d for d in dirnames if not d.startswith(".")]

        if "JOURNAL.md" in filenames and not is_in_archived(p, root):
            journals_checked += 1
            jfile = p / "JOURNAL.md"
            size = jfile.stat().st_size
            lines = len(jfile.read_text(encoding="utf-8-sig", errors="ignore").splitlines())
            if size > JOURNAL_MAX_BYTES or lines > JOURNAL_MAX_LINES:
                warnings.append(
                    f"[JOURNAL] {jfile.relative_to(root)}: {size / 1024:.1f} KB, {lines} lines (rotate > ~50 KB / {JOURNAL_MAX_LINES} lines)."
                )

        base = dir_base_name(p)
        if base == "output" and not is_in_archived(p, root):
            outputs_checked += 1
            active_files = [f for f in p.iterdir() if f.is_file()]
            if len(active_files) > OUTPUT_MAX_FILES:
                warnings.append(
                    f"[OUTPUT]  {p.relative_to(root)}: {len(active_files)} active files (archive oldest > {OUTPUT_MAX_FILES}, keep {OUTPUT_KEEP_FILES})."
                )

        if p.name.lower() == "scratch" and dir_base_name(p.parent) == "ai-workspace" and not is_in_archived(p, root):
            scratch_checked += 1
            active_files = [f for f in p.iterdir() if f.is_file()]
            if len(active_files) > SCRATCH_MAX_FILES:
                warnings.append(
                    f"[SCRATCH] {p.relative_to(root)}: {len(active_files)} active scratchpads (archive oldest > {SCRATCH_MAX_FILES}, keep {SCRATCH_KEEP_FILES})."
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
            f"OK (v{VERSION}): checked {journals_checked} journal(s), {outputs_checked} output folder(s), "
            f"{scratch_checked} scratch folder(s), {archives_checked} archive folder(s). No maintenance needed."
        )
    else:
        print(f"Found {len(warnings)} maintenance item(s):")
        for w in warnings:
            print(f"- {w}")


def unique_dest_path(dest: Path) -> Path:
    if not dest.exists():
        return dest
    stem = dest.stem
    suffix = dest.suffix
    parent = dest.parent
    idx = 2
    while True:
        cand = parent / f"{stem} ({idx}){suffix}"
        if not cand.exists():
            return cand
        idx += 1


def find_or_default_journal_dir(node_dir: Path) -> Path:
    for child in node_dir.iterdir():
        if child.is_dir() and dir_base_name(child) == "journal":
            return child
    return node_dir / "__Journal"


def date_to_yymmdd(iso_date: str) -> str:
    # YYYY-MM-DD -> YYMMDD
    return iso_date[2:4] + iso_date[5:7] + iso_date[8:10]


def output_sort_key(file_path: Path) -> Tuple[str, str]:
    m = FILE_DATE_PREFIX_RE.match(file_path.name)
    if m:
        dpart = m.group(1)
        tpart = m.group(2) or "0000"
        if len(dpart) == 6:
            dpart = "20" + dpart
        return (f"{dpart}_{tpart}", file_path.name.lower())
    mtime = dt.datetime.fromtimestamp(file_path.stat().st_mtime)
    return (mtime.strftime("%Y%m%d_%H%M"), file_path.name.lower())


def rotate_journal_file(jfile: Path, root: Path, dry_run: bool) -> Optional[str]:
    text = jfile.read_text(encoding="utf-8-sig", errors="ignore")
    lines = text.splitlines()
    size = jfile.stat().st_size
    if size <= JOURNAL_MAX_BYTES and len(lines) <= JOURNAL_MAX_LINES:
        return None

    preamble: List[str] = []
    blocks: List[Tuple[str, List[str], int]] = []  # (date, block_lines, entry_count)
    cur_date: Optional[str] = None
    cur_lines: List[str] = []
    cur_entries = 0

    for line in lines:
        dm = DATE_HEADING_RE.match(line.strip())
        if dm:
            if cur_date is not None:
                blocks.append((cur_date, cur_lines, cur_entries))
            cur_date = dm.group(1)
            cur_lines = [line]
            cur_entries = 0
        else:
            if cur_date is None:
                preamble.append(line)
            else:
                cur_lines.append(line)
                if ENTRY_RE.match(line.strip()):
                    cur_entries += 1

    if cur_date is not None:
        blocks.append((cur_date, cur_lines, cur_entries))

    if len(blocks) < 2:
        return f"[SKIP]    {jfile.relative_to(root)}: exceeds threshold but has fewer than 2 date headings; split manually."

    # Sort date blocks oldest -> newest so rotation works for both newest-first and legacy oldest-first journals
    blocks.sort(key=lambda b: b[0])

    # Keep newest date blocks until we have at least JOURNAL_KEEP_ENTRIES (and leave >=1 old block)
    kept_entries = 0
    split_idx = len(blocks) - 1
    for i in range(len(blocks) - 1, 0, -1):
        kept_entries += blocks[i][2]
        split_idx = i
        if kept_entries >= JOURNAL_KEEP_ENTRIES:
            break

    old_blocks = blocks[:split_idx]
    keep_blocks = blocks[split_idx:]
    if not old_blocks:
        return f"[SKIP]    {jfile.relative_to(root)}: unable to split older blocks cleanly."

    first_d = date_to_yymmdd(old_blocks[0][0])
    last_d = date_to_yymmdd(old_blocks[-1][0])
    journal_dir = find_or_default_journal_dir(jfile.parent)
    archive_path = unique_dest_path(journal_dir / f"{first_d}-{last_d} journal.md")

    rel_j = jfile.relative_to(root)
    rel_arch = archive_path.relative_to(root)
    old_count = sum(b[2] for b in old_blocks)
    keep_count = sum(b[2] for b in keep_blocks)

    if dry_run:
        return f"[DRY-RUN] Rotate {rel_j}: move {old_count} entries ({len(old_blocks)} date blocks) -> {rel_arch}, keep {keep_count} recent entries."

    journal_dir.mkdir(parents=True, exist_ok=True)
    # Write newest date blocks first (reverse chronological order)
    old_content = "\n".join(line for _, blines, _ in reversed(old_blocks) for line in blines).strip() + "\n"
    keep_parts: List[str] = []
    if any(p.strip() for p in preamble):
        keep_parts.append("\n".join(preamble).rstrip())
    keep_parts.append("\n".join(line for _, blines, _ in reversed(keep_blocks) for line in blines).strip())
    keep_content = "\n\n".join(keep_parts).strip() + "\n"

    archive_path.write_text(old_content, encoding="utf-8")
    jfile.write_text(keep_content, encoding="utf-8")
    return f"[JOURNAL] Rotated {rel_j}: moved {old_count} entries -> {rel_arch}, kept {keep_count} recent entries."


def archive_capped_dir(
    target_dir: Path, root: Path, dry_run: bool, max_files: int, keep_files: int, tag: str
) -> Optional[str]:
    active_files = [f for f in target_dir.iterdir() if f.is_file()]
    if len(active_files) <= max_files:
        return None

    sorted_files = sorted(active_files, key=output_sort_key)
    to_archive = sorted_files[: len(sorted_files) - keep_files]
    arch_dir = target_dir / "Archived"
    rel_out = target_dir.relative_to(root)

    if dry_run:
        return f"[DRY-RUN] Archive {rel_out}: move {len(to_archive)} oldest files -> {rel_out}/Archived/, keep {keep_files} active."

    arch_dir.mkdir(parents=True, exist_ok=True)
    for f in to_archive:
        dest = unique_dest_path(arch_dir / f.name)
        shutil.move(str(f), str(dest))
    return f"[{tag:<7}] Archived {len(to_archive)} oldest files from {rel_out} -> {rel_out}/Archived/ (kept {keep_files} active)."


def cmd_maintain(args: argparse.Namespace) -> None:
    root = resolve_root(args.root)
    scope_dir = resolve_target_dir(root, args.scope) if args.scope else root
    actions: List[str] = []

    for dirpath, dirnames, filenames in os.walk(scope_dir):
        p = Path(dirpath)
        dirnames[:] = [d for d in dirnames if not d.startswith(".") and d.lower() != "archived"]

        if "JOURNAL.md" in filenames and not is_in_archived(p, root):
            res = rotate_journal_file(p / "JOURNAL.md", root, args.dry_run)
            if res:
                actions.append(res)

        if dir_base_name(p) == "output" and not is_in_archived(p, root):
            res = archive_capped_dir(p, root, args.dry_run, OUTPUT_MAX_FILES, OUTPUT_KEEP_FILES, "OUTPUT")
            if res:
                actions.append(res)

        if p.name.lower() == "scratch" and dir_base_name(p.parent) == "ai-workspace" and not is_in_archived(p, root):
            res = archive_capped_dir(p, root, args.dry_run, SCRATCH_MAX_FILES, SCRATCH_KEEP_FILES, "SCRATCH")
            if res:
                actions.append(res)

    if not actions:
        print(f"OK (v{VERSION}): nothing to maintain.")
    else:
        for a in actions:
            print(a)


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
            f"# {now:%Y-%m-%d}\n{now:%H%M} - #milestone - Initialized ContextTree root (v{VERSION}).\n"
            if args.lang.lower() != "es"
            else f"# {now:%Y-%m-%d}\n{now:%H%M} - #hito - Inicializada la raíz de ContextTree (v{VERSION}).\n"
        )
        dest_journal.write_text(msg, encoding="utf-8")
        print(f"Created {dest_journal}")

    ai_ws = target / "__AI-Workspace"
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
    parser = argparse.ArgumentParser(prog="ct.py", description=f"ContextTree Framework CLI helper v{VERSION} (zero dependencies).")
    parser.add_argument("--version", action="version", version=f"ContextTree CLI v{VERSION}")
    parser.add_argument("--root", help="Explicit ContextTree root directory (overrides auto-detection).")
    sub = parser.add_subparsers(dest="command", required=True)

    p_ctx = sub.add_parser("context", help="Load full AGENTS.md inheritance chain + target TODO.md for a topic.")
    p_ctx.add_argument("target", nargs="?", help="Topic path (relative/absolute) or partial folder name.")
    p_ctx.set_defaults(func=cmd_context)

    p_top = sub.add_parser("topics", help="List subtopics of the root or a topic with their AGENTS.md description.")
    p_top.add_argument("target", nargs="?", help="Topic path (relative/absolute) or partial folder name (defaults to root/cwd).")
    p_top.add_argument("-r", "--recursive", action="store_true", help="Recurse into nested subtopics.")
    p_top.add_argument("--archived", action="store_true", help="Also include archived subtopics under Archived/.")
    p_top.set_defaults(func=cmd_topics)

    p_jrn = sub.add_parser("journal", help="Unified chronological timeline across journals.")
    p_jrn.add_argument("--days", type=int, help="Include entries from the last N days.")
    p_jrn.add_argument("--since", help="Start date (YYYY-MM-DD, inclusive).")
    p_jrn.add_argument("--until", help="End date (YYYY-MM-DD, inclusive).")
    p_jrn.add_argument("--scope", help="Limit to a topic path or partial topic name.")
    p_jrn.add_argument("--tag", help="Filter by tag (with or without #).")
    p_jrn.add_argument("--query", help="Case-insensitive text search across entry text, tags, and topic.")
    p_jrn.add_argument("--archived", action="store_true", help="Also include rotated journals in __Journal/ and Archived/.")
    p_jrn.add_argument("--limit", type=int, help="Show only the last N matching entries.")
    p_jrn.set_defaults(func=cmd_journal)

    p_chk = sub.add_parser("check", help="Check maintenance thresholds and version alignment across ContextTree.")
    p_chk.set_defaults(func=cmd_check)

    p_mnt = sub.add_parser("maintain", help="Rotate oversized JOURNAL.md files and archive oldest Output files (keep 15).")
    p_mnt.add_argument("--scope", help="Limit maintenance to a topic path or partial topic name.")
    p_mnt.add_argument("--dry-run", action="store_true", help="Preview maintenance actions without modifying files.")
    p_mnt.set_defaults(func=cmd_maintain)

    p_ini = sub.add_parser("init", help="Initialize a new ContextTree root and save ~/.context-tree.json.")
    p_ini.add_argument("path", help="Target directory for the new ContextTree root.")
    p_ini.add_argument("--lang", choices=["en", "es"], default="en", help="Template language (default: en).")
    p_ini.add_argument("--force", action="store_true", help="Overwrite existing AGENTS.md and CLI scripts if present.")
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
