#!/usr/bin/env python3
"""Every night at 3: the list of older films becomes, then stays, an all-time one, with its producers and studios.

  python3 scripts/nightly.py           # the whole run
  python3 scripts/nightly.py --check   # only check the files

1. AlloCiné's weekly release pages, FIRST to 2014, those not read yet (data/history-weeks/, not in git).
2. Once every week is read, the all-time list is prepared in data/history-next.json (not in git).
3. Producers and studios for every film without any (scripts/producers.py), at most ALLOCINE film pages a night.
4. Only when nothing is left to look up: data/history.json is replaced, and every list filled in and checked.
Until then the lists the app downloads don't change. Last line: PUBLISHED, or WAITING and why.
"""
import datetime
import json
import subprocess
import sys

import history
import lengths
import producers
from producers import DATA, NEXT, load, write

FIRST = 1930
ALLOCINE = 4000
LISTS = (("home-films.json", "pr"), ("history.json", "prod"), ("paris-cinema.json", "prod"))


def busy():
    """Another run writing the same files."""
    out = subprocess.run(["pgrep", "-fl", r"python.*(producers|posters|tmdb|home|build|history|add_old)\.py"], capture_output=True, text=True)
    return out.stdout.strip()


def read_weeks():
    history.WEEKS.mkdir(parents=True, exist_ok=True)
    weeks = [w for w in history.wednesdays(list(range(FIRST, 2015)))]
    todo = [w for w in weeks if not (history.WEEKS / f"{w}.json").exists()]
    terms, row = history.english_terms(), 0
    for n, w in enumerate(todo, 1):
        try:
            films = history.fetch_week(w, terms)
            row = 0
        except Exception as e:
            print(f"{w}: {e}", file=sys.stderr, flush=True)
            row += 1
            if row >= 2:  # refused or down: the rest comes the next night
                break
            continue
        write(history.WEEKS / f"{w}.json", films)
        if n % 100 == 0:
            print(f"weeks: {n} / {len(todo)}", flush=True)
    return weeks, [w for w in weeks if not (history.WEEKS / f"{w}.json").exists()]


def same_films(films, listed, home, found):
    """Of the films about to join the list (not in `listed`), those the home catalogue has under another title
    (TMDB tells) take its id, or go when that film is already there."""
    by_tm, ids, out = {f["tm"]: f["id"] for f in home if f.get("tm")}, {f["id"] for f in films}, []
    for f in films:
        i = by_tm.get(found.get(f["id"], {}).get("tm"))
        if f["id"] not in listed and i and i != f["id"]:
            if i in ids:
                continue
            ids.add(i)
            f = {**f, "id": i}
        out.append(f)
    return out


def check(before=None):
    """Nothing lost, nothing twice. `before`: {file: {ids}} of the lists before this run."""
    wrong = []
    for name, key in LISTS:
        films = load(DATA / name, {"films": []})["films"]
        ids = {f["id"] for f in films}
        if len(ids) != len(films):
            wrong.append(f"{name}: {len(films) - len(ids)} ids twice")
        lost = (before or {}).get(name, set()) - ids
        if lost:
            wrong.append(f"{name}: {len(lost)} films lost, like {sorted(lost)[0]}")
        if not films or any(not f.get("t", f.get("title")) for f in films):
            wrong.append(f"{name}: empty, or films without a title")
        print(f"{name}: {len(films)} films, {sum(1 for f in films if f.get(key))} with producers or studios")
    return wrong


def main():
    if "--check" in sys.argv:
        wrong = check()
        sys.exit("\n".join(wrong) if wrong else 0)
    if busy():
        print("WAITING: another run is writing the same files:\n" + busy())
        return
    weeks, left = read_weeks()
    if left:
        print(f"WAITING: {len(left)} of {len(weeks)} weeks still to read")
        return
    before = {name: {f["id"] for f in load(DATA / name, {"films": []})["films"]} for name, _ in LISTS}
    now = load(DATA / "history.json", {"films": []})
    home = load(DATA / "home-films.json", {"films": []})["films"]
    films = history.all_time(now["films"], [load(history.WEEKS / f"{w}.json", []) for w in weeks], home)
    if len(films) > len(now["films"]):
        write(NEXT, {**now, "updatedAt": datetime.date.today().isoformat(), "films": films})
        print(f"all-time list: {len(films)} films, {len(films) - len(now['films'])} new", flush=True)
    todo = producers.fetch(ALLOCINE)
    if todo:
        print(f"WAITING: {todo} films still to look up")
        return
    if busy():
        print("WAITING: another run started writing the same files")
        return
    if NEXT.exists():
        d = load(NEXT, {})
        d["films"] = same_films(d["films"], before["history.json"], home, load(producers.OUT, {}))
        write(DATA / "history.json", d)
        NEXT.unlink()
    producers.apply()
    lengths.apply()
    wrong = check(before)
    print("WRONG, don't commit:\n" + "\n".join(wrong) if wrong else "PUBLISHED")


if __name__ == "__main__":
    main()
