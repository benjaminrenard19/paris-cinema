#!/usr/bin/env python3
"""English and original titles for data/history.json, from Wikidata (matched by AlloCiné film id).

Other film apps often show a film under its English title ("Anatomy of a Fall" for "Anatomie
d'une chute"), or its original one ("Ouistreham"). With these, a screen-recording import finds the film without asking you.

    python3 scripts/history_titles.py          # fetch titles not cached yet, then update history.json
    python3 scripts/history_titles.py --apply  # only update history.json from the cache

Titles are cached in data/history-titles.json ({"<ac>": {"aka": [...]}}), so
scripts/history.py keeps them when it rebuilds history.json. A title equal to the French one is left out.
"""
import json
import pathlib
import sys
import time
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
HISTORY = ROOT / "data" / "history.json"
CACHE = ROOT / "data" / "history-titles.json"
SPARQL = "https://query.wikidata.org/sparql"


def fetch(acs):
    vals = " ".join(f'"{a}"' for a in acs)
    # The English label, and the title in the film's own language (P1476).
    q = f"""SELECT ?ac ?t WHERE {{ VALUES ?ac {{ {vals} }} ?f wdt:P1265 ?ac .
      {{ ?f rdfs:label ?t FILTER(lang(?t) = "en") }} UNION {{ ?f wdt:P1476 ?t }} }}"""
    req = urllib.request.Request(SPARQL, data=urllib.parse.urlencode({"query": q, "format": "json"}).encode(),
                                 headers={"User-Agent": "paris-cinema-titles/1.0"})
    for attempt in range(3):
        try:
            with urllib.request.urlopen(req, timeout=90) as r:
                return json.load(r)["results"]["bindings"]
        except Exception as e:  # Wikidata is busy now and then
            print(f"retry: {e}", file=sys.stderr)
            time.sleep(5 * (attempt + 1))
    return None


def update_cache(films):
    cache = json.loads(CACHE.read_text(encoding="utf-8")) if CACHE.exists() else {}
    todo = sorted({str(f["ac"]) for f in films if f.get("ac")} - set(cache))
    for i in range(0, len(todo), 400):
        chunk = todo[i:i + 400]
        rows = fetch(chunk)
        if rows is None:
            continue
        got = {a: {} for a in chunk}    # an id without titles is cached too, so it isn't asked again
        for b in rows:
            got[b["ac"]["value"]].setdefault("aka", []).append(b["t"]["value"])
        cache.update(got)
        print(f"{min(i + 400, len(todo))}/{len(todo)}", flush=True)
        time.sleep(1)
    CACHE.write_text(json.dumps(cache, ensure_ascii=False, separators=(",", ":"), sort_keys=True), encoding="utf-8")
    return cache


def fold(s):
    return "".join(c for c in s.lower() if c.isalnum())


def apply(films, cache):
    """Adds "aka", the English and original titles that differ from the French one, to each film.
    Returns how many got one."""
    n = 0
    for f in films:
        f.pop("aka", None)
        known, aka = {fold(f["title"]), fold(f.get("orig") or "")}, []
        for t in cache.get(str(f.get("ac")), {}).get("aka", []):
            if fold(t) and fold(t) not in known:
                known.add(fold(t))
                aka.append(t)
        if aka:
            f["aka"] = aka
            n += 1
    return n


def main():
    data = json.loads(HISTORY.read_text(encoding="utf-8"))
    films = data["films"]
    if "--apply" in sys.argv:
        cache = json.loads(CACHE.read_text(encoding="utf-8")) if CACHE.exists() else {}
    else:
        cache = update_cache(films)
    n = apply(films, cache)
    HISTORY.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"{n} of {len(films)} films with other titles in {HISTORY.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
