#!/usr/bin/env python3
"""Films to watch at home: every film from 1980 to now known in France, with the French platforms
that have it this week, from JustWatch's public catalogue, into data/home-films.json.

    python3 scripts/home.py              # newest year first, back to 1980; skips years fetched less than 6 days ago
    python3 scripts/home.py 2026 2025    # only those years (fetched again even if recent)
    python3 scripts/home.py --assemble   # only rebuild data/home-films.json from the years already fetched

Each year is read in JustWatch's popularity order (blockbusters first), 100 films a request. JustWatch
stops a list at 1,900 films, so a year with more is read genre by genre (drama, then comedy without
drama, and so on, then films with none of those genres): the parts never overlap and add up to the year.

Years are kept in data/home-years/<year>.json, so a run can stop and go on later, and run again every
week to see where each film is now. data/home-films.json is what the app downloads:

    {"format": 1, "updatedAt", "packages": {code: [name, icon]}, "films": [film, ...]}
    film: {"id", "jw", "t" title, "o" original title, "y" year, "r" minutes, "g" genres, "d" director,
           "i" IMDb id, "v" IMDb votes, "s" IMDb score, "p" poster id (images.justwatch.com/poster/<p>/s332),
           "pu" poster address and "ps" picture from the film on TMDB when neither has a poster (scripts/posters.py),
           "px" 1 when the poster comes from there, "u" JustWatch page, "w" platforms with it in a subscription ["nfx", "dnp"], "f" free ones,
           "rb" 1 when it can be rented or bought, "c" cast (3 names), "pr" producers (Wikidata),
           "pp" 1 when "pr" is people and not companies (scripts/producers.py),
           "sy" / "syf" synopsis in English / French (data/home-synopses.json), "n" {code: day it arrived on that subscription or
           free platform, when it came after the first run}, "b" true for a blockbuster}

Films are in order: newest year first, the most-watched (IMDb votes) first inside a year. "id" is the
app's id when the film is already in data/history.json or this year's weeks (same title and year),
else "jw<JustWatch id>". data/home-changes.json lists, for the last run, the films that arrived on a
subscription or free platform and the ones that left it.
"""
import datetime
import difflib
import json
import pathlib
import re
import sys
import time
import unicodedata
import urllib.error
import urllib.parse
import urllib.request

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from allocine import ROOT, slug  # noqa: E402

YEARS = ROOT / "data" / "home-years"
OUT = ROOT / "data" / "home-films.json"
CHANGES = ROOT / "data" / "home-changes.json"
WIKIDATA = ROOT / "data" / "home-wikidata.json"     # {IMDb id: [production companies]}, kept between runs
SYNOPSES = ROOT / "data" / "home-synopses.json"     # {film id: {"en", "fr"}}: written in our own words, never copied
TODO = ROOT / "data" / "home-synopses-todo.json"    # the next films to write one for, best known first
FIRST_YEAR = 1980
JW = "https://apis.justwatch.com/graphql"
CAP = 1900
PAUSE = 1.5  # seconds between requests: JustWatch answers 403 to a fast burst
GENRES = ["drm", "cmy", "doc", "hrr", "trl", "act", "ani", "rma", "crm", "scf", "fnt", "fml", "msc", "hst",
          "war", "wsn", "spt", "rly", "eur"]
KINDS = {"FLATRATE": "s", "FREE": "f", "ADS": "f", "RENT": "r", "BUY": "b"}  # rent and buy: only "rb"
BLOCKBUSTER_VOTES = 150_000

QUERY = """query P($y:Int!,$after:String,$g:[String!],$x:[String!]){
 popularTitles(country: FR, first: 100, after: $after, sortBy: POPULAR,
  filter: {objectTypes: [MOVIE], releaseYear: {min: $y, max: $y}, genres: $g, excludeGenres: $x}) {
  totalCount pageInfo { hasNextPage endCursor }
  edges { node { objectId
   content(country: FR, language: "fr") { title originalTitle originalReleaseYear runtime fullPath posterUrl
    genres { shortName } credits(role: DIRECTOR) { name } cast: credits(role: ACTOR) { name } externalIds { imdbId } scoring { imdbScore imdbVotes } }
   offers(country: FR, platform: WEB) { monetizationType package { shortName clearName icon } } } } } }"""


