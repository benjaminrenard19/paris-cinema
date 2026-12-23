#!/usr/bin/env python3
"""Studios, with their logos, and countries of origin for the film pages: data/studios.json.

    python3 scripts/studios.py           # look up the films not read yet (and this quarter's again), then --build
    python3 scripts/studios.py --build   # only write data/studios.json again from what is already read

Needs a TMDB key (see scripts/tmdb.py). Same films as scripts/credits.py, the best known first, one request each.

  {"format": 1, "built", "studios": [[name, logo: TMDB path without "/" and ".png", or ""]], the most films first,
   "films": {film id: ["FRUS", place in "studios", ...]}}, two letters a country, the main one first
What TMDB answered stays in
data/studios-tmdb.jsonl (not in git), one film a line, so a run that is stopped goes on where it was.
"""
import collections
import concurrent.futures
import datetime
import json
import sys

import tmdb
from casts import DATA
from credits import films as every_film, read as read_credits

CACHE = DATA / "studios-tmdb.jsonl"
OUT = DATA / "studios.json"
WORKERS = 16
PACE = 0.05  # seconds between two requests, as other scripts may be reading TMDB too
COUNTRIES, STUDIOS = 6, 5  # at most on a page


def films():
    """Every film with a TMDB id, its own or the one scripts/credits.py found."""
    found, out = read_credits(), {}
    for i, f in every_film().items():
        tm = f.get("tm") or found.get(i, {}).get("tm")
        if tm:
            out[i] = {**f, "tm": tm}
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
    d = tmdb.get(f"/movie/{f['tm']}") or {}
    made = [c["iso_3166_1"] for c in d.get("production_countries") or []]
    main = [c for c in d.get("origin_country") or [] if c in made or not made]
    return {"id": i, "at": str(datetime.date.today()), "k": list(dict.fromkeys(main + made)),
            "s": [[c["id"], c["name"], c.get("logo_path") or ""] for c in d.get("production_companies") or []]}


def update():
    tmdb.KEY, tmdb.PACE = tmdb.key(), PACE
    have, today = read(), datetime.date.today()
    week, recent = str(today - datetime.timedelta(days=7)), str(today - datetime.timedelta(days=90))
    todo = [(i, f) for i, f in films().items()
            if i not in have or (f["date"] >= recent and not f.get("rep") and have[i]["at"] < week)]
    todo.sort(key=lambda x: (x[1]["v"], x[1]["date"]), reverse=True)  # out in cinemas since 2015, newest first; then the best known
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
            if e and (e["k"] or e["s"] or e["id"] not in have):  # an empty answer never wipes what we had
                out.write(json.dumps(e, ensure_ascii=False, separators=(",", ":")) + "\n")
            if n % 500 == 0:
                out.flush()
                print(n, "/", len(todo), flush=True)
    print(failed, "films left for the next run", flush=True)


def build():
    have, known = read(), films()
    if not have:
        sys.exit("Nothing read yet: run without --build first")
    lines = {i: have[i] for i in sorted(have) if i in known and (have[i]["k"] or have[i]["s"])}
    count = collections.Counter(s[0] for e in lines.values() for s in e["s"][:STUDIOS])
    latest = {s[0]: (s[1], s[2]) for e in lines.values() for s in e["s"]}
    place = {sid: n for n, (sid, _) in enumerate(count.most_common())}
    studios = [[latest[sid][0], latest[sid][1].strip("/").rsplit(".", 1)[0]] for sid in place]
    films_ = {i: ["".join(e["k"][:COUNTRIES])] + [place[s[0]] for s in e["s"][:STUDIOS]] for i, e in lines.items()}
    file = {"format": 1, "built": datetime.datetime.now().strftime("%Y-%m-%dT%H:%M"), "studios": studios, "films": films_}
    part = OUT.with_suffix(".part")  # never half a file
    part.write_text(json.dumps(file, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    part.replace(OUT)
    print(len(studios), "studios,", sum(1 for s in studios if s[1]), "with a logo,", len(films_), "of", len(known), "films,", round(OUT.stat().st_size / 1e6, 1), "MB")


if __name__ == "__main__":
    if "--build" not in sys.argv:
        update()
    build()
