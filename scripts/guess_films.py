#!/usr/bin/env python3
"""Builds the film-of-the-day catalogue, ParisCinema/guess-films.json, from Wikidata (and AlloCiné posters).

  python3 scripts/guess_films.py ids          # well-known films from 1975 on, and animated films from 1930 on (QLever's Wikidata mirror)
  python3 scripts/guess_films.py animation    # adds the animated films (Disney, Pixar, Ghibli…) to an existing catalogue:
                                              # their ids, details, box office and awards, through Wikidata's query service
  python3 scripts/guess_films.py details      # year, length, genres, directors, cast, countries, AlloCiné id
  python3 scripts/guess_films.py casts        # the whole cast of every film again (Wikidata's order is random: a cut list misses stars)
  python3 scripts/guess_films.py facts        # worldwide box office, big awards and languages (QLever, or Wikidata's query service)
  python3 scripts/guess_films.py imdb         # IMDb ratings and votes (from the file scripts/tmdb.py downloads): who is a classic
  python3 scripts/guess_films.py posters 800  # AlloCiné posters and ratings for the 800 best-known films still missing one
  python3 scripts/guess_films.py synopses     # Wikipedia plot summaries of the planned answers (a hint before giving up)
  python3 scripts/guess_films.py faces        # the actors' portraits, from TMDB (needs a key, see scripts/tmdb.py); run it after
                                              # `build` when new films joined: it asks only for new actors and adds them to the list
  python3 scripts/guess_films.py build        # writes ParisCinema/guess-films.json
  python3 scripts/guess_films.py build --replan     # same, picking every day to come again (after changing how films are picked)
  python3 scripts/guess_films.py build --animation  # same, giving one ordinary day in 4 from now on to an animated film (once)
  python3 scripts/guess_films.py build --classics   # same, spreading the animated classics before 1975 over a year (once)

"Well known" means at least 30 Wikipedias have a page on the film (20 for an animated film, which Wikidata
files as "animated film" rather than "film"; animated films count from 1930, for the Disney classics, and list
their voice cast). Any of them can be guessed; the films of the day are the best-loved since 1980 (IMDb rating
and votes, AlloCiné's audience for French films: see famous()), the best ones first, in random order. One day
in SURPRISE_EVERY, at random, is a harder one: a great film before 1980, an acclaimed lesser-known one, or a
small recent release. Film #1 was on 2026-11-01. Seasons, from well-known films too:
  - Feb 7-14 Valentine's week: romance        - Mar 1-15 Oscars: Best Picture winners
  - Apr 1: a comedy                            - May 12-25 Cannes: Palme d'Or winners
  - Jul-Aug summer: big crowd-pleasers         - Oct 17-31 Halloween: horror, thrillers, mysteries
  - Dec 1-25 Christmas: cheerful films, Christmas films from Dec 15 (and only in December)
Hits from the app's own listings (data/paris-cinema.json) join about 2.5 months after their last screening,
on ordinary days; the smaller well-rated ones only on some of the harder days. The plan is kept in data/guess-daily.json:
days already past never change (unless replaced by hand: then list the day in data/guess-resets.json
so that every phone drops the game and the points already won that day). The list is also written to data/guess-films.json, which the app
downloads, so new films arrive without an app update.
"""
import datetime
import gzip
import html
import json
import math
import pathlib
import random
import re
import sys
import time
import unicodedata
import urllib.parse
import urllib.request

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import allocine  # noqa: E402  (same polite fetching as the rest of the AlloCiné data)

ROOT = pathlib.Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
IDS = DATA / "guess-ids.json"
RAW = DATA / "guess-wikidata.json"
PARTIAL = DATA / "guess-wikidata.partial.json"  # resumable progress, deleted at the end
NAMES_PARTIAL = DATA / "guess-names.partial.json"
POSTERS = DATA / "guess-posters.json"
FACTS = DATA / "guess-facts.json"  # worldwide box office (USD) and big awards
IMDB = DATA / "guess-imdb.json"  # [IMDb id, rating, votes]
DAILY = DATA / "guess-daily.json"
RESETS = DATA / "guess-resets.json"  # day -> when its film was replaced: phones drop the games already played that day
SYNOPSES = DATA / "guess-synopses.json"  # plot summaries of the planned films, from Wikipedia (CC BY-SA)
FACES = DATA / "guess-faces.json"  # actor's name -> TMDB portrait path ("" when there is none, or two actors share the name)
OUT = ROOT / "ParisCinema" / "guess-films.json"
START = "2026-11-01"
DAILY_COUNT = 730
MIN_LINKS = 30
STAR_LINKS = 40     # an actor is well known with a page on this many Wikipedias…
STAR_LINKS_FR = 30  # …or this many when most of their films here are French (Karin Viard, André Dussollier)
MIN_CAST = 2        # a film with fewer well-known actors still lists its best-known ones
ANIM_MIN_LINKS = 20
ANIM_FROM = 1930
# Films before 1975 (the Disney classics) are answers only from CLASSICS_FROM: older app versions start
# their year clue at 1975, the version out in late December 2026 starts it at 1937
ANSWER_FROM = 1975
CLASSICS_FROM = "2027-01-15"
CLASSIC_MIN_LINKS = 70  # `build --classics`: the best-known classics (Snow White, Bambi, The Jungle Book…)
FAMOUS_FROM = 1980   # ordinary days: films from this year on
SURPRISE_EVERY = 10  # one day in 10, at random, is a harder film
ANIM_EVERY = 4  # `build --animation`: one ordinary day in 4 from now on goes to an animated film
# Wikidata's "animated film" and its feature-length kinds (animated feature, anime film, computer-animated,
# traditionally animated, stop-motion, clay animation…); shorts, TV films and music videos left out
ANIM_CLASSES = ["Q202866", "Q29168811", "Q20650540", "Q108179271", "Q116771444", "Q117717390", "Q118189123",
                "Q124242658", "Q124745294", "Q13377551", "Q136465905", "Q136466138", "Q137927469", "Q138831212",
                "Q18089587", "Q18089617", "Q20089346", "Q25405194", "Q28968258", "Q28968511", "Q6017399",
                "Q85632254"]
HDR = {"User-Agent": "FilmQuizBuilder/1.0 (offline data build; python-urllib)"}

QUERY = """PREFIX wd: <http://www.wikidata.org/entity/>
PREFIX wdt: <http://www.wikidata.org/prop/direct/>
PREFIX wikibase: <http://wikiba.se/ontology#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
SELECT ?f (MAX(?l) AS ?links) WHERE {
  ?f wdt:P31 wd:Q11424 .
  ?f wikibase:sitelinks ?l .
  ?f wdt:P577 ?d .
  FILTER(?l >= %d && ?d >= "1975-01-01T00:00:00Z"^^xsd:dateTime)
} GROUP BY ?f"""

# (keyword in Wikidata's English genre name, our genre), checked in this order; a film keeps 3 at most
RULES = [
    ("animat", "animation"), ("documentary", "documentary"), ("superhero", "superhero"),
    ("science fiction", "scifi"), ("sci-fi", "scifi"), ("horror", "horror"), ("western", "western"),
    ("musical", "musical"), ("biographical", "biopic"), ("biopic", "biopic"), ("sport", "sport"),
    ("boxing", "sport"), ("war film", "war"), ("war drama", "war"), ("thriller", "thriller"),
    ("suspense", "thriller"), ("romantic comedy", "romance"), ("romance", "romance"), ("romantic", "romance"),
    ("comedy", "comedy"), ("fantasy", "fantasy"), ("crime", "crime"), ("gangster", "crime"),
    ("heist", "crime"), ("noir", "crime"), ("mystery", "mystery"), ("detective", "mystery"),
    ("adventure", "adventure"), ("action", "action"), ("martial arts", "action"),
    ("family", "family"), ("children", "family"), ("historical", "history"), ("period", "history"),
    ("epic", "history"), ("drama", "drama"),
]


def load(path, default):
    return json.loads(path.read_text()) if path.exists() else default


