#!/usr/bin/env python3
"""Who plays in each film, beyond the two or three names of the listings: data/casts.json, for the stats.

  python3 scripts/casts.py            # only new films, and the recent ones again (casts fill up around a release)
  python3 scripts/casts.py --build    # only rewrite the lists from what was already fetched

Needs a TMDB key (see scripts/tmdb.py). Films: this year's, those since 2015 and the classics showing, plus the
best-known films to watch at home. For each, TMDB's credits: the first BILLED names, and further down everyone the
film of the day counts as well known (data/guess-films.json). Uncredited parts and archive footage are left out.
People are told apart by their TMDB id: a namesake of a well-known actor never gets their films or their face.

data/casts.json (and the copy built into the app, ParisCinema/casts.json):
  {"format": 1, "built", "people": [[name, portrait path without "/" and ".jpg"]], "films": {film id: [people index]}}
What TMDB answered stays in data/casts-tmdb.json (not in git: a full run makes it again in about 15 minutes).
"""
import collections
import datetime
import json
import re
import sys
import unicodedata

import tmdb
from allocine import ROOT

DATA = ROOT / "data"
CACHE = DATA / "casts-tmdb.json"  # {film id: {"at": day fetched, "c": [[TMDB person id, name, portrait]]}}
BILLED = 4        # always kept, known or not
DEPTH = 30        # further down the credits, even a star is only passing by
WORKERS = 24      # TMDB answers slowly; tmdb.get keeps them all under 25 requests a second
HOME_VOTES = 50_000  # films only known from the home catalogue: with at least this many IMDb votes


def load(path, default):
    return json.loads(path.read_text(encoding="utf-8")) if path.exists() else default


def save(cache):
    part = CACHE.with_suffix(".part")  # never half a file, even when stopped midway
    part.write_text(json.dumps(cache, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    part.replace(CACHE)


def fold(s):
    flat = unicodedata.normalize("NFKD", s or "").encode("ascii", "ignore").decode().lower()
    return re.sub(r"[^a-z0-9]+", " ", flat).strip()


def films():
    """{film id: {title, orig, year, dir, tm, date}}"""
    home = {f["id"]: f for f in load(DATA / "home-films.json", {"films": []})["films"]}
    out = {}
    for f in load(DATA / "history.json", {"films": []})["films"] + load(DATA / "paris-cinema.json", {"films": []})["films"]:
        out[f["id"]] = {"titles": [f["title"], f.get("orig")], "year": int(f["date"][:4]), "dir": f.get("dir"),
                        "tm": home.get(f["id"], {}).get("tm"), "date": f["date"], "rep": bool(f.get("rep")) or f.get("cat") == "R"}
    for i, f in home.items():
        if i not in out and f.get("tm") and (f.get("v") or 0) >= HOME_VOTES:
            out[i] = {"tm": f["tm"], "date": f"{f.get('y') or 1900}-01-01"}
    return out


def find(f):
    """The TMDB id of a film the home catalogue doesn't have: the same director, and the same title or, as titles
    are worded differently here and there, a release within six weeks."""
    directors = {fold(d) for d in re.split(r"[,/]", f["dir"] or "")} - {""}
    if not directors:
        return None
    titles = [t for t in f["titles"] if t and not t.isdigit()]
    day, near = datetime.date.fromisoformat(f["date"]), []
    for t in dict.fromkeys(titles + [re.split(r"\s[–-]\s|\s?:", t)[0] for t in titles]):
        for h in (tmdb.get("/search/movie", query=t, language="fr-FR") or {}).get("results", [])[:5]:
            out = h.get("release_date") or ""
            gap = abs((datetime.date.fromisoformat(out) - day).days) if len(out) == 10 else 9999
            same = fold(t) != "" and t in titles and fold(t) in (fold(h["title"]), fold(h["original_title"]))
            if not (same and (f["rep"] or gap <= 800)) and gap > 42:
                continue
            crew = (tmdb.get(f"/movie/{h['id']}/credits") or {}).get("crew", [])
            if directors & {fold(c["name"]) for c in crew if c.get("job") == "Director"}:
                if same:
                    return h["id"]
                near.append((gap, h["id"]))
    return min(near)[1] if near else None


def fetch(f):
    i = f.get("tm") or find(f)
    cast = (tmdb.get(f"/movie/{i}/credits") or {}).get("cast", []) if i else []
    out = {}
    for c in sorted(cast, key=lambda c: c.get("order", 999)):
        if not re.search(r"uncredited|archive|non crédité", c.get("character") or "", re.I):
            out.setdefault(c["id"], [c["id"], c["name"], (c.get("profile_path") or "").strip("/").removesuffix(".jpg")])
    return list(out.values())[:DEPTH]


def update():
    tmdb.KEY = tmdb.key()
    cache, today = load(CACHE, {}), datetime.date.today()
    week, recent = str(today - datetime.timedelta(days=7)), str(today - datetime.timedelta(days=90))
    todo = [(i, f) for i, f in films().items()
            if i not in cache or (f["date"] >= recent and not f.get("rep") and cache[i]["at"] < week)]
    # This year's first, the ones to search for by title last
    todo.sort(key=lambda x: (x[1]["date"] < str(today.year), not x[1].get("tm")))
    print(len(todo), "films to look up", flush=True)
    with tmdb.concurrent.futures.ThreadPoolExecutor(WORKERS) as pool:
        for n, ((i, _), cast) in enumerate(zip(todo, pool.map(lambda x: fetch(x[1]), todo)), 1):
            if cast or not cache.get(i, {}).get("c"):  # an empty answer never wipes a cast we had
                cache[i] = {"at": str(today), "c": cast}
            if n % 500 == 0:
                save(cache)
                print(n, "/", len(todo), flush=True)
    save(cache)


def build():
    cache = load(CACHE, {})
    if not cache:
        sys.exit("Nothing fetched yet: run without --build first")
    known = {fold(a): a for f in load(DATA / "guess-films.json", {"films": []})["films"] for a in f["c"]}
    known.pop("", None)
    # Two people with a well-known name: the one with the most films here is the actor we mean
    seen = collections.defaultdict(collections.Counter)
    for e in cache.values():
        for pid, name, _ in e["c"]:
            if fold(name) in known:
                seen[fold(name)][pid] += 1
    star = {n: c.most_common(1)[0][0] for n, c in seen.items()}
    people, index, out = [], {}, {}
    for i in sorted(cache):
        ids = []
        for n, (pid, name, face) in enumerate(cache[i]["c"]):
            k = fold(name)
            if (k in star and star[k] != pid) or (k not in star and n >= BILLED):
                continue
            if pid not in index:
                index[pid] = len(people)
                people.append([known.get(k, name), face])
            ids.append(index[pid])
        if ids:
            out[i] = ids
    file = {"format": 1, "built": datetime.datetime.now().strftime("%Y-%m-%dT%H:%M"), "people": people, "films": out}
    for path in (DATA / "casts.json", ROOT / "ParisCinema" / "casts.json"):
        path.write_text(json.dumps(file, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(len(out), "films,", len(people), "actors,", sum(1 for p in people if p[1]), "with a portrait")


if __name__ == "__main__":
    if "--build" not in sys.argv:
        update()
    build()
