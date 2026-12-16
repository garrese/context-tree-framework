#!/usr/bin/env python3
"""
ct.py — Optional zero-dependency CLI helper for ContextTree Framework.

Subcommands:
  context [target]    Load full AGENTS.md inheritance chain + target TODO.md + companions + warnings.
  topics [target]     List subtopics with their AGENTS.md description (--recursive, --archived).
  search [query]      Layered content search and metadata catalog (--layers, --include, --deep, --all, --tag).
  journal [options]   Build a unified chronological timeline across JOURNAL.md, __Journal/, and Archived/.
  check               Scan the whole ContextTree for maintenance thresholds and version mismatches.
  maintain [options]  Rotate oversized JOURNAL.md files and archive oldest *_Output files (keep 15).
  init <path>         Initialize a new ContextTree root and save ~/.context-tree.json.
"""

from __future__ import annotations

import argparse
import datetime as dt
import html
import json
import os
import re
import shutil
import sys
from pathlib import Path
from typing import Dict, Iterable, List, Optional, Set, Tuple

VERSION = "1.3.0"
RELEASES_URL = "https://github.com/garrese/context-tree-framework/tree/main/releases"

JOURNAL_MAX_BYTES = 50 * 1024  # ~50 KB
JOURNAL_MAX_LINES = 900
JOURNAL_KEEP_ENTRIES = 20
OUTPUT_MAX_FILES = 25
OUTPUT_KEEP_FILES = 15
MEMOS_MAX_FILES = 25
MEMOS_KEEP_FILES = 15
ARCHIVED_MAX_ITEMS = 300

SEARCH_DEFAULT_LIMIT = 20
SEARCH_DEFAULT_MAX_MATCHES = 3
SEARCH_MAX_FILE_BYTES = 5 * 1024 * 1024
SEARCH_MAX_LINE_LEN = 200
SEARCH_LAYERS_ORDER = ["agents", "wiki", "root", "outputs", "memos", "input", "input-raw", "journal", "workspace"]
SEARCH_DEFAULT_LAYERS = ["agents", "wiki"]
SEARCH_DEEP_LAYERS = ["agents", "wiki", "root", "outputs", "memos", "input"]
SEARCH_LAYER_ALIASES = {
    "agent": "agents",
    "output": "outputs",
    "memo": "memos",
    "inputs": "input",
    "journals": "journal",
}
SEARCH_LAYER_LABELS = {
    "agents": "agents",
    "wiki": "wiki",
    "root": "root",
    "outputs": "output",
    "memos": "memo",
    "input": "input",
    "input-raw": "input-raw",
    "journal": "journal",
    "workspace": "workspace",
}
TEXT_EXTENSIONS = {
    ".md", ".markdown", ".txt", ".html", ".htm", ".json", ".yaml", ".yml",
    ".toml", ".csv", ".tsv", ".xml", ".sql", ".py", ".ps1", ".sh", ".js",
    ".ts", ".css", ".ini", ".cfg", ".conf", ".log", ".rst", ".tex",
}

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

    # Fuzzy match topic/folder name under root: prioritize active directories, fallback to Archived/
    needle = target.lower()
    active_matches: List[Path] = []
    archived_matches: List[Path] = []
    for dirpath, dirnames, _ in os.walk(root):
        dirnames[:] = [d for d in dirnames if not d.startswith(".")]
        p = Path(dirpath)
        if p == root:
            continue
        if dir_base_name(p) is not None:
            continue
        if p.name.lower() == "archived":
            continue
        if re.fullmatch(r"\d{4}", p.name) and p.parent.name.lower() == "archived":
            continue
        if needle in p.name.lower():
            if is_in_archived(p, root):
                archived_matches.append(p)
            else:
                active_matches.append(p)

    matches = active_matches if active_matches else archived_matches
    if len(matches) == 1:
        return matches[0]
    if len(matches) > 1:
        rel_list = "\n  - ".join(str(m.relative_to(root)) for m in sorted(matches))
        sys.exit(f"Error: ambiguous topic match for '{target}'. Matches:\n  - {rel_list}")
    sys.exit(f"Error: target path or topic not found under {root}: {target}")