def save(path, obj):
    path.write_text(json.dumps(obj, ensure_ascii=False, separators=(",", ":")))


def fetch_json(url, tries=8):
    for attempt in range(tries):
        try:
            return json.load(urllib.request.urlopen(urllib.request.Request(url, headers=HDR), timeout=90))
        except Exception as ex:
            print("  retry:", ex, file=sys.stderr)
            # Wikidata answers 429 when asked too fast: back off much longer
            time.sleep((30 if "429" in str(ex) else 3) * (attempt + 1))
    raise RuntimeError("gave up on " + url[:80])


ANIM_QUERY = """PREFIX wd: <http://www.wikidata.org/entity/>
PREFIX wdt: <http://www.wikidata.org/prop/direct/>
PREFIX wikibase: <http://wikiba.se/ontology#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
SELECT ?f (MAX(?l) AS ?links) WHERE {
  VALUES ?c { %s }
  { ?f wdt:P31 ?c } UNION { ?f wdt:P31 wd:Q11424 ; wdt:P136 ?c }
  ?f wikibase:sitelinks ?l .
  ?f wdt:P577 ?d .
  FILTER(?l >= %d && ?d >= "%d-01-01T00:00:00Z"^^xsd:dateTime)
} GROUP BY ?f"""


QLEVER_DOWN = []


def sparql(query):
    """Rows of a SPARQL query: QLever's Wikidata mirror, or Wikidata's own query service when QLever
    refuses (it rate-limits; the query service allows about one query a minute when busy)."""
    if not QLEVER_DOWN:
        try:
            return fetch_json("https://qlever.dev/api/wikidata?" + urllib.parse.urlencode({"query": query}),
                              tries=2)["results"]["bindings"]
        except Exception as ex:
            print("  QLever unavailable, using query.wikidata.org for this run:", ex, file=sys.stderr)
            QLEVER_DOWN.append(True)
    data = urllib.parse.urlencode({"query": query, "format": "json"}).encode()
    for attempt in range(8):
        try:
            req = urllib.request.Request("https://query.wikidata.org/sparql", data=data,
                                         headers={**HDR, "Accept": "application/sparql-results+json"})
            return json.load(urllib.request.urlopen(req, timeout=120))["results"]["bindings"]
        except Exception as ex:
            print("  retry:", ex, file=sys.stderr)
            time.sleep(65)
    raise RuntimeError("gave up on a SPARQL query")


def anim_ids():
    """Animated films with at least ANIM_MIN_LINKS Wikipedias, from 1930 on."""
    vals = " ".join("wd:" + c for c in ANIM_CLASSES)
    rows = sparql(ANIM_QUERY % (vals, ANIM_MIN_LINKS, ANIM_FROM))
    return {r["f"]["value"].rsplit("/", 1)[1]: int(float(r["links"]["value"])) for r in rows}


def ids():
    rows = sparql(QUERY % MIN_LINKS)
    out = {r["f"]["value"].rsplit("/", 1)[1]: int(float(r["links"]["value"])) for r in rows}
    for q, n in anim_ids().items():
        out[q] = max(n, out.get(q, 0))
    save(IDS, out)
    print(len(out), "films")


FACTS_FILTER = """  VALUES ?f { %s }"""
BOX_QUERY = """PREFIX wd: <http://www.wikidata.org/entity/>
PREFIX wdt: <http://www.wikidata.org/prop/direct/>
PREFIX p: <http://www.wikidata.org/prop/>
PREFIX psv: <http://www.wikidata.org/prop/statement/value/>
PREFIX wikibase: <http://wikiba.se/ontology#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
SELECT ?f (MAX(?amt) AS ?box) WHERE {
%s
  ?f p:P2142/psv:P2142 ?v . ?v wikibase:quantityAmount ?amt . ?v wikibase:quantityUnit wd:Q4917 .
} GROUP BY ?f"""
LANG_QUERY = """PREFIX wd: <http://www.wikidata.org/entity/>
PREFIX wdt: <http://www.wikidata.org/prop/direct/>
PREFIX wikibase: <http://wikiba.se/ontology#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
SELECT DISTINCT ?f ?c1 ?c3 WHERE {
%s
  ?f wdt:P364 ?lang .
  OPTIONAL { ?lang wdt:P218 ?c1 }
  OPTIONAL { ?lang wdt:P219 ?c3 }
}"""
AWARDS = {"Q179808": "palme", "Q102427": "oscar", "Q645595": "cesar", "Q154590": "bear"}
AWARD_QUERY = """PREFIX wd: <http://www.wikidata.org/entity/>
PREFIX wdt: <http://www.wikidata.org/prop/direct/>
PREFIX wikibase: <http://wikiba.se/ontology#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
SELECT DISTINCT ?f ?a WHERE {
%s
  VALUES ?a { %s }
  ?f wdt:P166 ?a .
}"""


def facts(qids=None):
    """Worldwide box office in US dollars, the big awards (Palme d'Or, Best Picture, César, Golden Bear) and
    the original languages: of every film in data/guess-ids.json, or only of `qids` (merged into what's kept)."""
    out = {} if qids is None else load(FACTS, {})
    todo = sorted(load(IDS, {})) if qids is None else sorted(qids)
    for q in todo:
        out.pop(q, None)
    vals = " ".join("wd:" + q for q in AWARDS)
    for i in range(0, len(todo), 400):
        flt = FACTS_FILTER % " ".join("wd:" + q for q in todo[i:i + 400])
        for r in sparql(BOX_QUERY % flt):
            box = float(r["box"]["value"])
            if box >= 100_000:
                out.setdefault(r["f"]["value"].rsplit("/", 1)[1], {})["box"] = round(box)
        for r in sparql(AWARD_QUERY % (flt, vals)):
            f = out.setdefault(r["f"]["value"].rsplit("/", 1)[1], {})
            f.setdefault("aw", []).append(AWARDS[r["a"]["value"].rsplit("/", 1)[1]])
        # Original languages, as ISO codes ("en", "fr"; three letters when there's no two-letter code)
        for r in sparql(LANG_QUERY % flt):
            code = (r.get("c1") or r.get("c3") or {}).get("value")
            if code:
                langs = out.setdefault(r["f"]["value"].rsplit("/", 1)[1], {}).setdefault("l", [])
                if code not in langs:
                    langs.append(code)
        save(FACTS, out)
        print(min(i + 400, len(todo)), "/", len(todo), file=sys.stderr)
    print(sum(1 for v in out.values() if "box" in v), "box offices,", sum(1 for v in out.values() if "aw" in v), "award winners,",
          sum(1 for v in out.values() if "l" in v), "with languages")


IMDB_QUERY = """PREFIX wd: <http://www.wikidata.org/entity/>
PREFIX wdt: <http://www.wikidata.org/prop/direct/>
SELECT ?f ?i WHERE {
%s
  ?f wdt:P345 ?i .
}"""


def imdb():
    """IMDb rating and number of votes of every film in data/guess-ids.json: who is a classic everyone knows."""
    import tmdb
    cache = load(IMDB, {})
    ids_ = {q: v[0] for q, v in cache.items()}
    todo = sorted(q for q in load(IDS, {}) if q not in ids_)
    for i in range(0, len(todo), 400):
        for r in sparql(IMDB_QUERY % (FACTS_FILTER % " ".join("wd:" + q for q in todo[i:i + 400]))):
            if r["i"]["value"].startswith("tt"):
                ids_.setdefault(r["f"]["value"].rsplit("/", 1)[1], r["i"]["value"])
    wanted, scores = set(ids_.values()), {}
    with gzip.open(tmdb.RATINGS, "rt") as lines:  # downloaded every week by scripts/tmdb.py
        for line in lines:
            tt, rating, votes = line.rstrip("\n").split("\t")
            if tt in wanted:
                scores[tt] = (float(rating), int(votes))
    out = {q: [tt, *scores[tt]] for q, tt in sorted(ids_.items()) if tt in scores}
    save(IMDB, out)
    print(len(out), "films with an IMDb rating")


