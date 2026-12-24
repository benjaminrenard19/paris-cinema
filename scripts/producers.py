#!/usr/bin/env python3
"""Producers and studios for the films whose usual source has none, into data/producers.json.

  python3 scripts/producers.py            # look up the films still without any, then --apply
  python3 scripts/producers.py --fetch    # only look them up (--no-allocine: without AlloCiné, whose films wait)
  python3 scripts/producers.py --apply    # only write them into home-films.json, history.json and paris-cinema.json

Production companies when a source lists some, else the people credited as producers:
- TMDB (needs a key, see scripts/tmdb.py), by TMDB id, or by title and director (scripts/casts.py);
- Wikidata, by IMDb, TMDB or AlloCiné id, whatever the language of the company's name;
- AlloCiné's casting pages, by AlloCiné id: this year's films, and older ones the first two don't have.

A classic shown again takes what the all-time list has for the same AlloCiné film, and an opera, ballet or play filmed in
a house named at the end of its title takes that house (HOUSES).

On 2026-12-24, for the 7,400 films still without any, data/producers.json was also filled once from: the film's Wikipedia page
(production companies or producers of its infobox, ten languages), found through Wikidata by id, or by director, title and year;
IMDb's files by director, title and year, then TMDB by the IMDb id this gave; AniList for Japanese animation.

data/producers.json: {key: {"at": day looked up, "s": "Name, Name", "pp": 1 when they are people, not companies,
                               "tm": TMDB id when it was found by title and director}}
The key is "tm<TMDB id>" for the films to watch at home, the film's id for the others. No "s": nothing found, looked up
again after RETRY days.
data/producers-imdb.json: {IMDb id: "Name, Name"}, producers from IMDb's own credits files (datasets.imdbws.com, for
personal and non-commercial use, read once on 2026-12-23), for films the sources above have nothing for. scripts/home.py, history.py and build.py use it for the films they have nothing for.
"""
import datetime
import hashlib
import json
import re
import sys
import threading
import time
import urllib.parse
import urllib.request

import tmdb
from allocine import PAUSE, ROOT, get, production

DATA = ROOT / "data"
OUT = DATA / "producers.json"
NEXT = DATA / "history-next.json"  # the all-time list while scripts/nightly.py prepares it (not in git)
IMDB = DATA / "producers-imdb.json"
RETRY = 60
HOUSES = (  # "Lohengrin (Metropolitan Opera)", "Raymonda (Bolchoï-Pathé Live)"; not the distributors (Pathé Live, FRA Cinéma...)
    (r"metropolitan op|\bmet\b ?-", "The Metropolitan Opera"),
    (r"royal opera|royal ballet", "Royal Opera House"),
    (r"op[ée]ra (national )?de paris", "Opéra National de Paris"),
    (r"bolcho[iï]", "Bolshoi Theatre"),
    (r"com[ée]die-fran[cç]aise", "Comédie-Française"))
WORKERS = 24  # tmdb.get keeps them all under 25 requests a second
_lock = threading.Lock()


def load(path, default):
    return json.loads(path.read_text(encoding="utf-8")) if path.exists() else default


def write(path, data, **kw):
    part = path.with_name(path.name + ".part")  # never half a file
    part.write_text(json.dumps(data, ensure_ascii=False, **(kw or {"separators": (",", ":")})), encoding="utf-8")
    part.replace(path)


def save(found):
    with _lock:
        write(OUT, dict(sorted(found.items())), indent=0)


def entry(companies, people):
    names = list(dict.fromkeys(n.strip() for n in (companies or people) if n and n.strip()))[:3]
    if not names:
        return {}
    return {"s": ", ".join(names)} if companies else {"s": ", ".join(names), "pp": 1}


def better(new, old):
    """Companies beat people, anything beats nothing."""
    return bool(new.get("s")) and (not old.get("s") or (old.get("pp") and not new.get("pp")))


def titles(*names):
    """"Star Wars : Episode IV (La Guerre des étoiles)" is also "La Guerre des étoiles"."""
    out = [t for t in names if t]
    for t in list(out):
        out += [p.strip() for p in re.findall(r"\(([^()]{4,})\)", t)] + [re.sub(r"\s*\([^()]*\)", "", t).strip()]
    return list(dict.fromkeys(t for t in out if t))


def house(title):
    m = re.search(r"\(([^()]*)\)\s*$", title or "")
    return next((name for words, name in HOUSES if m and re.search(words, m.group(1), re.I)), None)