def split_csv_args(values: Optional[List[str]]) -> List[str]:
    if not values:
        return []
    out: List[str] = []
    for raw in values:
        for part in raw.split(","):
            item = part.strip()
            if item:
                out.append(item)
    return out


def resolve_scope_dirs(root: Path, scopes: Optional[List[str]]) -> List[Path]:
    items = split_csv_args(scopes)
    if not items:
        return [root]
    resolved: List[Path] = []
    seen: Set[Path] = set()
    for item in items:
        d = resolve_target_dir(root, item)
        if d not in seen:
            seen.add(d)
            resolved.append(d)
    return resolved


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
            memos = find_memos_dir(node_dir)
            if memos is not None:
                m_files = [f for f in memos.iterdir() if f.is_file()]
                if len(m_files) > MEMOS_MAX_FILES:
                    warnings.append(
                        f"{memos.relative_to(root)} has {len(m_files)} active memos (limit {MEMOS_MAX_FILES}; archive oldest keeping {MEMOS_KEEP_FILES})."
                    )
                m_arch = memos / "Archived"
                if m_arch.is_dir():
                    direct_items = [x for x in m_arch.iterdir() if not (x.is_dir() and re.fullmatch(r"\d{4}", x.name))]
                    if len(direct_items) > ARCHIVED_MAX_ITEMS:
                        warnings.append(
                            f"{m_arch.relative_to(root)} has {len(direct_items)} flat items (limit {ARCHIVED_MAX_ITEMS}; organize into Archived/YYYY/)."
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

    memos_dir = find_memos_dir(target)
    if memos_dir is not None:
        m_files = [f for f in memos_dir.iterdir() if f.is_file() and not f.name.startswith(".")]
        if m_files:
            m_files.sort(key=output_sort_key, reverse=True)
            print(f"=== Memos ({memos_dir.relative_to(root)}) ===")
            for mf in m_files:
                desc = extract_md_description(mf)
                print(f"- {mf.name} — {desc}")
            print()

    warnings = node_maintenance_warnings(target, root)
    if warnings:
        print("=== Maintenance Warnings ===")
        for w in warnings:
            print(f"- {w}")


def find_memos_dir(node_dir: Path) -> Optional[Path]:
    try:
        children = sorted(node_dir.iterdir(), key=lambda p: p.name.lower())
    except OSError:
        return None
    for child in children:
        if child.is_dir() and dir_base_name(child) == "ai-workspace":
            try:
                for sub in child.iterdir():
                    if sub.is_dir() and sub.name.lower() == "memos":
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
    scope_dirs = resolve_scope_dirs(root, args.scope)
    include_archived = not args.not_archived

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

    seen_files: Set[Path] = set()
    all_entries: List[Tuple[str, str, str, List[str], str]] = []
    for scope_dir in scope_dirs:
        for jf in iter_journal_files(scope_dir, include_archived):
            rjf = jf.resolve()
            if rjf in seen_files:
                continue
            seen_files.add(rjf)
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


def normalize_layer_name(name: str) -> str:
    low = name.strip().lower()
    low = SEARCH_LAYER_ALIASES.get(low, low)
    if low not in SEARCH_LAYERS_ORDER:
        valid = ", ".join(SEARCH_LAYERS_ORDER)
        sys.exit(f"Error: unknown layer '{name}'. Valid layers: {valid}")
    return low


def resolve_search_layers(args: argparse.Namespace) -> Set[str]:
    if args.all:
        selected = set(SEARCH_LAYERS_ORDER)
    elif args.deep:
        selected = set(SEARCH_DEEP_LAYERS)
    elif args.layers:
        selected = {normalize_layer_name(x) for x in split_csv_args(args.layers)}
    else:
        selected = set(SEARCH_DEFAULT_LAYERS)

    if args.include:
        for x in split_csv_args(args.include):
            selected.add(normalize_layer_name(x))
    return selected


def classify_file(file_path: Path, root: Path) -> Tuple[str, bool]:
    """Return (layer_name, is_archived) for a file inside ContextTree root."""
    rel = file_path.relative_to(root)
    parts = rel.parts
    dir_parts = parts[:-1]
    fname = parts[-1]
    fname_low = fname.lower()
    in_arch = any(p.lower() == "archived" for p in dir_parts)

    # Find nearest enclosing framework folder after the last Topics folder (each topic is a new node)
    last_topics_idx = -1
    for i, part in enumerate(dir_parts):
        if dir_base_name(Path(part)) == "topics":
            last_topics_idx = i

    node_rel_dirs = dir_parts[last_topics_idx + 2 :] if last_topics_idx >= 0 and len(dir_parts) > last_topics_idx + 1 else (
        dir_parts if last_topics_idx < 0 else ()
    )
    # Handle files inside _Topics/Archived/<topic>/... or _Topics/Archived/YYYY/<topic>/...
    if last_topics_idx >= 0 and len(dir_parts) > last_topics_idx + 1 and dir_parts[last_topics_idx + 1].lower() == "archived":
        idx = last_topics_idx + 2
        if idx < len(dir_parts) and re.fullmatch(r"\d{4}", dir_parts[idx]):
            idx += 1
        # idx is now the archived topic folder itself
        node_rel_dirs = dir_parts[idx + 1 :] if idx < len(dir_parts) else ()

    top_fw = dir_base_name(Path(node_rel_dirs[0])) if node_rel_dirs else None

    if fname == "AGENTS.md" or re.fullmatch(r"AGENTS_.+\.md", fname):
        return ("agents", in_arch)
    if fname == "JOURNAL.md":
        return ("journal", in_arch)
    if top_fw == "journal":
        return ("journal", True)
    if top_fw == "wiki":
        return ("wiki", in_arch)
    if top_fw == "output":
        return ("outputs", in_arch)
    if top_fw in ("input", "raw"):
        if fname_low == "_index.md":
            return ("input", in_arch)
        return ("input-raw", in_arch)
    if top_fw == "ai-workspace":
        if any(p.lower() == "memos" for p in node_rel_dirs[1:]):
            return ("memos", in_arch)
        return ("workspace", in_arch)
    return ("root", in_arch)


def is_searchable_text_file(file_path: Path) -> bool:
    if file_path.name.startswith("."):
        return False
    if file_path.suffix.lower() not in TEXT_EXTENSIONS:
        return False
    try:
        st = file_path.stat()
    except OSError:
        return False
    if st.st_size > SEARCH_MAX_FILE_BYTES:
        return False
    try:
        with file_path.open("rb") as fh:
            sample = fh.read(1024)
        if b"\x00" in sample:
            return False
    except OSError:
        return False
    return True


def parse_yaml_frontmatter(lines: List[str]) -> Tuple[str, List[str], int]:
    """Extract (description, tags, body_start_idx) from Markdown YAML frontmatter."""
    if not lines or lines[0].strip() != "---":
        return ("", [], 0)
    end_idx = None
    for i in range(1, min(len(lines), 60)):
        if lines[i].strip() == "---":
            end_idx = i
            break
    if end_idx is None:
        return ("", [], 0)

    desc = ""
    tags: List[str] = []
    i = 1
    while i < end_idx:
        line = lines[i]
        m_desc = re.match(r"^\s*description\s*:\s*(.*)$", line, re.IGNORECASE)
        if m_desc:
            val = m_desc.group(1).strip()
            if val in (">", "|", ">-", "|-"):
                parts: List[str] = []
                j = i + 1
                while j < end_idx and lines[j].startswith((" ", "\t")):
                    parts.append(lines[j].strip())
                    j += 1
                desc = " ".join(parts).strip()
                i = j
                continue
            if len(val) >= 2 and val[0] == val[-1] and val[0] in ('"', "'"):
                val = val[1:-1].strip()
            desc = val
            i += 1
            continue

        m_tags = re.match(r"^\s*tags\s*:\s*(.*)$", line, re.IGNORECASE)
        if m_tags:
            val = m_tags.group(1).strip()
            if val.startswith("[") and val.endswith("]"):
                inner = val[1:-1].strip()
                if inner:
                    for item in inner.split(","):
                        t = item.strip().strip('"').strip("'").strip()
                        if t:
                            tags.append(t)
                i += 1
                continue
            elif val:
                for item in val.split(","):
                    t = item.strip().strip('"').strip("'").strip()
                    if t:
                        tags.append(t)
                i += 1
                continue
            else:
                j = i + 1
                while j < end_idx:
                    m_item = re.match(r"^\s*-\s+(.*)$", lines[j])
                    if m_item:
                        t = m_item.group(1).strip().strip('"').strip("'").strip()
                        if t:
                            tags.append(t)
                        j += 1
                    elif not lines[j].strip():
                        j += 1
                    else:
                        break
                i = j
                continue
        i += 1

    return (desc, tags, end_idx + 1)


def extract_html_metadata(text: str) -> Tuple[str, List[str], str]:
    """Extract (description, keywords_as_tags, title) from HTML <head>."""
    head_slice = text[:8192]
    desc = ""
    tags: List[str] = []
    title = ""

    m_title = re.search(r"<title[^>]*>(.*?)</title>", head_slice, re.IGNORECASE | re.DOTALL)
    if m_title:
        title = re.sub(r"\s+", " ", html.unescape(m_title.group(1))).strip()

    for m_meta in re.finditer(r"<meta\b[^>]*>", head_slice, re.IGNORECASE):
        tag_str = m_meta.group(0)
        m_name = re.search(r'\bname\s*=\s*(?:"([^"]*)"|\'([^\']*)\'|([^\s>]+))', tag_str, re.IGNORECASE)
        m_cont = re.search(r'\bcontent\s*=\s*(?:"([^"]*)"|\'([^\']*)\'|([^\s>]+))', tag_str, re.IGNORECASE)
        if not m_name or not m_cont:
            continue
        name = (m_name.group(1) or m_name.group(2) or m_name.group(3) or "").strip().lower()
        content = html.unescape(m_cont.group(1) or m_cont.group(2) or m_cont.group(3) or "").strip()
        if name == "description" and not desc:
            desc = content
        elif name == "keywords":
            for kw in content.split(","):
                k = kw.strip()
                if k:
                    tags.append(k)

    return (desc, tags, title)


def extract_file_metadata(file_path: Path, lines: List[str], text: str, layer: str) -> Tuple[str, List[str], str]:
    """Return (description, tags, title)."""
    ext = file_path.suffix.lower()
    if ext in (".html", ".htm"):
        return extract_html_metadata(text)

    desc, tags, body_idx = parse_yaml_frontmatter(lines) if ext in (".md", ".markdown") else ("", [], 0)
    title = ""
    if ext in (".md", ".markdown"):
        for line in lines[body_idx : body_idx + 40]:
            m_h1 = re.match(r"^#\s+(.+)$", line.strip())
            if m_h1:
                title = m_h1.group(1).strip()
                break

    if layer == "journal":
        seen_t: Set[str] = {t.lower().lstrip("#") for t in tags}
        for line in lines:
            em = ENTRY_RE.match(line.strip())
            if em:
                tm = TAGS_PREFIX_RE.match(em.group(2).strip())
                if tm:
                    for tok in tm.group(1).split():
                        clean = tok.lstrip("#").strip()
                        if clean and clean.lower() not in seen_t:
                            seen_t.add(clean.lower())
                            tags.append(clean)

    return (desc, tags, title)


def truncate_match_line(line: str, needle: Optional[str], max_len: int = SEARCH_MAX_LINE_LEN) -> str:
    clean = line.strip()
    if len(clean) <= max_len:
        return clean
    if not needle:
        return clean[: max_len - 3].rstrip() + "..."
    pos = clean.lower().find(needle)
    if pos < 0:
        return clean[: max_len - 3].rstrip() + "..."
    half = max_len // 2
    start = max(0, pos - half)
    end = min(len(clean), start + max_len)
    if end - start < max_len:
        start = max(0, end - max_len)
    prefix = "..." if start > 0 else ""
    suffix = "..." if end < len(clean) else ""
    return f"{prefix}{clean[start:end].strip()}{suffix}"


def find_body_matches(lines: List[str], needle: str, is_html: bool) -> List[int]:
    """Return 0-based line indices matching needle (skipping <style>/<script> blocks in HTML)."""
    hit_indices: List[int] = []
    in_skip_block = False
    for idx, raw in enumerate(lines):
        if is_html:
            low = raw.lower()
            if not in_skip_block:
                if re.search(r"<(style|script)\b", low) and not re.search(r"</(style|script)>", low):
                    in_skip_block = True
                    continue
                if re.search(r"<(style|script)\b.*?</(style|script)>", low):
                    cleaned = re.sub(r"<(style|script)\b.*?</(style|script)>", "", low)
                    if needle in cleaned:
                        hit_indices.append(idx)
                    continue
            else:
                if re.search(r"</(style|script)>", low):
                    in_skip_block = False
                continue
        if needle in raw.lower():
            hit_indices.append(idx)
    return hit_indices


def output_recency_key(file_path: Path) -> Tuple[int, str]:
    m = FILE_DATE_PREFIX_RE.match(file_path.name)
    if m:
        dpart = m.group(1)
        tpart = m.group(2) or "0000"
        if len(dpart) == 6:
            dpart = "20" + dpart
        try:
            return (-int(dpart + tpart), file_path.name.lower())
        except ValueError:
            pass
    try:
        mtime = dt.datetime.fromtimestamp(file_path.stat().st_mtime)
        return (-int(mtime.strftime("%Y%m%d%H%M")), file_path.name.lower())
    except OSError:
        return (0, file_path.name.lower())


def cmd_search(args: argparse.Namespace) -> None:
    root = resolve_root(args.root)
    scope_dirs = resolve_scope_dirs(root, args.scope)
    selected_layers = resolve_search_layers(args)
    required_tags = [t.lower().lstrip("#") for t in split_csv_args(args.tag)]
    query_raw = args.query.strip() if args.query else ""
    needle = query_raw.lower() if query_raw else None

    layer_rank = {name: i for i, name in enumerate(SEARCH_LAYERS_ORDER)}
    seen_files: Set[Path] = set()
    results: List[Dict[str, object]] = []

    for scope_dir in scope_dirs:
        for dirpath, dirnames, filenames in os.walk(scope_dir):
            dirnames[:] = [d for d in dirnames if not d.startswith(".")]
            if args.not_archived:
                dirnames[:] = [d for d in dirnames if d.lower() != "archived"]
            p = Path(dirpath)
            for fname in sorted(filenames):
                fp = p / fname
                rfp = fp.resolve()
                if rfp in seen_files:
                    continue
                seen_files.add(rfp)

                layer, is_arch = classify_file(fp, root)
                if layer not in selected_layers:
                    continue
                if args.not_archived and is_arch:
                    continue
                if not is_searchable_text_file(fp):
                    continue

                try:
                    text = fp.read_text(encoding="utf-8-sig", errors="ignore")
                except OSError:
                    continue
                lines = text.splitlines()
                desc, tags, title = extract_file_metadata(fp, lines, text, layer)

                if required_tags:
                    file_tags_low = {t.lower().lstrip("#") for t in tags}
                    if not all(rt in file_tags_low for rt in required_tags):
                        continue

                rel_str = fp.relative_to(root).as_posix()
                meta_hit = False
                hit_indices: List[int] = []

                if needle is not None:
                    meta_blob = " ".join([rel_str, title, desc, " ".join(tags)]).lower()
                    meta_hit = needle in meta_blob
                    if not args.meta_only:
                        is_html = fp.suffix.lower() in (".html", ".htm")
                        hit_indices = find_body_matches(lines, needle, is_html)
                    if not meta_hit and not hit_indices:
                        continue

                results.append(
                    {
                        "path": fp,
                        "rel": rel_str,
                        "layer": layer,
                        "label": SEARCH_LAYER_LABELS[layer],
                        "is_archived": is_arch,
                        "desc": desc,
                        "tags": tags,
                        "meta_hit": meta_hit,
                        "hit_indices": hit_indices,
                        "lines": lines,
                    }
                )

    if not results:
        print("No matching results found.")
        return

    def sort_key(item: Dict[str, object]) -> Tuple[int, int, int, Tuple[int, str]]:
        layer = str(item["layer"])
        fp = item["path"]
        assert isinstance(fp, Path)
        tie = output_recency_key(fp) if layer in ("outputs", "memos") else (0, str(item["rel"]).lower())
        return (
            1 if item["is_archived"] else 0,
            layer_rank[layer],
            0 if item["meta_hit"] else 1,
            tie,
        )

    results.sort(key=sort_key)

    total_files = len(results)
    active_count = sum(1 for r in results if not r["is_archived"])
    archived_count = total_files - active_count
    total_matches = sum(len(r["hit_indices"]) for r in results)  # type: ignore[arg-type]

    limit = args.limit
    shown = results if limit <= 0 else results[:limit]
    max_matches = args.max_matches
    ctx = max(0, args.context)

    for idx_r, r in enumerate(shown):
        if idx_r > 0:
            print()
        print(f"[{r['label']}] {r['rel']}")
        if r["desc"]:
            print(f"  desc: {r['desc']}")
        if r["tags"]:
            tags_list = r["tags"]
            assert isinstance(tags_list, list)
            print(f"  tags: [{', '.join(tags_list)}]")

        hit_indices = r["hit_indices"]
        assert isinstance(hit_indices, list)
        lines = r["lines"]
        assert isinstance(lines, list)

        if hit_indices:
            selected_hits = hit_indices if max_matches <= 0 else hit_indices[:max_matches]
            remaining = len(hit_indices) - len(selected_hits)
            if ctx == 0:
                for hi in selected_hits:
                    snippet = truncate_match_line(lines[hi], needle)
                    print(f"  L{hi + 1}: {snippet}")
            else:
                selected_set = set(selected_hits)
                ranges: List[Tuple[int, int]] = []
                for hi in selected_hits:
                    s = max(0, hi - ctx)
                    e = min(len(lines) - 1, hi + ctx)
                    if ranges and s <= ranges[-1][1] + 1:
                        ranges[-1] = (ranges[-1][0], max(ranges[-1][1], e))
                    else:
                        ranges.append((s, e))
                for r_i, (s, e) in enumerate(ranges):
                    if r_i > 0:
                        print("  --")
                    for li in range(s, e + 1):
                        mark = ":" if li in selected_set else "|"
                        snippet = truncate_match_line(lines[li], needle if li in selected_set else None)
                        print(f"  L{li + 1}{mark} {snippet}")
            if remaining > 0:
                print(f"  (+{remaining} more matches)")

    if total_files > len(shown):
        print()
        if needle is not None and not args.meta_only:
            print(
                f"Showing {len(shown)} of {total_files} matching files "
                f"({active_count} active, {archived_count} archived; {total_matches} total matches). "
                f"Use --limit 0, --not-archived, --scope, or --layers to refine."
            )
        else:
            print(
                f"Showing {len(shown)} of {total_files} files "
                f"({active_count} active, {archived_count} archived). "
                f"Use --limit 0, --not-archived, --scope, or --layers to refine."
            )


def cmd_check(args: argparse.Namespace) -> None:
    root = resolve_root(args.root)
    warnings: List[str] = []
    journals_checked = 0
    outputs_checked = 0
    memos_checked = 0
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

        if p.name.lower() == "memos" and dir_base_name(p.parent) == "ai-workspace" and not is_in_archived(p, root):
            memos_checked += 1
            active_files = [f for f in p.iterdir() if f.is_file()]
            if len(active_files) > MEMOS_MAX_FILES:
                warnings.append(
                    f"[MEMOS]   {p.relative_to(root)}: {len(active_files)} active memos (archive oldest > {MEMOS_MAX_FILES}, keep {MEMOS_KEEP_FILES})."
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
            f"{memos_checked} memo folder(s), {archives_checked} archive folder(s). No maintenance needed."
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
    scope_dirs = resolve_scope_dirs(root, args.scope)
    actions: List[str] = []
    seen_dirs: Set[Path] = set()

    for scope_dir in scope_dirs:
        for dirpath, dirnames, filenames in os.walk(scope_dir):
            p = Path(dirpath)
            rp = p.resolve()
            dirnames[:] = [d for d in dirnames if not d.startswith(".") and d.lower() != "archived"]
            if rp in seen_dirs:
                continue
            seen_dirs.add(rp)

            if "JOURNAL.md" in filenames and not is_in_archived(p, root):
                res = rotate_journal_file(p / "JOURNAL.md", root, args.dry_run)
                if res:
                    actions.append(res)

            if dir_base_name(p) == "output" and not is_in_archived(p, root):
                res = archive_capped_dir(p, root, args.dry_run, OUTPUT_MAX_FILES, OUTPUT_KEEP_FILES, "OUTPUT")
                if res:
                    actions.append(res)

            if p.name.lower() == "memos" and dir_base_name(p.parent) == "ai-workspace" and not is_in_archived(p, root):
                res = archive_capped_dir(p, root, args.dry_run, MEMOS_MAX_FILES, MEMOS_KEEP_FILES, "MEMOS")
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

    p_src = sub.add_parser("search", help="Layered content search and metadata catalog across ContextTree.")
    p_src.add_argument("query", nargs="?", help="Optional case-insensitive search text (omit to list metadata catalog).")
    p_src.add_argument("--layers", action="append", help="Comma-separated layers replacing default (agents,wiki). Valid: agents,wiki,root,outputs,memos,input,input-raw,journal,workspace.")
    p_src.add_argument("--include", action="append", help="Comma-separated layers to add on top of default (or --layers).")
    p_src.add_argument("--deep", action="store_true", help="Preset: agents,wiki,root,outputs,memos,input.")
    p_src.add_argument("--all", action="store_true", help="Search across all layers.")
    p_src.add_argument("--scope", action="append", help="Limit to one or more topics (comma-separated or repeatable).")
    p_src.add_argument("--tag", action="append", help="Filter by tag/keyword (comma-separated or repeatable; all must match).")
    p_src.add_argument("--meta-only", action="store_true", help="Match only against path, title, description, and tags/keywords.")
    p_src.add_argument("--not-archived", action="store_true", help="Exclude files inside Archived/ folders and rotated __Journal/ logs.")
    p_src.add_argument("-C", "--context", type=int, default=0, help="Lines of surrounding context around each match (default: 0).")
    p_src.add_argument("--max-matches", type=int, default=SEARCH_DEFAULT_MAX_MATCHES, help=f"Max matching lines per file (default: {SEARCH_DEFAULT_MAX_MATCHES}; 0 = unlimited).")
    p_src.add_argument("--limit", type=int, default=SEARCH_DEFAULT_LIMIT, help=f"Max files returned (default: {SEARCH_DEFAULT_LIMIT}; 0 = unlimited).")
    p_src.set_defaults(func=cmd_search)

    p_jrn = sub.add_parser("journal", help="Unified chronological timeline across journals.")
    p_jrn.add_argument("--days", type=int, help="Include entries from the last N days.")
    p_jrn.add_argument("--since", help="Start date (YYYY-MM-DD, inclusive).")
    p_jrn.add_argument("--until", help="End date (YYYY-MM-DD, inclusive).")
    p_jrn.add_argument("--scope", action="append", help="Limit to one or more topics (comma-separated or repeatable).")
    p_jrn.add_argument("--tag", help="Filter by tag (with or without #).")
    p_jrn.add_argument("--query", help="Case-insensitive text search across entry text, tags, and topic.")
    p_jrn.add_argument("--not-archived", action="store_true", help="Exclude rotated journals in __Journal/ and Archived/.")
    p_jrn.add_argument("--archived", action="store_true", help=argparse.SUPPRESS)
    p_jrn.add_argument("--limit", type=int, help="Show only the last N matching entries.")
    p_jrn.set_defaults(func=cmd_journal)

    p_chk = sub.add_parser("check", help="Check maintenance thresholds and version alignment across ContextTree.")
    p_chk.set_defaults(func=cmd_check)

    p_mnt = sub.add_parser("maintain", help="Rotate oversized JOURNAL.md files and archive oldest Output files (keep 15).")
    p_mnt.add_argument("--scope", action="append", help="Limit maintenance to one or more topics (comma-separated or repeatable).")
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
