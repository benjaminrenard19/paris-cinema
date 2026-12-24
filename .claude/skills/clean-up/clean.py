#!/usr/bin/env python3
"""Finds what Sloth Cinema no longer needs on this Mac. Deletes nothing without --apply or --trash.

  clean.py                    # preview
  clean.py --apply            # delete the safe group (can be rebuilt, unused, not open)
  clean.py --trash PATH ...   # move items of the "ask" group to the Trash
"""
import argparse
import os
import plistlib
import shutil
import subprocess
import sys
import time
from pathlib import Path

HOUR = 3600
MEDIA = {".png", ".jpg", ".jpeg", ".heic", ".gif", ".mp4", ".mov", ".m4v", ".webm"}
BUILDERS = ("xcodebuild", "swift-frontend", "XCBBuildService", "SWBBuildService")
KEEP = ("data", "SDK", ".git", ".claude", "node_modules")


def run(*cmd):
    return subprocess.run(cmd, capture_output=True, text=True, errors="replace").stdout


def measure(path):
    """Size on disk and the last change inside. Links aren't followed."""
    s = path.lstat()
    size, last = s.st_blocks * 512, s.st_mtime
    if path.is_dir() and not path.is_symlink():
        for d, dirs, files in os.walk(path):
            for n in dirs + files:
                try:
                    s = os.lstat(os.path.join(d, n))
                except OSError:
                    continue
                size += s.st_blocks * 512
                last = max(last, s.st_mtime)
    return size, last


def human(n):
    for u in ("B", "KB", "MB", "GB"):
        if n < 1000 or u == "GB":
            return f"{n:.0f} {u}" if u in ("B", "KB") else f"{n:.1f} {u}"
        n /= 1000