def ask(variables, tries=5):
    body = json.dumps({"query": QUERY, "variables": variables}).encode()
    for attempt in range(tries):
        try:
            req = urllib.request.Request(JW, data=body, headers={"Content-Type": "application/json",
                                                                 "User-Agent": "Mozilla/5.0 (Sloth Cinema)"})
            j = json.load(urllib.request.urlopen(req, timeout=60))
            if j.get("errors"):
                raise RuntimeError(j["errors"][0].get("message"))
            return j["data"]["popularTitles"]
        except (urllib.error.URLError, TimeoutError, RuntimeError, ValueError) as e:
            if attempt == tries - 1:
                raise
            # 403/429: too many requests, JustWatch wants a real break
            busy = isinstance(e, urllib.error.HTTPError) and e.code in (403, 429)
            time.sleep((90 if busy else 5) * (attempt + 1))
            print(f"  retry ({e})", file=sys.stderr)


def film(node, packages):
    c = node.get("content") or {}
    sub, free, rb = [], [], False
    for o in node.get("offers") or []:
        kind = KINDS.get(o.get("monetizationType"))
        pkg = o.get("package") or {}
        code = pkg.get("shortName")
        if not kind or not code:
            continue
        if kind in "rb":
            rb = True
            continue
        into = sub if kind == "s" else free
        if code in into:
            continue
        into.append(code)
        if code not in packages:
            packages[code] = [(pkg.get("clearName") or code).strip(), pkg.get("icon")]
    poster = re.search(r"/poster/(\d+)/", c.get("posterUrl") or "")
    score = c.get("scoring") or {}
    f = {
        "jw": node["objectId"], "t": c.get("title"), "o": c.get("originalTitle"),
        "y": c.get("originalReleaseYear"), "r": c.get("runtime") or None,
        "g": [g["shortName"] for g in c.get("genres") or []] or None,
        "d": ", ".join(d["name"] for d in (c.get("credits") or [])[:2]) or None,
        "c": ", ".join(a["name"] for a in (c.get("cast") or [])[:3]) or None,
        "i": (c.get("externalIds") or {}).get("imdbId"),
        "v": int(score["imdbVotes"]) if score.get("imdbVotes") else None,
        "s": score.get("imdbScore"),
        "p": int(poster.group(1)) if poster else None, "u": c.get("fullPath"), "w": sub, "f": free,
        "rb": 1 if rb else None,
    }
    if f["o"] == f["t"]:
        f["o"] = None
    return {k: v for k, v in f.items() if v not in (None, "", [])}


def read_list(year, packages, g=None, x=None, count_only=False):
    films, after, total = [], None, None
    while True:
        page = ask({"y": year, "after": after, "g": g, "x": x})
        if total is None:  # later pages say 0
            total = page["totalCount"]
            if count_only and total >= CAP:
                return [], total
        films += [film(e["node"], packages) for e in page["edges"] if e.get("node")]
        if not page["pageInfo"]["hasNextPage"] or not page["edges"]:
            return films, total
        after = page["pageInfo"]["endCursor"]
        time.sleep(PAUSE)


def fetch_year(year):
    packages = {}
    films, total = read_list(year, packages, count_only=True)
    if total >= CAP:  # read again in parts that never overlap: one genre at a time, minus the ones before
        films, done = [], set()
        for i, g in enumerate(GENRES + [None]):
            part, n = read_list(year, packages, g=[g] if g else None, x=GENRES[:i] or None)
            if n >= CAP:
                print(f"  {year} {g}: {n} films, only the first {CAP} read", file=sys.stderr)
            time.sleep(PAUSE)
            films += [f for f in part if f["jw"] not in done]
            done |= {f["jw"] for f in part}
    return {"year": year, "fetchedAt": datetime.date.today().isoformat(), "total": total,
            "packages": packages, "films": films}


# MARK: - Matching the app's films (same title, year and director)

def words(names):
    """The words of these names in Latin letters, without accents: {"bong", "joon"}."""
    s = unicodedata.normalize("NFD", (names or "").lower())
    s = "".join(c for c in s if not unicodedata.combining(c))
    return {w for w in re.split(r"[^a-z0-9]+", s) if len(w) > 2}


def latin(title):
    """The title as a key, or nothing when it's in another alphabet: only its odd Latin word would be left (シグナル100)."""
    return "" if any(ord(c) > 0x2FF and c.isalpha() for c in title or "") else slug(title or "")


def near(a, b):
    """The same name spelled in two ways: Merkoulova, Merkulova."""
    return any(len(x) > 4 and len(y) > 4 and difflib.SequenceMatcher(None, x, y).ratio() > 0.8 for x in a for y in b)


# Checked by hand: the same film, but the two sources don't name the same directors (collections of short films, concerts)
SAME = {"2025-02-12_from-ground-zero", "2022-09-14_le-tigre-qui-s-invita-pour-le-the", "2018-11-14_petits-contes-sous-la-neige",
        "2017-09-27_des-tresors-plein-ma-poche", "2017-04-05_les-p-tits-explorateurs",
        "2019-01-23_bts-world-tour-love-yourself-in-seoul", "2019-08-21_mighty-pups-la-super-patrouille"}
