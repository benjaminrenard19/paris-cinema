#!/usr/bin/env python3
"""The people on each film's page, with their photos: data/people.json.

    python3 scripts/people.py           # look up the films not read yet (and this quarter's again), then --build
    python3 scripts/people.py --build   # only write data/people.json again from what is already read

Needs a TMDB key (see scripts/tmdb.py). Films: this year's, those since 2015, the classics showing, and the ones to
watch at home with at least HOME_VOTES IMDb votes. For each, from TMDB's credits:
  cast       the first BILLED names, then everyone well known further down (TMDB popularity, or an actor of the film of
             the day); uncredited parts and archive footage are left out
  directors
  producers  those credited as "Producer", then the well-known executive producers (all of them when there is no producer);
             TMDB lists them in no order, so the ones with a photo and the best known come first

  {"format": 1, "built", "people": [[name, portrait path without "/" and ".jpg"]], "films": {film id: [cast, directors,
   producers]}}, each a list of places in "people"
Two people with the same name are two entries, told apart by their TMDB id. What TMDB answered stays in
data/people-tmdb.jsonl (not in git), one film a line, so a run that is stopped goes on where it was.
"""
import concurrent.futures
import datetime
import json
import re
import sys

import tmdb
from casts import DATA, find, fold, load
from credits import films as every_film, read as read_credits

CACHE = DATA / "people-tmdb.jsonl"
OUT = DATA / "people.json"
HOME_VOTES = 1000
BILLED = 4         # always kept, known or not
DEPTH = 40         # names read in a cast
CAST, PRODUCERS = 15, 6  # at most on a page
KNOWN = 1.0        # TMDB popularity from which someone is well known (about 1 person in 1,000)
WORKERS = 24
PACE = 0.05        # seconds between two requests


def films():
    out = {i: f for i, f in every_film().items() if f["v"] >= HOME_VOTES}
    for i, e in read_credits().items():  # already found by its title there: not searched for again
        if i in out and not out[i].get("tm"):
            out[i]["tm"] = e.get("tm")
    return out


def read():
    """{film id: line}; the last line of a film is the one that counts."""
    out = {}
    if CACHE.exists():
        with CACHE.open(encoding="utf-8") as lines:
            for line in lines:
                try:
                    e = json.loads(line)
                except ValueError:  # the line being written when a run was stopped
                    continue
                out[e["id"]] = e
    return out


def person(c):
    return [c["id"], c["name"], (c.get("profile_path") or "").strip("/").removesuffix(".jpg"), round(c.get("popularity") or 0, 2)]


def fetch(i, f):
    tm = f.get("tm") or find(f)
    credits = (tmdb.get(f"/movie/{tm}/credits") or {}) if tm else {}
    cast, crew = {}, {"Director": {}, "Producer": {}, "Executive Producer": {}}
    for c in sorted(credits.get("cast") or [], key=lambda c: c.get("order", 999)):
        if not re.search(r"uncredited|archive|non crédité", c.get("character") or "", re.I):
            cast.setdefault(c["id"], person(c))
    for c in credits.get("crew") or []:
        if c.get("job") in crew:
            crew[c["job"]].setdefault(c["id"], person(c))
    return {"id": i, "at": str(datetime.date.today()), "tm": tm, "c": list(cast.values())[:DEPTH],
            "d": list(crew["Director"].values()), "p": list(crew["Producer"].values()), "x": list(crew["Executive Producer"].values())}


def update():
    tmdb.KEY, tmdb.PACE = tmdb.key(), PACE
    have, today = read(), datetime.date.today()
    week, recent = str(today - datetime.timedelta(days=7)), str(today - datetime.timedelta(days=90))
    todo = [(i, f) for i, f in films().items()
            if i not in have or (f["date"] >= recent and not f.get("rep") and have[i]["at"] < week)]
    # This year's, then the best known; the ones to search for by title last
    todo.sort(key=lambda x: (not x[1].get("tm"), -x[1]["v"], x[1]["date"] < str(today.year)))
    print(len(todo), "films to look up", flush=True)

    def one(x):
        try:
            return fetch(*x)
        except Exception as e:  # not written: looked up again on the next run
            print(f"{x[0]}: {e}", file=sys.stderr, flush=True)

    failed = 0
    with CACHE.open("a", encoding="utf-8") as out, concurrent.futures.ThreadPoolExecutor(WORKERS) as pool:
        for n, e in enumerate(pool.map(one, todo), 1):
            failed += e is None
            if e and (e["c"] or e["d"] or e["id"] not in have):  # an empty answer never wipes what we had
                out.write(json.dumps(e, ensure_ascii=False, separators=(",", ":")) + "\n")
            if n % 1000 == 0:
                out.flush()
                print(n, "/", len(todo), flush=True)
    print(failed, "films left for the next run", flush=True)


def build():
    have, wanted = read(), films()
    if not have:
        sys.exit("Nothing read yet: run without --build first")
    stars = {fold(a) for f in load(DATA / "guess-films.json", {"films": []})["films"] for a in f["c"]} - {""}
    people, index, out = [], {}, {}

    def places(list_):
        for pid, name, face, _ in list_:
            if pid not in index:
                index[pid] = len(people)
                people.append([name, face])
            elif face and not people[index[pid]][1]:
                people[index[pid]][1] = face
        return [index[p[0]] for p in list_]

    for i in sorted(have):
        if i not in wanted:
            continue
        e = have[i]
        cast = [p for n, p in enumerate(e["c"]) if n < BILLED or p[3] >= KNOWN or (p[2] and fold(p[1]) in stars)][:CAST]
        made = {p[0]: p for p in e["p"]}
        for p in e["x"]:
            if p[3] >= KNOWN or not e["p"]:
                made.setdefault(p[0], p)
        if cast or e["d"] or made:
            out[i] = [places(cast), places(e["d"][:4]), places(sorted(made.values(), key=lambda p: (not p[2], -p[3]))[:PRODUCERS])]
    file = {"format": 1, "built": datetime.datetime.now().strftime("%Y-%m-%dT%H:%M"), "people": people, "films": out}
    part = OUT.with_suffix(".part")  # never half a file
    part.write_text(json.dumps(file, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    part.replace(OUT)
    for n, role in enumerate(("cast", "directors", "producers")):
        used = [k for f in out.values() for k in f[n]]
        print(f"{role}: {len(used)} credits, {100 * sum(1 for k in used if people[k][1]) // max(len(used), 1)}% with a photo")
    print(len(out), "of", len(wanted), "films,", len(people), "people,", round(OUT.stat().st_size / 1e6, 1), "MB")


if __name__ == "__main__":
    if "--build" not in sys.argv:
        update()
    build()
