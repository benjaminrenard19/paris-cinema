#!/usr/bin/env python3
"""Everyone behind every film, for the app's search and people pages: data/credits.json.

    python3 scripts/credits.py           # look up the films not read yet (and this quarter's again), then --build
    python3 scripts/credits.py --build   # only write data/credits.json again from what is already read

Needs a TMDB key (see scripts/tmdb.py). For every film of the app (this year's, since 2015, to watch at home), TMDB's
whole credits: the cast (uncredited parts and archive footage left out), the directors, the producers and the studios.
data/casts.json stays apart: it only has the well-known actors, for the stats.

data/credits.json, each role with its own names, one a line in a single text, and on the same line of "f" the places of
their films in "films" (texts, not lists: the app reads them many times faster):
  {"format": 1, "built", "films": [film id], "actor": {"n": "name\\nname", "f": "3 17\\n5"}, "director", "producer", "studio"}
Two people with the same name are two entries. Directors and producers also have "w", who they are, so that one person's
roles go together and not a namesake's: names are numbered through actor, director, producer, and each line has the number
of the same person in an earlier role, or nothing. What TMDB answered stays in data/credits-tmdb.jsonl (not in git: a full
run makes it again in an hour or two), one film a line, so a run that is stopped goes on where it was.
"""
import concurrent.futures
import datetime
import json
import re
import sys

import tmdb
from casts import DATA, find, load

CACHE = DATA / "credits-tmdb.jsonl"
OUT = DATA / "credits.json"
WORKERS = 16
PACE = 0.04      # seconds between two requests: 25 a second, as another script may be reading TMDB too
ROLES = ("actor", "director", "producer", "studio")


def films():
    """{film id: {tm, date, v, and what it takes to find it by title}}"""
    home = {f["id"]: f for f in load(DATA / "home-films.json", {"films": []})["films"]}
    found, out = load(DATA / "producers.json", {}), {}
    for f in load(DATA / "history.json", {"films": []})["films"] + load(DATA / "paris-cinema.json", {"films": []})["films"]:
        out[f["id"]] = {"tm": home.get(f["id"], {}).get("tm") or found.get(f["id"], {}).get("tm"), "date": f["date"], "v": 10**9,
                        "titles": [f["title"], f.get("orig")], "dir": f.get("dir"), "rep": bool(f.get("rep")) or f.get("cat") == "R"}
    for i, f in home.items():
        if i not in out and f.get("tm"):
            out[i] = {"tm": f["tm"], "date": f"{f.get('y') or 1900}-01-01", "v": f.get("v") or 0}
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


def fetch(i, f):
    tm = f.get("tm") or find(f)
    d = (tmdb.get(f"/movie/{tm}", append_to_response="credits") or {}) if tm else {}
    credits = d.get("credits") or {}
    cast, crew = {}, {"Director": {}, "Producer": {}, "Executive Producer": {}}
    for c in sorted(credits.get("cast") or [], key=lambda c: c.get("order", 999)):
        if not re.search(r"uncredited|archive|non crédité", c.get("character") or "", re.I):
            cast.setdefault(c["id"], c["name"])
    for c in credits.get("crew") or []:
        if c.get("job") in crew:
            crew[c["job"]].setdefault(c["id"], c["name"])
    producers = {**crew["Producer"], **crew["Executive Producer"]}
    return {"id": i, "at": str(datetime.date.today()), "tm": tm, "actor": list(cast.items()), "all": 1,
            "director": list(crew["Director"].items()), "producer": list(producers.items()),
            "studio": [(c["id"], c["name"]) for c in d.get("production_companies") or []]}


def update():
    tmdb.KEY, tmdb.PACE = tmdb.key(), PACE
    have, today = read(), datetime.date.today()
    week, recent = str(today - datetime.timedelta(days=7)), str(today - datetime.timedelta(days=90))
    todo = [(i, f) for i, f in films().items()
            if i not in have or (len(have[i]["actor"]) == 40 and not have[i].get("all"))  # cut at 40 names by the first run
            or (f["date"] >= recent and not f.get("rep") and have[i]["at"] < week)]
    todo.sort(key=lambda x: -x[1]["v"])  # the best known first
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
            if e and (any(e[r] for r in ROLES) or e["id"] not in have):  # an empty answer never wipes what we had
                out.write(json.dumps(e, ensure_ascii=False, separators=(",", ":")) + "\n")
            if n % 2000 == 0:
                out.flush()
                print(n, "/", len(todo), flush=True)
    print(failed, "films left for the next run", flush=True)


def build():
    have, known = read(), films()
    if not have:
        sys.exit("Nothing read yet: run without --build first")
    ids = sorted(i for i in have if i in known)
    file = {"format": 1, "built": datetime.datetime.now().strftime("%Y-%m-%dT%H:%M"), "films": ids}
    numbers, first = {}, 0  # TMDB's person: their number in the first role they have
    for role in ROLES:
        people = {}
        for n, i in enumerate(ids):
            for pid, name in have[i][role]:
                who = people.setdefault(pid, (" ".join(name.split()), []))
                if not who[1] or who[1][-1] != n:
                    who[1].append(n)
        file[role] = {"n": "\n".join(name for name, _ in people.values()),
                      "f": "\n".join(" ".join(map(str, f)) for _, f in people.values())}
        if role in ("director", "producer"):
            file[role]["w"] = "\n".join(str(numbers.get(pid, "")) for pid in people)
        if role != "studio":  # the studios have numbers of their own
            for n, pid in enumerate(people):
                numbers.setdefault(pid, first + n)
            first += len(people)
        print(role, len(people), "names,", sum(len(f) for _, f in people.values()), "credits")
    part = OUT.with_suffix(".part")  # never half a file
    part.write_text(json.dumps(file, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    part.replace(OUT)
    print(len(ids), "of", len(known), "films,", round(OUT.stat().st_size / 1e6, 1), "MB")


if __name__ == "__main__":
    if "--build" not in sys.argv:
        update()
    build()