def missing():
    """{key: {tm, i, ac, now, film}} of every film without producers."""
    home = load(DATA / "home-films.json", {"films": []})["films"]
    by_id, out = {f["id"]: f for f in home}, {}
    for f in home:
        if f.get("tm") and (not f.get("pr") or f.get("pp")):
            out[f"tm{f['tm']}"] = {"tm": f["tm"], "i": f.get("i")}
    for name, now in (("paris-cinema.json", True), ("history.json", False)):
        path = NEXT if name == "history.json" and NEXT.exists() else DATA / name
        for f in load(path, {"films": []})["films"]:
            h = by_id.get(f["id"], {})
            if f.get("prod") or (h.get("pr") and not h.get("pp")) or f["id"] in out:
                continue
            out[f["id"]] = {"tm": h.get("tm"), "i": h.get("i"), "ac": f.get("ac"), "now": now, "film": {
                "titles": titles(f["title"], f.get("orig")), "dir": f.get("dir"), "date": f["date"],
                "rep": bool(f.get("rep")) or f.get("cat") == "R"}}
    return out


def from_tmdb(f):
    i = f.get("tm")
    if not i:
        from casts import find
        i = find(f["film"])
    d = (tmdb.get(f"/movie/{i}", append_to_response="credits") or {}) if i else {}
    crew = (d.get("credits") or {}).get("crew") or []
    people = lambda job: [c["name"] for c in crew if c.get("job") == job]
    e = entry([c["name"] for c in d.get("production_companies") or []], people("Producer") or people("Executive Producer"))
    if i and not f.get("tm"):
        e["tm"] = i  # found by title and director: the same film in the home catalogue, whatever its title there
    return e


def wikidata(films, put):
    """By IMDb id, else by TMDB id, else by AlloCiné id."""
    for prop, field in (("P345", "i"), ("P4947", "tm"), ("P1265", "ac")):
        ids = {}
        for k, f in films.items():
            if f.get(field) and not (field != "i" and f.get("i") or field == "ac" and f.get("tm")):
                ids.setdefault(str(f[field]), []).append(k)
        todo = list(ids)
        for n in range(0, len(todo), 250):
            q = """SELECT ?id ?role ?n WHERE { VALUES ?id { %s } ?film wdt:%s ?id .
 { ?film wdt:P272 ?x . BIND("c" AS ?role) } UNION { ?film wdt:P162 ?x . BIND("p" AS ?role) }
 OPTIONAL { ?x rdfs:label ?en FILTER(LANG(?en) = "en") } OPTIONAL { ?x rdfs:label ?mul FILTER(LANG(?mul) = "mul") }
 OPTIONAL { ?x rdfs:label ?fr FILTER(LANG(?fr) = "fr") } BIND(COALESCE(?en, ?mul, ?fr) AS ?n) FILTER(BOUND(?n)) }""" % (
                " ".join(f'"{i}"' for i in todo[n:n + 250]), prop)
            for attempt in range(4):
                try:
                    req = urllib.request.Request("https://query.wikidata.org/sparql",
                                                 data=urllib.parse.urlencode({"query": q, "format": "json"}).encode(),
                                                 headers={"User-Agent": "SlothCinema/1.0 (film app data script)"})
                    rows = json.load(urllib.request.urlopen(req, timeout=90))["results"]["bindings"]
                    break
                except Exception as e:
                    print(f"  Wikidata retry ({e})", file=sys.stderr, flush=True)
                    time.sleep(20 * (attempt + 1))
            else:
                print("  Wikidata unreachable: the rest comes on the next run", file=sys.stderr, flush=True)
                return
            names = {}
            for r in rows:
                names.setdefault(r["id"]["value"], {"c": [], "p": []})[r["role"]["value"]].append(r["n"]["value"])
            for i, v in names.items():
                for k in ids[i]:
                    put(k, entry(v["c"], v["p"]))
            time.sleep(1)
    print("Wikidata: done", flush=True)


def allocine(films, put):
    """The keys of the films it couldn't read, to look up again next time."""
    done, unread, row = 0, set(), 0
    for n, (k, f) in enumerate(films, 1):
        if row >= 2:  # AlloCiné refuses or is down: don't insist
            unread.add(k)
            continue
        try:
            s = production(get(f"https://www.allocine.fr/film/fichefilm-{f['ac']}/casting/"))
            row = 0
        except Exception as ex:
            print(f"{k}: {ex}", file=sys.stderr, flush=True)
            s, row = None, row + 1
            unread.add(k)
        if s:
            put(k, {"s": s})
            done += 1
        if n % 100 == 0:
            print(f"AlloCiné: {n} / {len(films)}, {done} found", flush=True)
        time.sleep(PAUSE)
    print(f"AlloCiné: {done} of {len(films)} found, {len(unread)} not read", flush=True)
    return unread