def entities(qids, props):
    q = urllib.parse.urlencode({"action": "wbgetentities", "ids": "|".join(qids), "props": props,
                                "languages": "fr|en|mul", "format": "json"})
    time.sleep(1)  # stay polite with the Wikidata API
    return fetch_json("https://www.wikidata.org/w/api.php?" + q).get("entities", {})


def label(e, lang):
    ls = e.get("labels", {})
    return (ls.get(lang) or ls.get("mul") or {}).get("value")


def claim_ids(claims, p):
    out = []
    for c in claims.get(p, []):
        if c.get("rank") == "deprecated":
            continue
        v = c["mainsnak"].get("datavalue", {}).get("value")
        if isinstance(v, dict) and "id" in v and v["id"] not in out:
            out.append(v["id"])
    return out


def details():
    links = load(IDS, {})
    qids = sorted(links, key=lambda q: -links[q])
    # Partial progress is kept, so a run stopped by rate limits picks up where it left off
    films = load(PARTIAL, {})
    refs = set()
    for f in films.values():
        refs.update(f["dir"] + f["cast"] + f["gen"] + f["ctry"])
    todo = [q for q in qids if q not in films]
    for i in range(0, len(todo), 50):
        for q, e in entities(todo[i:i + 50], "labels|claims").items():
            cl = e.get("claims", {})
            years = [int(t[1:5]) for c in cl.get("P577", [])
                     if (t := c["mainsnak"].get("datavalue", {}).get("value", {}).get("time"))]
            mins = None
            for c in cl.get("P2047", []):
                v = c["mainsnak"].get("datavalue", {}).get("value", {})
                if v.get("unit", "").endswith("Q7727") and 40 <= round(float(v["amount"])) <= 400:
                    mins = round(float(v["amount"]))
                    break
            ac = next((c["mainsnak"].get("datavalue", {}).get("value") for c in cl.get("P1265", [])), None)
            # Animated films list their voice cast (P725) rather than cast members (P161)
            cast = claim_ids(cl, "P161") + [x for x in claim_ids(cl, "P725") if x not in claim_ids(cl, "P161")]
            f = {"q": q, "fr": label(e, "fr"), "en": label(e, "en"), "y": min(years) if years else None,
                 "m": mins, "dir": claim_ids(cl, "P57")[:3], "cast": cast,
                 "gen": claim_ids(cl, "P136"), "ctry": claim_ids(cl, "P495")[:3], "ac": ac, "links": links[q]}
            if set(claim_ids(cl, "P31") + claim_ids(cl, "P136")) & set(ANIM_CLASSES):
                f["anim"] = True
            films[q] = f
            refs.update(f["dir"] + f["cast"] + f["gen"] + f["ctry"])
        save(PARTIAL, films)
        print(len(films), "films", file=sys.stderr)
    names = load(NAMES_PARTIAL, {})
    refs = sorted(r for r in refs if r not in names)
    for i in range(0, len(refs), 50):
        for q, e in entities(refs[i:i + 50], "labels|sitelinks").items():
            names[q] = {"fr": label(e, "fr"), "en": label(e, "en"), "n": len(e.get("sitelinks", {}))}
        if i % 500 == 0:
            save(NAMES_PARTIAL, names)
            print(len(names), "names", file=sys.stderr)
    save(RAW, {"films": films, "names": names})
    PARTIAL.unlink(missing_ok=True)
    NAMES_PARTIAL.unlink(missing_ok=True)
    print(len(films), "films,", len(names), "names")


DETAIL_QUERY = """PREFIX wd: <http://www.wikidata.org/entity/>
PREFIX wdt: <http://www.wikidata.org/prop/direct/>
PREFIX p: <http://www.wikidata.org/prop/>
PREFIX psv: <http://www.wikidata.org/prop/statement/value/>
PREFIX wikibase: <http://wikiba.se/ontology#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
SELECT ?f ?fr ?en ?mul ?y ?m ?ac ?dir ?cast ?gen ?ctry WHERE {
  VALUES ?f { %s }
  OPTIONAL { ?f rdfs:label ?fr FILTER(LANG(?fr) = "fr") }
  OPTIONAL { ?f rdfs:label ?en FILTER(LANG(?en) = "en") }
  OPTIONAL { ?f rdfs:label ?mul FILTER(LANG(?mul) = "mul") }
  OPTIONAL { SELECT ?f (MIN(YEAR(?d)) AS ?y) WHERE { VALUES ?f { %s } ?f wdt:P577 ?d } GROUP BY ?f }
  OPTIONAL { SELECT ?f (MIN(?a) AS ?m) WHERE { VALUES ?f { %s }
    ?f p:P2047/psv:P2047 ?v . ?v wikibase:quantityAmount ?a ; wikibase:quantityUnit wd:Q7727 . FILTER(?a >= 40 && ?a <= 400) } GROUP BY ?f }
  OPTIONAL { SELECT ?f (SAMPLE(?x) AS ?ac) WHERE { VALUES ?f { %s } ?f wdt:P1265 ?x } GROUP BY ?f }
  OPTIONAL { SELECT ?f (GROUP_CONCAT(DISTINCT STRAFTER(STR(?x), "entity/")) AS ?dir) WHERE { VALUES ?f { %s } ?f wdt:P57 ?x } GROUP BY ?f }
  OPTIONAL { SELECT ?f (GROUP_CONCAT(DISTINCT STRAFTER(STR(?x), "entity/")) AS ?cast) WHERE { VALUES ?f { %s } ?f wdt:P161|wdt:P725 ?x } GROUP BY ?f }
  OPTIONAL { SELECT ?f (GROUP_CONCAT(DISTINCT STRAFTER(STR(?x), "entity/")) AS ?gen) WHERE { VALUES ?f { %s } ?f wdt:P136 ?x } GROUP BY ?f }
  OPTIONAL { SELECT ?f (GROUP_CONCAT(DISTINCT STRAFTER(STR(?x), "entity/")) AS ?ctry) WHERE { VALUES ?f { %s } ?f wdt:P495 ?x } GROUP BY ?f }
}"""
NAME_QUERY = """PREFIX wikibase: <http://wikiba.se/ontology#>
PREFIX rdfs: <http://www.w3.org/2000/01/rdf-schema#>
PREFIX wd: <http://www.wikidata.org/entity/>
SELECT ?x ?fr ?en ?mul ?n WHERE {
  VALUES ?x { %s }
  OPTIONAL { ?x rdfs:label ?fr FILTER(LANG(?fr) = "fr") }
  OPTIONAL { ?x rdfs:label ?en FILTER(LANG(?en) = "en") }
  OPTIONAL { ?x rdfs:label ?mul FILTER(LANG(?mul) = "mul") }
  OPTIONAL { ?x wikibase:sitelinks ?n }
}"""


def details_sparql(qids, links, names):
    """Same as details(), for a few hundred films, through SPARQL (when Wikidata's API rate-limits).
    The cast is kept whole here and cut by keep_cast once their names are known."""
    films = {}
    for i in range(0, len(qids), 150):
        vals = " ".join("wd:" + q for q in qids[i:i + 150])
        for r in sparql(DETAIL_QUERY % ((vals,) * 8)):
            v = {k: x["value"] for k, x in r.items()}
            q = v["f"].rsplit("/", 1)[1]
            split = lambda k: (v.get(k) or "").split()
            films[q] = {"q": q, "fr": v.get("fr") or v.get("mul"), "en": v.get("en") or v.get("mul"),
                        "y": int(float(v["y"])) if v.get("y") else None,
                        "m": round(float(v["m"])) if v.get("m") else None,
                        "dir": split("dir")[:3], "cast": split("cast"), "gen": split("gen"),
                        "ctry": split("ctry")[:3], "ac": v.get("ac"), "links": links[q], "anim": True}
        print(len(films), "films", file=sys.stderr)
    refs = sorted({r for f in films.values() for r in f["dir"] + f["cast"] + f["gen"] + f["ctry"]} - set(names))
    for i in range(0, len(refs), 1500):
        for r in sparql(NAME_QUERY % " ".join("wd:" + q for q in refs[i:i + 1500])):
            v = {k: x["value"] for k, x in r.items()}
            names[v["x"].rsplit("/", 1)[1]] = {"fr": v.get("fr") or v.get("mul"), "en": v.get("en") or v.get("mul"),
                                               "n": int(float(v.get("n") or 0))}
        print(len(names), "names", file=sys.stderr)
    for f in films.values():
        f["cast"] = keep_cast(f["cast"], names)
    return films


