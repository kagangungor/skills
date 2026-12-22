#!/usr/bin/env python3
"""Install one agent skill from a local folder that has already been scanned.

Copies the folder, unchanged, into one or more agent skill directories.
Nothing in the source folder is executed. Standard library only.

Usage:
    python install_skill.py <skill-folder> [--agent claude] [--agent antigravity]
                            [--agent agents] [--dest DIR] [--replace] [--dry-run]

    --agent    claude      -> ~/.claude/skills/<name>
               antigravity -> ~/.gemini/config/skills/<name>
               agents      -> ~/.agents/skills/<name>  (shared by Codex, Gemini CLI and others)
    --dest     any other skills directory; the skill goes to DIR/<name>
    --replace  if the skill is already installed, move the old copy to
               <skills-dir>/.backup/<name>-<timestamp>/ first (never deleted)
    --dry-run  print what would happen, change nothing

The printed SHA-256 uses the same method as this repo's scripts/scan.ps1,
so it can be matched against the hash in a scan report.
Exit codes: 0 installed (or dry run), 1 refused or failed, 2 bad arguments.
"""

import argparse
import hashlib
import os
import re
import shutil
import stat
import sys
import time
from pathlib import Path

AGENT_DIRS = {
    "claude": Path.home() / ".claude" / "skills",
    "antigravity": Path.home() / ".gemini" / "config" / "skills",
    "agents": Path.home() / ".agents" / "skills",
}
NAME_RE = re.compile(r"^[a-z0-9]+(-[a-z0-9]+)*$")
SKIP_DIRS = {".git"}


def fail(message):
    print(f"REFUSED: {message}", file=sys.stderr)
    sys.exit(1)


def read_skill_name(skill_md):
    """Return the `name:` value from SKILL.md frontmatter, or None."""
    text = skill_md.read_text(encoding="utf-8")
    if not text.startswith("---"):
        return None
    end = text.find("\n---", 3)
    if end == -1:
        return None
    for line in text[3:end].splitlines():
        if line.startswith("name:"):
            return line[len("name:"):].strip().strip("'\"")
    return None


def is_link(path):
    """True for a symlink or a Windows junction, on every supported Python version."""
    info = os.lstat(path)
    # Path.is_junction() exists only in Python 3.12+; the reparse tag works from 3.8.
    is_junction = getattr(info, "st_reparse_tag", 0) == getattr(stat, "IO_REPARSE_TAG_MOUNT_POINT", -1)
    return stat.S_ISLNK(info.st_mode) or is_junction


def skill_files(source):
    """All files to copy, as paths relative to source. Refuses links."""
    files = []
    for path in sorted(source.rglob("*")):
        rel = path.relative_to(source)
        if rel.parts and rel.parts[0] in SKIP_DIRS:
            continue
        if is_link(path):
            fail(f"'{rel.as_posix()}' is a link. A link can point outside the skill, so it was not scanned.")
        if path.is_file():
            files.append(rel)
    return files


def content_hash(source, files):
    """SHA-256 over '<file sha256>  <relative path>' lines, joined by newlines.

    Files are ordered by their relative POSIX path with a plain (byte-order) sort,
    the same order scripts/scan.ps1 uses in this repo.
    """
    lines = []
    for rel in sorted(files, key=lambda p: p.as_posix()):
        digest = hashlib.sha256((source / rel).read_bytes()).hexdigest()
        lines.append(f"{digest}  {rel.as_posix()}")
    return hashlib.sha256("\n".join(lines).encode("utf-8")).hexdigest()


def main():
    parser = argparse.ArgumentParser(description="Install a scanned skill folder into agent skill directories.")
    parser.add_argument("source", help="the scanned skill folder (holds SKILL.md)")
    parser.add_argument("--agent", action="append", choices=sorted(AGENT_DIRS), default=[])
    parser.add_argument("--dest", action="append", default=[], help="another skills directory")
    parser.add_argument("--replace", action="store_true")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    if not args.agent and not args.dest:
        parser.error("give at least one --agent or --dest")

    source = Path(args.source).resolve()
    skill_md = source / "SKILL.md"
    if not skill_md.is_file():
        fail(f"no SKILL.md in {source}")

    name = read_skill_name(skill_md)
    if not name or not NAME_RE.match(name):
        fail(f"SKILL.md name {name!r} is missing or not lowercase letters, digits and hyphens")

    files = skill_files(source)
    print(f"Skill:   {name}")
    print(f"Source:  {source}")
    print(f"Files:   {len(files)}")
    print(f"SHA-256: {content_hash(source, files)}")

    roots = [AGENT_DIRS[a] for a in args.agent] + [Path(d).expanduser().resolve() for d in args.dest]
    stamp = time.strftime("%Y%m%d-%H%M%S")

    roots = list(dict.fromkeys(roots))

    # Check every target before changing anything, so a refusal never leaves a half-done install.
    for root in roots:
        target = root / name
        if target.resolve() == source:
            fail(f"{target} is the source folder itself")
        if (target.exists() or target.is_symlink()) and not args.replace:
            fail(f"{target} already exists. Re-run with --replace to keep the old copy in a backup and install the new one.")

    for root in roots:
        target = root / name
        if target.exists() or target.is_symlink():
            backup = root / ".backup" / f"{name}-{stamp}"
            print(f"Backup:  {target} -> {backup}")
            if not args.dry_run:
                backup.parent.mkdir(parents=True, exist_ok=True)
                shutil.move(str(target), str(backup))
        print(f"Install: {target}")
        if args.dry_run:
            continue
        for rel in files:
            dest = target / rel
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(source / rel, dest)

    print("Dry run: nothing changed." if args.dry_run else "Done. Restart the agent so it loads the skill.")


if __name__ == "__main__":
    main()