def fetch(most=None):
    """Looks up what is missing, at most `most` films on AlloCiné. Returns how many are left for next time."""
    tmdb.KEY = tmdb.key()
    found, today = load(OUT, {}), datetime.date.today()
    old = str(today - datetime.timedelta(days=RETRY))
    todo = {k: f for k, f in missing().items() if k not in found or (not found[k].get("s") and found[k]["at"] < old)}
    print(len(todo), "films to look up", flush=True)

    def put(k, e):
        with _lock:
            was = found.get(k, {})
            if not was or better(e, was):
                found[k] = {"at": str(today), **e}
            if e.get("tm") or was.get("tm"):
                found[k]["tm"] = e.get("tm") or was["tm"]

    now = [(k, f) for k, f in todo.items() if f.get("now") and f.get("ac")]
    failed = set()
    side = [threading.Thread(target=wikidata, args=(todo, put)),
            threading.Thread(target=lambda: failed.update(allocine(now, put)))]
    for t in side:
        t.start()

    def one(k):
        try:
            return k, from_tmdb(todo[k])
        except Exception as ex:
            print(f"{k}: {ex}", file=sys.stderr, flush=True)
            return k, None  # not looked up: next run

    with tmdb.concurrent.futures.ThreadPoolExecutor(WORKERS) as pool:
        for n, (k, e) in enumerate(pool.map(one, todo), 1):
            if e is None:
                failed.add(k)
            else:
                put(k, e)
            if n % 1000 == 0:
                save(found)
                print(f"TMDB: {n} / {len(todo)}, {sum(1 for x in found.values() if x.get('s'))} found so far", flush=True)
    for t in side:
        t.join()
    save(found)
    left = [(k, f) for k, f in todo.items() if f.get("ac") and not f.get("now") and not found.get(k, {}).get("s")]
    if most is not None:
        failed |= {k for k, _ in left[most:]}
        left = left[:most]
    for n in range(0, len(left), 100):  # saved as it goes: a few seconds a film
        unread = allocine(left[n:n + 100], put)
        failed |= unread
        save(found)
        if unread and unread == {k for k, _ in left[n:n + 100]} or len(unread) > 50:
            failed |= {k for k, _ in left[n + 100:]}
            break
    for k in failed:
        if not found.get(k, {}).get("s"):
            found.pop(k, None)
    save(found)
    return sum(1 for k in failed if k not in found)


def fill_home(films, found=None):
    found, imdb, n = load(OUT, {}) if found is None else found, load(IMDB, {}), 0
    for f in films:
        e = found.get(f"tm{f.get('tm')}", {})
        if not e.get("s") and not f.get("pr") and imdb.get(f.get("i")):
            e = {"s": imdb[f["i"]], "pp": 1}
        if (f.get("pr"), f.get("pp")) == (e.get("s"), e.get("pp")):
            continue
        if e.get("s") and (not f.get("pr") or f.get("pp")):
            f.pop("pp", None)
            f["pr"] = e["s"]
            if e.get("pp"):
                f["pp"] = 1
            n += 1
    return n


def fill_listed(films, found=None, home=None, older=()):
    """This year's films and the older ones: what the home catalogue has for the same film, else data/producers.json,
    else the all-time list (`older`) for the same AlloCiné film, else the opera house or theatre in its title."""
    found, n = load(OUT, {}) if found is None else found, 0
    if home is None:
        home = load(DATA / "home-films.json", {"films": []})["films"]
    by_id = {f["id"]: f for f in home if f.get("pr")}
    by_ac = {f["ac"]: f["prod"] for f in older if f.get("ac") and f.get("prod")}
    for f in films:
        if f.get("prod"):
            continue
        h, e = by_id.get(f["id"], {}), found.get(f["id"], {})
        s = e.get("s") if e.get("s") and (not h or h.get("pp")) else h.get("pr")
        s = s or by_ac.get(f.get("ac")) or house(f.get("title"))
        if s:
            f["prod"] = s
            n += 1
    return n


def apply():
    found = load(OUT, {})
    path = DATA / "home-films.json"
    d = load(path, {"films": []})
    n = fill_home(d["films"], found)
    write(path, d)
    print(f"home-films.json: {n} filled, {sum(1 for f in d['films'] if not f.get('pr'))} of {len(d['films'])} still without")
    path = DATA / "history.json"
    h = load(path, {"films": []})
    n = fill_listed(h["films"], found, d["films"])
    write(path, h)
    print(f"history.json: {n} filled, {sum(1 for f in h['films'] if not f.get('prod'))} of {len(h['films'])} still without")
    path = DATA / "paris-cinema.json"  # in place: a rebuild would bring in whatever else is unfinished in data/
    y = load(path, {"films": []})
    n = fill_listed(y["films"], found, d["films"], h["films"])
    if n:  # the app only takes this list when its date is newer (same as build.py)
        body = {k: y[k] for k in ("format", "films", "showtimes", "cinemas", "boxoffice")}
        y["digest"] = hashlib.sha256(json.dumps(body, sort_keys=True, ensure_ascii=False).encode()).hexdigest()
        y["exportedAt"] = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        write(path, y)
        write(ROOT / "ParisCinema" / "paris-cinema.json", y)  # the copy inside the app
    print(f"paris-cinema.json: {n} filled, {sum(1 for f in y['films'] if not f.get('prod'))} of {len(y['films'])} still without")


if __name__ == "__main__":
    if "--apply" not in sys.argv:
        n = fetch(0 if "--no-allocine" in sys.argv else None)
        print(f"{n} films left for next time", flush=True)
    if "--fetch" not in sys.argv:
        apply()