class Finder:
    def __init__(self, root, home, tmp, now=None):
        self.root, self.home, self.tmp, self.now = root, home, tmp, now or time.time()
        self.safe, self.ask, self.left = [], [], []
        self.open = [l[1:] for l in run("lsof", "-n", "-P", "-w", "-Fn").splitlines() if l.startswith("n/")]
        # What runs, except this script and what started it: their command lines name the paths to clean
        rows = [l.split(None, 2) for l in run("ps", "-axo", "pid=,ppid=,args=").splitlines()]
        parent, mine, pid = {x[0]: x[1] for x in rows}, set(), str(os.getpid())
        while pid in parent and pid not in mine:
            mine.add(pid)
            pid = parent[pid]
        self.commands = "\n".join(x[2] + " " for x in rows if len(x) == 3 and x[0] not in mine)
        self.building = any(b in line.split(" ")[0] for line in self.commands.splitlines() for b in BUILDERS[:2])
        out = run("git", "-C", str(root), "worktree", "list", "--porcelain")
        self.worktrees = [Path(l[9:]) for l in out.splitlines() if l.startswith("worktree ")]
        self.tracked = set(run("git", "-C", str(root), "ls-files", "-z").split("\0")) - {""}

    def why_not(self, path, last, hours, build=False):
        """Why it can't go now, or None."""
        p = str(path)
        if path.is_symlink():
            return "a link"
        if any(o == p or o.startswith(p + "/") for o in self.open) or p + "/" in self.commands or p + " " in self.commands:
            return "in use"
        if build and self.building:
            return "a build is running"
        if any(w == path or path in w.parents for w in self.worktrees):
            return "holds a git worktree"
        if self.now - last < hours * HOUR:
            return f"used in the last {hours} h"
        return None

    def add(self, group, path, what, hours, build=False):
        if not os.path.lexists(path):
            return
        if path.is_relative_to(self.root):
            rel = path.relative_to(self.root).as_posix()
            if rel in self.tracked or any(t.startswith(rel + "/") for t in self.tracked):
                return
        size, last = measure(path)
        reason = self.why_not(path, last, hours, build)
        if reason:
            self.left.append((path, size, f"{what}: {reason}"))
        else:
            days = int((self.now - last) // 86400)
            group.append((path, size, f"{what}, {'today' if not days else f'{days} days old'}"))

    def find(self):
        r, b = self.root, self.root / "build"
        for n in ("Build", "sim", "dd-device", "Index.noindex", "ModuleCache.noindex", "CompilationCache.noindex",
                  "SDKStatCaches.noindex", "SDKExplicitPrecompiledModules", "Logs"):
            self.add(self.safe, b / n, "old build", 24, build=True)
        # The one build folder in use: its caches make the next build fast, so only after a few quiet days
        self.add(self.safe, b / "dd", "current build folder", 72, build=True)
        if b.is_dir() and not b.is_symlink():
            for p in sorted(b.iterdir()):
                if p.suffix == ".xcarchive":
                    self.add(self.ask, p, "app archive (needed to read its crash reports)", 0)
                elif p.suffix.lower() in MEDIA:
                    self.add(self.ask, p, "picture or video", 0)
        derived = self.home / "Library/Developer/Xcode/DerivedData"
        for p in sorted(derived.glob("ParisCinema-*")) if derived.is_dir() else []:
            try:
                project = Path(plistlib.loads((p / "info.plist").read_bytes())["WorkspacePath"])
            except Exception:
                self.left.append((p, measure(p)[0], "Xcode build: can't tell which project it's from"))
                continue
            if project.is_relative_to(r) or not project.exists():
                self.add(self.safe, p, "Xcode build", 24, build=True)
        # In the project: Python's caches, and pictures or videos git doesn't know
        for d, dirs, files in os.walk(r):
            here = Path(d)
            if here == r:
                dirs[:] = [x for x in dirs if x not in KEEP and x != "build"]
            dirs[:] = [x for x in dirs if x not in (".git", "node_modules") and not (here / x).is_symlink()]
            if "__pycache__" in dirs:
                dirs.remove("__pycache__")
                self.add(self.safe, here / "__pycache__", "Python cache", 1)
            for n in sorted(files):
                if Path(n).suffix.lower() in MEDIA:
                    self.add(self.ask, here / n, "picture or video", 0)
        if self.tmp.is_dir():
            for p in sorted(self.tmp.iterdir()):
                if p.is_dir() and not p.is_symlink() and any(n for _, _, n in os.walk(p)):
                    self.add(self.ask, p, "temporary folder of an older session", 48)
        return self


def show(title, items, brief=False):
    if not items:
        return
    print(f"\n{title} ({human(sum(i[1] for i in items))})")
    small = [i for i in items if brief and i[1] < 1e6]
    for path, size, what in sorted(items, key=lambda i: -i[1]):
        if not brief or size >= 1e6:
            print(f"  {human(size):>9}  {path}  [{what}]")
    if small:
        print(f"  and {len(small)} items under 1 MB")


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    g = a.add_mutually_exclusive_group()
    g.add_argument("--apply", action="store_true")
    g.add_argument("--trash", nargs="+", metavar="PATH")
    a.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[3], help=argparse.SUPPRESS)
    a.add_argument("--home", type=Path, default=Path.home(), help=argparse.SUPPRESS)
    a.add_argument("--tmp", type=Path, default=Path(f"/private/tmp/claude-{os.getuid()}/s"), help=argparse.SUPPRESS)
    o = a.parse_args()
    root = o.root.resolve()
    if not (root / "ParisCinema.xcodeproj").is_dir():
        sys.exit(f"{root} isn't the Sloth Cinema project: nothing done")
    f = Finder(root, o.home.resolve(), o.tmp.resolve()).find()

    if o.trash:
        allowed, bad = {str(p): s for p, s, _ in f.ask}, 0
        for t in o.trash:
            p = Path(os.path.abspath(t))
            if str(p) not in allowed:
                print(f"✗ not in the ask group, left: {p}")
                bad = 1
                continue
            to, n = o.home / ".Trash" / p.name, 2
            while os.path.lexists(to):
                to, n = o.home / ".Trash" / f"{p.stem} {n}{p.suffix}", n + 1
            shutil.move(str(p), str(to))
            print(f"In the Trash: {p} ({human(allowed[str(p)])})")
        sys.exit(bad)

    show("Safe to delete", f.safe)
    show("Ask the user", f.ask)
    show("Left alone for now", f.left, brief=True)
    if not o.apply:
        print("\nPreview only: nothing was deleted.")
        return
    freed = failed = 0
    for path, size, _ in f.safe:
        try:
            shutil.rmtree(path)
            freed += size
        except OSError as e:
            failed = 1
            print(f"✗ {path}: {e}")
    print(f"\nDeleted: {human(freed)}")
    sys.exit(failed)


if __name__ == "__main__":
    main()