def keep_cast(cast, names):
    """Best-known first: the first 15, and beyond them everyone who may count as well known (see well_known)."""
    fame = lambda q: (names.get(q) or {}).get("n", 0)
    cast = sorted(cast, key=lambda q: -fame(q))
    return [q for i, q in enumerate(cast) if i < 15 or fame(q) >= STAR_LINKS_FR]


CAST_QUERY = """PREFIX wd: <http://www.wikidata.org/entity/>
PREFIX wdt: <http://www.wikidata.org/prop/direct/>
SELECT DISTINCT ?f ?x WHERE { VALUES ?f { %s } ?f wdt:P161|wdt:P725 ?x }"""


ACTOR_QUERY = """PREFIX wd: <http://www.wikidata.org/entity/>
PREFIX wdt: <http://www.wikidata.org/prop/direct/>
SELECT ?x (MAX(?act) AS ?a) (MAX(?pol) AS ?p) (MIN(YEAR(?d)) AS ?y) WHERE {
  VALUES ?x { %s }
  OPTIONAL { VALUES ?o { wd:Q33999 wd:Q10800557 wd:Q10798782 wd:Q2259451 wd:Q2405480 wd:Q245068 wd:Q18545066 } ?x wdt:P106 ?o . BIND(1 AS ?act) }
  OPTIONAL { ?x wdt:P106 wd:Q82955 . BIND(1 AS ?pol) }
  OPTIONAL { ?x wdt:P570 ?d }
} GROUP BY ?x"""


def actors(raw):
    """Notes who is a politician and no actor ("no": seen in news footage) and the year each one died ("died"), among the well-known names of the casts."""
    names = raw["names"]
    todo = sorted({q for f in raw["films"].values() for q in f["cast"] if (names.get(q) or {}).get("n", 0) >= STAR_LINKS_FR})
    for i in range(0, len(todo), 400):
        for r in sparql(ACTOR_QUERY % " ".join("wd:" + q for q in todo[i:i + 400])):
            n = names[r["x"]["value"].rsplit("/", 1)[1]]
            n.pop("no", None)
            if "p" in r and "a" not in r:
                n["no"] = 1
            if "y" in r:
                n["died"] = int(float(r["y"]["value"]))


def well_known(raw):
    """Film id -> all its well-known actors, best-known first, and at least MIN_CAST names.
    Being well known is the actor's, not the film's: whoever is listed for one film is listed for all of theirs,
    so an actor two films share always shows as a match."""
    names = raw["names"]
    fame = lambda q: (names.get(q) or {}).get("n", 0)
    acts, directs, french = {}, {}, {}
    for f in raw["films"].values():
        for q in f["cast"]:
            acts[q] = acts.get(q, 0) + 1
            french[q] = french.get(q, 0) + ("Q142" in f["ctry"][:1])
        for q in f["dir"]:
            directs[q] = directs.get(q, 0) + 1
    casts_ = {}
    for f in raw["films"].values():
        real = []
        for q in sorted(f["cast"], key=lambda q: -fame(q)):
            n = names.get(q) or {}
            # Out: politicians, archive footage of the dead, directors who hardly act (James Cameron)
            if (not (n.get("en") or n.get("fr")) or n.get("no") or n.get("died", 9999) < (f["y"] or 0) - 3
                    or acts[q] * 3 <= directs.get(q, 0)):
                continue
            real.append(q)
        casts_[f["q"]] = real or [q for q in f["cast"] if q in names]  # a documentary with only politicians
    stars = {q for q in acts if fame(q) >= STAR_LINKS or (fame(q) >= STAR_LINKS_FR and french[q] * 2 > acts[q])}
    leads = {q for c in casts_.values() if sum(q in stars for q in c) < MIN_CAST for q in c[:MIN_CAST]}
    return {f: [q for q in c if q in stars or q in leads] for f, c in casts_.items()}


def casts():
    """Every film's whole cast again (it used to be cut to 15 names, in no particular order)."""
    raw = load(RAW, {})
    films, names = raw["films"], raw["names"]
    found = {}
    qids = sorted(films)
    for i in range(0, len(qids), 400):
        for r in sparql(CAST_QUERY % " ".join("wd:" + q for q in qids[i:i + 400])):
            x = r["x"]["value"].rsplit("/", 1)[1]
            if re.match(r"^Q\d+$", x):  # not "unknown value"
                found.setdefault(r["f"]["value"].rsplit("/", 1)[1], []).append(x)
        print(min(i + 400, len(qids)), "/", len(qids), "films", file=sys.stderr)
    refs = sorted({x for c in found.values() for x in c} - set(names))
    for i in range(0, len(refs), 400):
        for r in sparql(NAME_QUERY % " ".join("wd:" + q for q in refs[i:i + 400])):
            v = {k: x["value"] for k, x in r.items()}
            names[v["x"].rsplit("/", 1)[1]] = {"fr": v.get("fr") or v.get("mul"), "en": v.get("en") or v.get("mul"),
                                               "n": int(float(v.get("n") or 0))}
        print(min(i + 400, len(refs)), "/", len(refs), "new names", file=sys.stderr)
    for q, c in found.items():
        # Those already listed stay, in the same order for equal fame
        films[q]["cast"] = keep_cast(films[q]["cast"] + [x for x in c if x not in films[q]["cast"]], names)
    used = {x for f in films.values() for x in f["dir"] + f["cast"] + f["gen"] + f["ctry"]}
    raw["names"] = {q: n for q, n in names.items() if q in used}
    actors(raw)
    save(RAW, raw)
    print(len(found), "casts,", max(len(c) for c in found.values()), "names in the longest")


def animation():
    """Adds the animated films to the catalogue: ids, details (voice cast included), box office and awards.
    Animated films already in the catalogue without their voice cast are fetched again."""
    found = anim_ids()
    links = load(IDS, {})
    for q, n in found.items():
        links[q] = max(n, links.get(q, 0))
    save(IDS, links)
    raw = load(RAW, {"films": {}, "names": {}})
    todo = sorted(q for q in found if q not in raw["films"] or len(raw["films"][q]["cast"]) < 2)
    print(len(found), "animated films,", len(todo), "to fetch", flush=True)
    raw["films"].update(details_sparql(todo, links, raw["names"]))
    for q in found:
        if q in raw["films"]:
            raw["films"][q]["anim"] = True
    save(RAW, raw)
    facts(todo)


def posters(limit):
    """Poster plus AlloCiné press and audience ratings, from each film's AlloCiné page."""
    # Works on a details run still in progress too (its partial file)
    raw = load(RAW, {}).get("films") or load(PARTIAL, {})
    found = {q: v for q, v in load(POSTERS, {}).items() if isinstance(v, dict)}  # old url-only entries: redo
    todo = [f for f in sorted(raw.values(), key=lambda f: -f["links"]) if f.get("ac") and f["q"] not in found][:limit]
    for n, f in enumerate(todo, 1):
        try:
            page = allocine.get(f"https://www.allocine.fr/film/fichefilm_gen_cfilm={f['ac']}.html", tries=3)
            m = re.search(r'thumbnail-img[^>]*src="(https://[^"]*acsta\.net/[^"]+)"', page)
            e = {"i": m.group(1) if m and "empty" not in m.group(1) else ""}
            for key, label in (("press", "Presse"), ("spect", "Spectateurs")):
                v = allocine.note(page, label)
                if v and 0 < v <= 5:
                    e[key] = v
            found[f["q"]] = e
        except Exception as ex:
            print("  no page for", f["q"], ex, file=sys.stderr)  # left out, so a rerun tries again
        if n % 20 == 0:
            save(POSTERS, found)
            print(n, "/", len(todo), file=sys.stderr)
        time.sleep(allocine.PAUSE)
    save(POSTERS, found)
    print(sum(1 for v in found.values() if v.get("i")), "posters")