# and these are other films, though the director's name in another alphabet can't tell
OTHER = {"2022-11-02_x-le-film": "Ti West", "2023-02-22_missing-disparition-inquietante": "Will Merrick",
         "2016-02-10_le-tresor": "Corneliu Porumboiu", "2015-03-18_hacker": "Michael Mann"}


def other_film(f, a):
    """Two films with the same title and year, but by different people."""
    if a["id"] in SAME:
        return False
    if a["id"] in OTHER and f.get("d"):
        return not words(f["d"]) & words(OTHER[a["id"]])
    d, e = words(f.get("d")), words(a.get("dir"))
    if not d or not e or d & e or near(d, e):
        return False
    return len(words(f.get("c")) & words(a.get("cast"))) < 2  # a director's other name (Igort, Igor Tuveri): same actors


def app_films():
    known = {}
    def add(a, year, *titles):
        for t in titles:
            if latin(t):
                known.setdefault((latin(t), year), []).append(a)
    hist = ROOT / "data" / "history.json"
    if hist.exists():
        for f in json.loads(hist.read_text(encoding="utf-8"))["films"]:
            y = int(f["date"][:4])
            add(f, y, f["title"], f.get("orig"), *(f.get("en") or []), *(f.get("aka") or []))
    feed = ROOT / "data" / "paris-cinema.json"
    if feed.exists():
        for f in json.loads(feed.read_text(encoding="utf-8")).get("films", []):
            if isinstance(f, dict) and f.get("date") and not f.get("rep"):
                add(f, int(f["date"][:4]), f.get("title"), f.get("orig"))
    return known


def match(f, known):
    for t in (f.get("t"), f.get("o")):
        if not latin(t):
            continue
        for y in (f.get("y"), (f.get("y") or 0) + 1, (f.get("y") or 0) - 1):
            for a in known.get((latin(t), y), []):
                if not other_film(f, a):
                    return a["id"]
    return None


# MARK: - Producers (Wikidata's production companies, by IMDb id)

