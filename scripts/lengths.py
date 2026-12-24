#!/usr/bin/env python3
"""Lengths (minutes) for the cinema films AlloCiné lists without one, from the films to watch at home (data/home-films.json).

  python3 scripts/lengths.py            # only show how many would be filled
  python3 scripts/lengths.py --apply    # write them into history.json and paris-cinema.json

Never a guess: the two must have the same title and director, be the only such film (a director can remake their
own), and agree on something else: two actors, or one and years that fit, or years at most 3 apart. The others stay
without a length. scripts/history.py, build.py and nightly.py run this too, so a rebuild keeps the lengths.
"""
import datetime
import hashlib
import re
import subprocess
import sys
import unicodedata

from producers import DATA, ROOT, load, write

SHORTEST, LONGEST = 40, 400  # a short is shown in a programme, whose length is another


def fold(s):
    s = "".join(c for c in unicodedata.normalize("NFD", s or "") if not unicodedata.combining(c)).lower()
    return " ".join(re.findall(r"\w+", s))


def names(s):
    return {fold(n) for n in (s or "").split(",")} - {""}


def by_title(home):
    out = {}
    for f in home:
        for t in {fold(f.get("t")), fold(f.get("o"))} - {""}:
            out.setdefault(t, {})[f["id"]] = f
    return out


def length(f, known):
    """Minutes, or None when it isn't certain that it's the same film."""
    dirs, cast = names(f.get("dir")), names(f.get("cast"))
    same = {i: m for t in {fold(f["title"]), fold(f.get("orig"))} - {""} for i, m in known.get(t, {}).items()
            if dirs & names(m.get("d"))}
    if len(same) != 1:
        return None
    m = next(iter(same.values()))
    if not m.get("r") or not m.get("y") or not SHORTEST <= m["r"] <= LONGEST:
        return None
    both = len(cast & names(m.get("c")))
    gap = int(f["date"][:4]) - m["y"]  # from the year it was made to its release (or its return) in France
    sure = both >= 2 or both == 1 and gap >= -1 or -1 <= gap <= 3 and dirs == names(m.get("d"))
    return m["r"] if sure else None


def fill_listed(films, home=None):
    home = home if home is not None else load(DATA / "home-films.json", {"films": []})["films"]
    ids, known, n = {f["id"] for f in home if f.get("r")}, by_title(home), 0
    for f in films:
        if f.get("duration") or f["id"] in ids:  # the app already takes the length of a film with the same id
            continue
        r = length(f, known)
        if r:
            f["duration"] = r
            n += 1
    return n


def apply(dry=False):
    home = load(DATA / "home-films.json", {"films": []})["films"]
    for name in ("history.json", "paris-cinema.json"):
        d = load(DATA / name, {"films": []})
        n = fill_listed(d["films"], home)
        print(f"{name}: {n} lengths {'to fill' if dry else 'filled'}")
        if dry or not n:
            continue
        if name == "paris-cinema.json":  # the app only takes this list when its date is newer (same as build.py)
            import json
            body = {k: d[k] for k in ("format", "films", "showtimes", "cinemas", "boxoffice")}
            d["digest"] = hashlib.sha256(json.dumps(body, sort_keys=True, ensure_ascii=False).encode()).hexdigest()
            d["exportedAt"] = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
            write(ROOT / "ParisCinema" / name, d)  # the copy inside the app
        write(DATA / name, d)


if __name__ == "__main__":
    busy = subprocess.run(["pgrep", "-fl", r"python.*(producers|posters|tmdb|home|build|history|nightly|allocine)\.py"],
                          capture_output=True, text=True).stdout.strip()
    if "--apply" in sys.argv and busy:
        sys.exit("Another run is writing the same files:\n" + busy)
    apply("--apply" not in sys.argv)