SITELINK_QUERY = """PREFIX wd: <http://www.wikidata.org/entity/>
PREFIX schema: <http://schema.org/>
SELECT ?f ?site ?t WHERE {
  VALUES ?f { %s }
  ?a schema:about ?f ; schema:isPartOf ?site ; schema:name ?t .
  VALUES ?site { <https://en.wikipedia.org/> <https://fr.wikipedia.org/> }
}"""

PLOT_HEADINGS = {"en": ("plot", "synopsis", "premise", "summary", "plot summary"),
                 "fr": ("synopsis", "résumé", "intrigue", "histoire", "résumé détaillé", "scénario")}


def plot_section(text, lang):
    """The first lines of the film's plot section (no lead: it names the film, its director and cast)."""
    parts = re.split(r"\n(==+)\s*(.*?)\s*==+\n", "\n" + text)
    for n in range(1, len(parts) - 2, 3):
        if parts[n] == "==" and parts[n + 1].lower() in PLOT_HEADINGS[lang]:
            body = re.sub(r"\s+", " ", parts[n + 2]).strip()
            out = ""
            for sent in re.split(r"(?<=[.!?])\s+", body):
                if len(out) + len(sent) > 420 and out:
                    break
                out = (out + " " + sent).strip()
            return out if len(out) > 60 else None
    return None


def plot_from_html(page, lang):
    """The plot section of a Wikipedia page (REST HTML) as plain text."""
    for sec in re.findall(r"<section[^>]*>(.*?)</section>", page, re.S):
        m = re.match(r"\s*<h2[^>]*>(.*?)</h2>", sec, re.S)
        if not m or re.sub(r"<[^>]+>", "", m.group(1)).strip().lower() not in PLOT_HEADINGS[lang]:
            continue
        paras = [re.sub(r"<[^>]+>", "", p) for p in re.findall(r"<p[^>]*>(.*?)</p>", sec, re.S)]
        text = html.unescape(" ".join(paras))
        text = re.sub(r"\[\d+\]|\[note \d+\]", "", text)
        return plot_section("== Plot ==\n" + text + "\n", "en")
    return None


def synopses():
    """Plot summaries (French and English Wikipedia) for the films planned as answers."""
    cache = load(SYNOPSES, {})
    todo = [q for q in load(DAILY, []) if q and q.startswith("Q") and q not in cache]
    print(len(todo), "films to look up", flush=True)
    # Their Wikipedia page names, from QLever's copy of Wikidata (Wikidata's own API rate-limits long runs)
    titles = {}
    for i in range(0, len(todo), 200):
        vals = " ".join("wd:" + q for q in todo[i:i + 200])
        rows = sparql(SITELINK_QUERY % vals)
        for r in rows:
            q = r["f"]["value"].rsplit("/", 1)[1]
            lang = "fr" if "fr.wikipedia" in r["site"]["value"] else "en"
            titles.setdefault(q, {})[lang] = r["t"]["value"]
    blocked_in_a_row = 0
    for n, q in enumerate(todo, 1):
        entry, blocked = {}, False
        for lang, title in (titles.get(q) or {}).items():
            url = f"https://{lang}.wikipedia.org/api/rest_v1/page/html/" + urllib.parse.quote(title.replace(" ", "_"), safe="")
            page = None
            for wait in (60, 180, 0):  # Wikipedia answers 429 when asked too often: wait and ask again
                try:
                    page = urllib.request.urlopen(urllib.request.Request(url, headers=HDR), timeout=60).read().decode()
                    break
                except Exception as ex:
                    print(q, lang, ex, file=sys.stderr, flush=True)
                    if "429" not in str(ex):
                        break
                    blocked = True
                    time.sleep(wait)
            if page is None:
                continue
            plot = plot_from_html(page, lang)
            if plot:
                entry[lang] = plot
            time.sleep(1.5)
        # A film Wikipedia refused (429) is left out, so the next run asks again
        if blocked and not entry:
            blocked_in_a_row += 1
            if blocked_in_a_row >= 3:
                print("Wikipedia keeps refusing: stopping here, run again later", flush=True)
                break
            continue
        blocked_in_a_row = 0
        cache[q] = entry
        save(SYNOPSES, cache)  # kept film by film: a run stopped by Wikipedia's limits loses nothing
        if n % 25 == 0:
            print(" ", n, "done", flush=True)
    save(SYNOPSES, cache)
    print(sum(1 for v in cache.values() if v), "films with a synopsis")


def faces():
    """The actors' portraits, from TMDB: found by Wikidata id, or, for the films from the app's own listings
    (names only) and whoever is still missing, in the credits of that very film, then on Wikimedia Commons.
    Never by name alone: a wrong face would mislead."""
    import tmdb
    tmdb.KEY = tmdb.key()
    cat, raw, cache = load(OUT, {}), load(RAW, {}), load(FACES, {})
    names, ids_of = raw["names"], {}
    for f in raw["films"].values():
        for q in f["cast"]:
            n = names.get(q) or {}
            ids_of.setdefault(n.get("en") or n.get("fr"), set()).add(q)
    shown = {a for f in cat["films"] for a in f["c"]}
    for a in shown:
        if len(ids_of.get(a, ())) > 1:
            cache[a] = ""  # two actors with that name

    todo = sorted(a for a in shown if a not in cache and a in ids_of)
    print(len(shown), "actors,", len(todo), "to look up", flush=True)

    def by_id(a):
        found = tmdb.get("/find/" + next(iter(ids_of[a])), external_source="wikidata_id") or {}
        return a, next((x["profile_path"] for x in found.get("person_results", []) if x.get("profile_path")), "")

    with tmdb.concurrent.futures.ThreadPoolExecutor(tmdb.WORKERS) as pool:
        for n, (a, path) in enumerate(pool.map(by_id, todo), 1):
            cache[a] = path
            if n % 500 == 0:
                save(FACES, cache)
                print(n, "/", len(todo), file=sys.stderr, flush=True)

    # Still nothing: that film's own credits (sure even when two actors share the name), then Wikimedia Commons
    films_of = {}
    for f in cat["films"]:
        for a in f["c"]:
            if not cache.get(a):
                films_of.setdefault(a, []).append(f)
    # A name two actors share is only settled when a single film lists it
    left = [(a, fs[0]) for a, fs in films_of.items() if len(fs) == 1 or len(ids_of.get(a, ())) < 2]
    with tmdb.concurrent.futures.ThreadPoolExecutor(tmdb.WORKERS) as pool:
        for (a, _), path in zip(left, pool.map(lambda x: face_in_film(tmdb, *x), left)):
            cache[a] = path
    wiki = {next(iter(ids_of[a])): a for a, _ in left
            if not cache[a] and len(ids_of.get(a, ())) == 1 and a not in NAMESAKES}
    for i in range(0, len(wiki), 50):
        for q, e in entities(list(wiki)[i:i + 50], "claims").items():
            pic = next((c["mainsnak"]["datavalue"]["value"] for c in e.get("claims", {}).get("P18", [])
                        if "datavalue" in c["mainsnak"]), None)
            if pic:
                cache[wiki[q]] = ("https://commons.wikimedia.org/wiki/Special:FilePath/"
                                  + urllib.parse.quote(pic.replace(" ", "_")) + "?width=330")
    save(FACES, cache)

    # Into the lists already built, without planning the days again
    cat["faces"] = faces_of(cat["films"])
    cat["built"] = datetime.datetime.now().isoformat(timespec="minutes")
    save(OUT, cat)
    save(DATA / "guess-films.json", cat)
    print(len(cat["faces"]), "of", len(shown), "actors have a portrait")