def producers(imdb_ids):
    cache = json.loads(WIKIDATA.read_text(encoding="utf-8")) if WIKIDATA.exists() else {}
    todo = [i for i in imdb_ids if i and i not in cache]
    for n in range(0, len(todo), 250):
        batch = todo[n:n + 250]
        q = """SELECT ?imdb (GROUP_CONCAT(DISTINCT ?pl; separator="|") AS ?prod) WHERE {
 VALUES ?imdb { %s } ?film wdt:P345 ?imdb .
 OPTIONAL { ?film wdt:P272 ?p . ?p rdfs:label ?pl FILTER(LANG(?pl) = "en") } } GROUP BY ?imdb""" % " ".join(f'"{i}"' for i in batch)
        url = "https://query.wikidata.org/sparql?" + urllib.parse.urlencode({"query": q, "format": "json"})
        for attempt in range(4):
            try:
                req = urllib.request.Request(url, headers={"User-Agent": "SlothCinema/1.0 (film app data script)"})
                rows = json.load(urllib.request.urlopen(req, timeout=90))["results"]["bindings"]
                break
            except (urllib.error.URLError, TimeoutError, ValueError) as e:
                print(f"  Wikidata retry ({e})", file=sys.stderr)
                time.sleep(30 * (attempt + 1))
        else:
            print("  Wikidata unreachable: producers come on the next run", file=sys.stderr)
            break
        found = {r["imdb"]["value"]: [p for p in r.get("prod", {}).get("value", "").split("|") if p] for r in rows}
        for i in batch:
            cache[i] = found.get(i, [])
        if n % 2500 == 0:
            WIKIDATA.write_text(json.dumps(cache, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
            print(f"  producers: {n + len(batch)} / {len(todo)}", flush=True)
        time.sleep(1)
    WIKIDATA.write_text(json.dumps(cache, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    return cache


def key(f):
    """A film's own key: its JustWatch id when it has one, else its TMDB id (scripts/tmdb.py)."""
    return f"jw{f['jw']}" if f.get("jw") else f"tm{f['tm']}"


def popularity(f):
    """IMDb votes; TMDB's (about 40 times fewer) when IMDb has none."""
    return f.get("v") or (f.get("tv") or 0) * 40


def assemble():
    old = {}
    if OUT.exists():
        for f in json.loads(OUT.read_text(encoding="utf-8"))["films"]:
            old[key(f)] = f
    known, packages, films, used = app_films(), {}, [], set()
    by_id = {a["id"]: a for found in known.values() for a in found}
    years = [json.loads(p.read_text(encoding="utf-8")) for p in sorted(YEARS.glob("*.json"), reverse=True)]
    prods = producers([f.get("i") for y in years for f in y["films"]])
    synopses = json.loads(SYNOPSES.read_text(encoding="utf-8")) if SYNOPSES.exists() else {}
    written = set(synopses)
    details = ROOT / "data" / "details.json"
    if details.exists():  # this year's films already have one in the app
        written |= {k for k, v in json.loads(details.read_text(encoding="utf-8")).items() if v.get("synopsis")}
    today = datetime.date.today().isoformat()
    settled = (datetime.date.today() - datetime.timedelta(days=90)).isoformat()
    arrived, left = [], []
    for year in years:
        packages.update(year["packages"])
        part = sorted(year["films"], key=lambda f: -popularity(f))
        for f in part:
            if key(f) in used:
                continue
            used.add(key(f))
            fid = match(f, known)
            was = old.get(key(f), {}).get("id")
            mine = by_id.get(was)
            if was and mine and other_film(f, mine):
                was = None  # it was under another film's id
            if fid and was and fid[:10] < settled:  # only a new release changes a film's id: ratings stay under the first one
                fid = None if was == key(f) else was
            elif was and mine and not fid:
                fid = was
            f["id"] = fid if fid and fid not in used else key(f)
            used.add(f["id"])
            if (f.get("v") or 0) >= BLOCKBUSTER_VOTES:
                f["b"] = True
            if prods.get(f.get("i")):
                f["pr"] = ", ".join(prods[f["i"]][:3])
            elif f.get("pc"):  # TMDB's production companies when Wikidata has none
                f["pr"] = f["pc"]
            f.pop("pc", None)
            if f["id"] in synopses:
                f["sy"], f["syf"] = synopses[f["id"]].get("en"), synopses[f["id"]].get("fr")
            # When it arrived on each subscription or free platform, and what came and went since the last run
            before = old.get(key(f))
            now = set(f.get("w", []) + f.get("f", []))
            if before is not None:
                was = set(before.get("w", []) + before.get("f", []))
                since = {k: v for k, v in (before.get("n") or {}).items() if k in now}
                for code in sorted(now - was):
                    since[code] = today
                    arrived.append({"id": f["id"], "t": f["t"], "y": f.get("y"), "on": code})
                for code in sorted(was - now):
                    left.append({"id": f["id"], "t": f["t"], "y": f.get("y"), "on": code})
                if since:
                    f["n"] = since
            films.append(f)
    from producers import fill_home  # TMDB's and Wikidata's further answers, or the people credited as producers
    fill_home(films)
    import posters  # the ones TMDB has no poster for (data/found-posters.json)
    posters.fill_home(films)
    # The next synopses to write: the best-known films first (blockbusters), whatever their year
    todo = sorted((f for f in films if f["id"] not in written and popularity(f) >= 5000), key=lambda f: -popularity(f))
    TODO.write_text(json.dumps([{"id": f["id"], "title": f["t"], "orig": f.get("o"), "year": f.get("y"), "dir": f.get("d"),
                                 "imdb": f.get("i")} for f in todo[:200]], ensure_ascii=False, indent=1), encoding="utf-8")
    OUT.write_text(json.dumps({"format": 1, "updatedAt": today, "packages": packages, "films": films},
                              ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    if old:
        CHANGES.write_text(json.dumps({"date": today, "arrived": arrived, "left": left},
                                      ensure_ascii=False, indent=0), encoding="utf-8")
    matched = sum(1 for f in films if f["id"][:2] not in ("jw", "tm"))
    on = sum(1 for f in films if f.get("w") or f.get("f"))
    print(f"{len(films)} films in data/{OUT.name} ({matched} already in the app, {on} on a subscription "
          f"or free platform){f', {len(arrived)} arrivals, {len(left)} departures' if old else ''}")


def main():
    args = sys.argv[1:]
    if args != ["--assemble"]:
        asked = [int(a) for a in args]
        years = asked or list(range(datetime.date.today().year, FIRST_YEAR - 1, -1))
        YEARS.mkdir(parents=True, exist_ok=True)
        fresh = (datetime.date.today() - datetime.timedelta(days=6)).isoformat()
        for year in years:
            path = YEARS / f"{year}.json"
            if not asked and path.exists() and json.loads(path.read_text(encoding="utf-8"))["fetchedAt"] > fresh:
                continue
            try:
                data = fetch_year(year)
            except Exception as e:  # keep going; the year is fetched on the next run
                print(f"{year}: {e}", file=sys.stderr)
                continue
            path.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
            print(f"{year}: {len(data['films'])} films (JustWatch counts {data['total']})", flush=True)
    assemble()


if __name__ == "__main__":
    main()