# Never their Commons photo: Wikidata lists a famous namesake instead of the actor (and Siri's is a screenshot)
NAMESAKES = {"Siri", "Kevin Nolan", "Roberto Martínez", "Tom Heaton", "Michael Cunningham", "James Cronin"}


def name_words(name):
    """A name's words without accents or long vowels, in any order: "Gô Ayano" is "Ayano Go"."""
    flat = unicodedata.normalize("NFKD", re.sub(r"['’ʻ]", "", name)).encode("ascii", "ignore").decode().lower()
    return set(re.sub(r"ou|oo|uu", lambda m: m.group()[0], re.sub(r"[^a-z]+", " ", flat)).split())


def face_in_film(tmdb, actor, f):
    """The actor's portrait in the TMDB credits of this very film (same director), or ""."""
    hits = []
    if f["id"].startswith("Q"):
        hits = (tmdb.get("/find/" + f["id"], external_source="wikidata_id") or {}).get("movie_results", [])
    sure = bool(hits)
    if not sure:
        for t in dict.fromkeys([f["t"], f["e"], re.split(r"\s[–-]\s|:", f["t"])[0]]):
            hits += (tmdb.get("/search/movie", query=t, language="fr-FR") or {}).get("results", [])[:8]
    me = name_words(actor)
    for m in {h["id"]: h for h in hits}:
        cr = tmdb.get(f"/movie/{m}/credits") or {}
        directors = [name_words(c["name"]) for c in cr.get("crew", []) if c.get("job") == "Director"]
        if not sure and not any(name_words(d) == x for d in f["d"] for x in directors):
            continue
        # The same name, else one that contains it ("Nastya Golubeva Carax")
        for same in (lambda w: w == me, lambda w: len(me) > 1 and me < w):
            for c in cr.get("cast", []):
                if c.get("profile_path") and (same(name_words(c["name"])) or same(name_words(c.get("original_name") or ""))):
                    return c["profile_path"]
    return ""


def faces_of(films):
    """{actor: portrait} for the actors of these films: a TMDB path without the "/" and ".jpg" around it, or a whole address."""
    cache = load(FACES, {})
    return {a: cache[a] if cache[a].startswith("https:") else cache[a].strip("/").removesuffix(".jpg") for a in sorted({a for f in films for a in f["c"]}) if cache.get(a)}


def bare(s):
    """Lower case without accents, letter for letter: the same length as the text."""
    return "".join(unicodedata.normalize("NFD", c)[0].lower()[:1] or c for c in s.replace("’", "'"))


def hide_title(text, *titles):
    """Hides the film's title (and each part of a two-part title) in its synopsis, accents and capitals aside.
    A title of two characters only when it's written the same way."""
    text = unicodedata.normalize("NFC", text)
    for t in sorted({x.strip() for t in titles if t for x in [t, *re.split(r"\s*[:–-]\s+", t)] if len(x.strip()) >= 2},
                    key=len, reverse=True):
        t = unicodedata.normalize("NFC", t)
        look, name = (text, t) if len(t) == 2 else (bare(text), bare(t))
        for m in reversed(list(re.finditer(r"(?<!\w)" + re.escape(name) + r"(?!\w)", look))):
            text = text[:m.start()] + "•••" + text[m.end():]
    return text


def genres(gen_ids, names):
    out = []
    for q in gen_ids:
        name = ((names.get(q) or {}).get("en") or "").lower()
        for kw, g in RULES:
            if kw in name:
                if g not in out:
                    out.append(g)
                break
        if len(out) == 3:
            break
    return out


XMAS_TITLE = re.compile(r"christmas|no[eë]l\b|santa claus|p[eè]re no[eë]l|grinch|xmas", re.I)
GLOOMY = {"horror", "thriller", "war", "crime"}
BLOCKBUSTER = {"adventure", "action", "scifi", "animation", "superhero", "family", "fantasy"}


def theme(d):
    """The season a day belongs to, or None for an ordinary day."""
    md = (d.month, d.day)
    if (2, 7) <= md <= (2, 14):
        return "love"        # Valentine's week: romance
    if (3, 1) <= md <= (3, 15):
        return "oscars"      # Oscars season: Best Picture winners
    if md == (4, 1):
        return "fools"       # April Fools' Day: a comedy
    if (5, 12) <= md <= (5, 25):
        return "cannes"      # Cannes Film Festival: Palme d'Or winners
    if d.month in (7, 8):
        return "summer"      # summer holidays: big crowd-pleasers
    if (10, 17) <= md <= (10, 31):
        return "halloween"   # horror, then thrillers and mysteries
    if (12, 1) <= md <= (12, 25):
        return "christmas"   # cheerful films, Christmas films from Dec 15
    return None


def day_index(d):
    return (d - datetime.date.fromisoformat(START)).days


def released(x):
    """An animated film that came out in cinemas (French press ratings or a big box office), not a
    direct-to-video sequel: only those are answers."""
    return "animation" not in x["g"] or bool(x.get("r")) or x.get("b", 0) >= 50_000_000


def score(x, imdb_):
    """How loved and known a film is: its IMDb rating, plus one point for ten times more votes. A push for the
    classics of the 80s and 90s, and for French films (few of their fans vote on IMDb)."""
    _, rating, votes = imdb_.get(x["id"]) or (None, 0, 1)
    return (rating + math.log10(votes / 100_000) + (0.5 if x["y"] < 2000 else 0)
            + (0.9 if (x.get("l") or [""])[0] == "fr" else 0))


def famous(x, imdb_):
    """A well-rated film since FAMOUS_FROM that nearly everyone has heard of: the ordinary days."""
    _, rating, votes = imdb_.get(x["id"]) or (None, 0, 0)
    if x["y"] < FAMOUS_FROM:
        return False
    if (x.get("l") or [""])[0] == "fr":  # few IMDb votes even for the biggest French hits
        return (votes >= 20_000 and x.get("a", 0) >= 3.7) or (votes >= 40_000 and rating >= 7 and "comedy" in x["g"])
    if "en" not in x.get("l", ["en"]) and (votes < 300_000 or x["p"] < 45):
        return False  # acclaimed, or huge in one country, but not known by everyone here
    return ((votes >= 200_000 and rating >= 7.3) or (votes >= 500_000 and rating >= 6.9)
            or (votes >= 150_000 and rating >= 6.8 and x["y"] < 2000))  # the 80s and 90s: Dirty Dancing, Top Gun…


def surprise_day(n):
    """One day in SURPRISE_EVERY, at random but always the same: a harder film."""
    block, i = divmod(n, SURPRISE_EVERY)
    return random.Random(f"surprise {block}").randrange(SURPRISE_EVERY) == i


def plan_days(films, xmas, daily, horizon, imdb_):
    """One film per day from START up to `horizon` days: famous films, the best-loved first, with seasons
    (see theme) and a harder film now and then. Days that already have a film keep it; empty days are filled."""
    daily = list(daily) + [None] * max(0, horizon - len(daily))
    rng = random.Random()  # a new draw every time: days already planned are kept in data/guess-daily.json
    ranked = sorted((x for x in films if "documentary" not in x["g"] and "_" not in x["id"]
                     and len(x["c"]) >= 2 and released(x) and x["id"] in imdb_), key=lambda x: -score(x, imdb_))
    by_id = {x["id"]: x for x in films}
    used = {q for q in daily if q}
    start = datetime.date.fromisoformat(START)
    classics_from = datetime.date.fromisoformat(CLASSICS_FROM)

    def has(x, gs):
        return bool(gs & set(x["g"]))

    everyday = [x for x in ranked if famous(x, imdb_) and x["id"] not in xmas]
    # Seasons need more films of one kind: a little less strict, the best-loved still first
    known = [x for x in ranked if famous(x, imdb_) or (x["y"] >= FAMOUS_FROM and imdb_[x["id"]][1] >= 6.4
                                                       and imdb_[x["id"]][2] >= 150_000)]
    winners = [x for x in ranked if x["y"] >= FAMOUS_FROM and imdb_[x["id"]][2] >= 75_000]
    pools = {
        "scary": [x for x in known if has(x, {"horror"})],
        "tense": [x for x in known if has(x, {"thriller", "mystery"}) and not has(x, {"family", "animation"})],
        "joyful": [x for x in known if has(x, {"comedy", "family", "animation", "musical", "romance"})
                   and not has(x, GLOOMY) and x["id"] not in xmas],
        "christmas": [x for x in ranked if x["id"] in xmas and x["y"] >= FAMOUS_FROM and imdb_[x["id"]][1] >= 6],
        "love": [x for x in known if has(x, {"romance"}) and not has(x, {"horror", "war"})],
        "oscars": [x for x in winners if "oscar" in x.get("w", [])],
        "cannes": [x for x in winners if "palme" in x.get("w", [])],
        "comedy": [x for x in known if has(x, {"comedy"}) and not has(x, GLOOMY)],
        "summer": [x for x in known if has(x, BLOCKBUSTER) and x.get("b", 0) >= 300_000_000],
        # The harder days: great films before 1980, and acclaimed ones fewer people have seen
        "old": [x for x in ranked if x["y"] < FAMOUS_FROM and x["id"] not in xmas][:60],
        "rare": [x for x in ranked if x["y"] >= FAMOUS_FROM and x["id"] not in xmas and not famous(x, imdb_)
                 and imdb_[x["id"]][1] >= 7.5][:120],
    }

    def pick(n, pool, among):
        # Never two films by the same director within two weeks (nor two of the same saga, most often)
        near = {d for q in daily[max(0, n - 14):n + 15] if q in by_id for d in by_id[q]["d"]}
        old = ANSWER_FROM if start + datetime.timedelta(days=n) < classics_from else 0
        free = [x for x in pool if x["id"] not in used and x["y"] >= old][:among]
        if not free:
            return None
        q = rng.choice([x for x in free if not near & set(x["d"])] or free)["id"]
        used.add(q)
        return q

    for n, planned in enumerate(daily):
        if planned:
            continue  # an existing day keeps its film
        d = start + datetime.timedelta(days=n)
        t, roll, q = theme(d), rng.random(), None
        if t == "halloween":
            if d.day >= 25 or roll < 0.6:
                q = pick(n, pools["scary"], 40)
            elif roll < 0.85:
                q = pick(n, pools["tense"], 60)
        elif t == "christmas":
            if d.day >= 15 and roll < 0.6:
                q = pick(n, pools["christmas"], 20)
            if q is None and roll < 0.85:
                q = pick(n, pools["joyful"], 80)
        elif t == "love":
            if d.day == 14 or roll < 0.75:
                q = pick(n, pools["love"], 40)
        elif t == "fools":
            q = pick(n, pools["comedy"], 40)
        elif t in ("oscars", "cannes"):
            if roll < 0.5:
                q = pick(n, pools[t], 20)
        elif t == "summer":
            if roll < 0.5:
                q = pick(n, pools["summer"], 80)
        elif surprise_day(n):
            q = pick(n, pools["old" if roll < 0.5 else "rare"], 60)
        q = q or pick(n, everyday, 150) or pick(n, known, 150)
        if q is None:  # every film has had its day: they come round again
            used = {x for x in daily[max(0, n - 365):n] if x}
            q = pick(n, everyday, 150)
        daily[n] = q
    return daily


def animation_days(daily, films, xmas, first_free):
    """One ordinary day in ANIM_EVERY from `first_free` on goes to an animated film (themed days and days
    of recent films keep theirs): used once, when the animated films joined the catalogue."""
    start = datetime.date.fromisoformat(START)
    anim = {x["id"] for x in films if "animation" in x["g"]}
    pool = [x["id"] for x in films if x["id"] in anim and x["id"] not in xmas and "_" not in x["id"]
            and "documentary" not in x["g"] and x["y"] >= ANSWER_FROM and len(x["c"]) >= 2 and released(x)]
    used = set(daily)
    rng = random.Random(2026 + first_free)
    days, count = [], 0
    for n in range(first_free, len(daily)):
        if theme(start + datetime.timedelta(days=n)) or "_" in (daily[n] or ""):
            continue
        count += 1
        if count % ANIM_EVERY == 0 and daily[n] not in anim:
            days.append(n)
    # The best-known animated films not planned yet (Toy Story, Chihiro, Totoro…), in random order
    chosen = [q for q in pool if q not in used][:len(days)]
    rng.shuffle(chosen)
    for n, q in zip(days, chosen):
        daily[n] = q
    changed = len(chosen)
    print(changed, "days given to animated films")
    return daily


def classic_days(daily, films, xmas, first_free):
    """The best-known animated classics before ANSWER_FROM (Snow White, Bambi, The Jungle Book…), spread over
    the year from CLASSICS_FROM on, on ordinary days that don't already have an animated film: used once."""
    start = datetime.date.fromisoformat(START)
    first = max(first_free, day_index(datetime.date.fromisoformat(CLASSICS_FROM)))
    used = set(daily)
    anim = {x["id"] for x in films if "animation" in x["g"]}
    classics = [x["id"] for x in films if x["id"] in anim and x["y"] < ANSWER_FROM and x["p"] >= CLASSIC_MIN_LINKS
                and len(x["c"]) >= 2 and x["id"] not in used and x["id"] not in xmas]
    days = [n for n in range(first, min(first + 365, len(daily)))
            if not theme(start + datetime.timedelta(days=n)) and "_" not in (daily[n] or "") and daily[n] not in anim]
    if not classics or not days:
        return daily
    rng = random.Random(1937 + first)
    rng.shuffle(classics)
    step = len(days) / len(classics)
    for i, q in enumerate(classics):
        daily[days[int(i * step + step / 2)]] = q
    print(len(classics), "days given to animated classics")
    return daily


# Films from the app's own listings join the game once they've left cinemas for a while
RECENT_CATS = {"B", "A", "C", "D", "T"}          # not documentaries, concerts, events or re-releases
RECENT_DELAY = 75                                 # days after the last screening (2 to 3 months)
RECENT_GAP = 12                                   # days between two of them at least
COUNTRY_ALIASES = {"USA": "United States", "UK": "United Kingdom"}


def recent_films(country_ids, today, keep=()):
    """Well-rated or very popular films from data/paris-cinema.json, with the day they may join.
    Films in `keep` (answers of days that can no longer change) stay even when a cinema shows them again."""
    app = load(DATA / "paris-cinema.json", {})
    box = load(DATA / "boxoffice.json", {})
    showing = set()
    for fid, s in (app.get("showtimes") or {}).items():
        if fid in keep:
            continue
        if any(day >= today.isoformat() for c in s.get("cinemas", []) for day in c.get("times", {})):
            showing.add(fid)
    out = []
    for f in app.get("films", []):
        if f.get("cat") not in RECENT_CATS or f["id"] in showing:
            continue
        weeks = (box.get(f["id"]) or {}).get("weeks") or []
        entries = weeks[-1][2] if weeks else 0
        good = (f.get("spect") or 0) >= 3.8 or (f.get("press") or 0) >= 4.0 or entries >= 1_000_000
        g = genres_from_text(f.get("genre") or "")
        d = [x.strip() for x in (f.get("dir") or "").split(",") if x.strip()]
        c = [x.strip() for x in (f.get("cast") or "").split(",") if x.strip()]
        if not good or not f.get("duration") or not f.get("poster") or not d or len(c) < 2 or not g or "documentary" in g:
            continue
        last = max([datetime.date.fromisoformat(w[0]) + datetime.timedelta(days=6) for w in weeks if w[1] > 0]
                   or [datetime.date.fromisoformat(f["date"]) + datetime.timedelta(days=56)])
        k = []
        for name in (f.get("origin") or "").split(","):
            q = country_ids.get(COUNTRY_ALIASES.get(name.strip(), name.strip()))
            if q and q not in k:
                k.append(q)
        item = {"id": f["id"], "t": f["title"], "e": f.get("orig") or f["title"], "y": int(f["date"][:4]),
                "m": f["duration"], "g": g, "d": d[:2], "c": c, "k": k[:2],
                "p": 30 + min(40, entries // 100_000), "i": f["poster"]}
        for key, src in (("r", "press"), ("a", "spect")):
            if f.get(src):
                item[key] = f[src]
        if entries:
            item["n"] = entries
        if f.get("lang"):
            item["l"] = f["lang"][:4]
        # A hit people liked takes an ordinary day; the others only a harder one, now and then
        liked = f.get("spect") or 0
        hit = entries >= 1_000_000 and liked >= 3.8
        out.append((item, last + datetime.timedelta(days=RECENT_DELAY), f.get("ac"), hit))
    return out


def genres_from_text(text):
    out = []
    for part in text.lower().replace("-", " ").split(","):
        for kw, g in RULES:
            if kw.replace("-", " ") in part.strip() and g not in out:
                out.append(g)
                break
    return out[:3]


def build(animation=False, classics=False, replan=False):
    raw = load(RAW, {})
    names, allo, facts_ = raw["names"], load(POSTERS, {}), load(FACTS, {})
    today = datetime.date.today()

    def name(q, lang="en"):
        n = names.get(q) or {}
        return n.get(lang) or n.get("en") or n.get("fr")

    stars = well_known(raw)
    films, countries, xmas, acs = [], {}, set(), set()
    for f in raw["films"].values():
        fr, en = f.get("fr") or f.get("en"), f.get("en") or f.get("fr")
        if not fr or not en or re.match(r"^Q\d+$", en) or not f["y"] or not (ANIM_FROM if f.get("anim") else 1975) <= f["y"] <= 2025:
            continue
        g = genres(f["gen"], names)
        if f.get("anim") and "animation" not in g:
            g = ["animation"] + g[:2]
        d = [x for x in (name(q) for q in f["dir"]) if x]
        # Every well-known actor (Wikidata doesn't keep billing order: the best-known first)
        c = list(dict.fromkeys(name(q) for q in stars[f["q"]]))
        # Wordless animated films (Flow, The Red Turtle) have no cast: they can be guessed, not answers
        if not f["m"] or not d or (len(c) < 2 and not f.get("anim")) or not g:
            continue
        k = []
        for q in f["ctry"]:
            if name(q, "fr") and name(q, "en"):
                countries[q] = [name(q, "fr"), name(q, "en")]
                k.append(q)
        item = {"id": f["q"], "t": fr, "e": en, "y": f["y"], "m": f["m"], "g": g, "d": d[:2], "c": c,
                "k": k[:2], "p": f["links"]}
        a = allo.get(f["q"]) or {}
        if a.get("i"):
            item["i"] = a["i"]
        for key, src in (("r", "press"), ("a", "spect")):
            if a.get(src):
                item[key] = a[src]
        fx = facts_.get(f["q"]) or {}
        if fx.get("box"):
            item["b"] = fx["box"]
        if fx.get("aw"):
            item["w"] = sorted(set(fx["aw"]))
        if fx.get("l"):
            item["l"] = fx["l"][:4]
        gen_names = " ".join(((names.get(q) or {}).get("en") or "").lower() for q in f["gen"])
        if "christmas" in gen_names or XMAS_TITLE.search(f"{fr} {en}"):
            xmas.add(f["q"])
        if f.get("ac"):
            acs.add(f["ac"])
        films.append(item)
    films.sort(key=lambda x: -x["p"])

    # Recent films from the app's listings (not already in Wikidata's list)
    first_free = max(0, day_index(today) + 3)  # a margin for phones still on yesterday's list
    daily = load(DAILY, [])
    by_name = {v[1]: q for q, v in countries.items()}
    locked = {q for q in daily[:first_free] if q}  # a film back in a cinema keeps the day it already has
    recent = [(it, join, hit) for it, join, ac, hit in recent_films(by_name, today, locked)
              if not ac or ac not in acs]
    films += [it for it, *_ in recent]
    known = {x["id"] for x in films}

    # The plan: past days never change; days from `first_free` on may still be adjusted
    for n, q in enumerate(daily):
        if q not in known and n >= first_free:
            daily[n] = None  # a film that left the list: re-picked below
    if replan:
        daily = daily[:first_free]
    horizon = max(DAILY_COUNT, day_index(today) + 400)
    filled = plan_days(films, xmas, daily, horizon, load(IMDB, {}))
    if animation:
        filled = animation_days(filled, films, xmas, first_free)
    if classics:
        filled = classic_days(filled, films, xmas, first_free)
    lost = [q for q in filled[:first_free] if q not in known]
    if lost:
        print("WARNING: days already played whose film left the list:", lost)

    # Each recent hit takes an ordinary day once its time has come, at least RECENT_GAP days from another one
    start = datetime.date.fromisoformat(START)
    recent_ids = {it["id"] for it, *_ in recent}
    placed = [n for n, q in enumerate(filled) if q in recent_ids]
    for it, join, hit in sorted(recent, key=lambda r: r[1]):
        if not hit or it["id"] in filled:
            continue
        n = max(day_index(join), first_free)
        while n < len(filled) and (theme(start + datetime.timedelta(days=n)) or surprise_day(n)
                                   or any(abs(n - m) < RECENT_GAP for m in placed)):
            n += 1
        if n < len(filled):
            filled[n] = it["id"]
            placed.append(n)
    # The smaller ones: every other harder day goes to the most seen of the last six months
    for n in range(first_free, len(filled)):
        d = start + datetime.timedelta(days=n)
        if not surprise_day(n) or n // SURPRISE_EVERY % 2 or theme(d) or any(abs(n - m) < RECENT_GAP for m in placed):
            continue
        small = [it for it, join, hit in recent if not hit and it["id"] not in filled
                 and join <= d <= join + datetime.timedelta(days=180)]
        if small:
            filled[n] = max(small, key=lambda it: it.get("n", 0))["id"]
            placed.append(n)
    save(DAILY, filled)
    # The answers' synopses (a hint before giving up): Wikipedia's plot, or the app's own summary for recent films
    syn, details_ = load(SYNOPSES, {}), load(DATA / "details.json", {})
    planned = set(filled)
    for it in films:
        if it["id"] not in planned:
            continue
        if it["id"].startswith("Q"):
            sy = syn.get(it["id"]) or {}
            en, fr = sy.get("en"), sy.get("fr")
        else:
            d = details_.get(it["id"]) or {}
            en, fr = d.get("synopsis"), d.get("synopsisFr")
        if en:
            it["s"] = hide_title(en, it["t"], it["e"])
        if fr:
            it["sf"] = hide_title(fr, it["t"], it["e"])
    out = {"start": START, "built": datetime.datetime.now().isoformat(timespec="minutes"),
           "daily": filled, "films": films, "countries": countries,
           "faces": faces_of(films)}
    resets = load(RESETS, {})
    if resets:
        out["resets"] = resets
    save(OUT, out)
    save(DATA / "guess-films.json", out)  # what the app downloads, so new films arrive without an update
    print(len(films), "films,", len(filled), "days planned,", len(xmas), "Christmas films,",
          len(recent), "recent films,", len(placed), "of them planned,", sum(1 for x in films if "i" in x), "posters")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "ids":
        ids()
    elif cmd == "details":
        details()
    elif cmd == "casts":
        casts()
    elif cmd == "facts":
        facts()
    elif cmd == "imdb":
        imdb()
    elif cmd == "posters":
        posters(int(sys.argv[2]) if len(sys.argv) > 2 else 800)
    elif cmd == "faces":
        faces()
    elif cmd == "synopses":
        synopses()
    elif cmd == "animation":
        animation()
    elif cmd == "build":
        build(animation="--animation" in sys.argv, classics="--classics" in sys.argv,
              replan="--replan" in sys.argv)
    else:
        print(__doc__)
