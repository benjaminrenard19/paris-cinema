#!/usr/bin/env python3
"""Builds the film-of-the-day catalogue, ParisCinema/guess-films.json, from Wikidata (and AlloCiné posters).

  python3 scripts/guess_films.py ids          # well-known films from 1975 on (QLever's Wikidata mirror)
  python3 scripts/guess_films.py details      # year, length, genres, directors, cast, countries, AlloCiné id
  python3 scripts/guess_films.py facts        # worldwide box office and big awards (QLever)
  python3 scripts/guess_films.py posters 800  # AlloCiné posters and ratings for the 800 best-known films still missing one
  python3 scripts/guess_films.py synopses     # Wikipedia plot summaries of the planned answers (a hint before giving up)
  python3 scripts/guess_films.py build        # writes ParisCinema/guess-films.json

"Well known" means at least 30 Wikipedias have a page on the film. The films of the day are drawn at
random from the best-known ones (documentaries left out), film #1 on 2026-11-01, with seasons:
  - Feb 7-14 Valentine's week: romance        - Mar 1-15 Oscars: Best Picture winners
  - Apr 1: a comedy                            - May 12-25 Cannes: Palme d'Or winners
  - Jul-Aug summer: big crowd-pleasers         - Oct 17-31 Halloween: horror, thrillers, mysteries
  - Dec 1-25 Christmas: cheerful films, Christmas films from Dec 15 (and only in December)
Well-rated or very popular films from the app's own listings (data/paris-cinema.json) join about
2.5 months after their last screening, on ordinary days. The plan is kept in data/guess-daily.json:
days already past never change (unless replaced by hand: then list the day in data/guess-resets.json
so that every phone drops the game and the points already won that day). The list is also written to data/guess-films.json, which the app
downloads, so new films arrive without an app update.
"""
import datetime
import html
import json
import pathlib
import random
import re
import sys
import time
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
DAILY = DATA / "guess-daily.json"
RESETS = DATA / "guess-resets.json"  # day -> when its film was replaced: phones drop the games already played that day
SYNOPSES = DATA / "guess-synopses.json"  # plot summaries of the planned films, from Wikipedia (CC BY-SA)
OUT = ROOT / "ParisCinema" / "guess-films.json"
START = "2026-11-01"
DAILY_COUNT = 730
MIN_LINKS = 30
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


def ids():
    url = "https://qlever.dev/api/wikidata?" + urllib.parse.urlencode({"query": QUERY % MIN_LINKS})
    rows = fetch_json(url)["results"]["bindings"]
    out = {r["f"]["value"].rsplit("/", 1)[1]: int(r["links"]["value"]) for r in rows}
    save(IDS, out)
    print(len(out), "films")


FACTS_FILTER = """  ?f wdt:P31 wd:Q11424 . ?f wikibase:sitelinks ?l . ?f wdt:P577 ?d .
  FILTER(?l >= %d && ?d >= "1975-01-01T00:00:00Z"^^xsd:dateTime)"""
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


def facts():
    """Worldwide box office in US dollars and the big awards (Palme d'Or, Best Picture, César, Golden Bear)."""
    flt = FACTS_FILTER % MIN_LINKS
    out = {}
    rows = fetch_json("https://qlever.dev/api/wikidata?" + urllib.parse.urlencode({"query": BOX_QUERY % flt}))
    for r in rows["results"]["bindings"]:
        box = float(r["box"]["value"])
        if box >= 100_000:
            out.setdefault(r["f"]["value"].rsplit("/", 1)[1], {})["box"] = round(box)
    vals = " ".join("wd:" + q for q in AWARDS)
    rows = fetch_json("https://qlever.dev/api/wikidata?" + urllib.parse.urlencode({"query": AWARD_QUERY % (flt, vals)}))
    for r in rows["results"]["bindings"]:
        f = out.setdefault(r["f"]["value"].rsplit("/", 1)[1], {})
        f.setdefault("aw", []).append(AWARDS[r["a"]["value"].rsplit("/", 1)[1]])
    # Original languages, as ISO codes ("en", "fr"; three letters when there's no two-letter code)
    rows = fetch_json("https://qlever.dev/api/wikidata?" + urllib.parse.urlencode({"query": LANG_QUERY % flt}))
    for r in rows["results"]["bindings"]:
        code = (r.get("c1") or r.get("c3") or {}).get("value")
        if code:
            langs = out.setdefault(r["f"]["value"].rsplit("/", 1)[1], {}).setdefault("l", [])
            if code not in langs:
                langs.append(code)
    save(FACTS, out)
    print(sum(1 for v in out.values() if "box" in v), "box offices,", sum(1 for v in out.values() if "aw" in v), "award winners,",
          sum(1 for v in out.values() if "l" in v), "with languages")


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
            f = {"q": q, "fr": label(e, "fr"), "en": label(e, "en"), "y": min(years) if years else None,
                 "m": mins, "dir": claim_ids(cl, "P57")[:3], "cast": claim_ids(cl, "P161")[:15],
                 "gen": claim_ids(cl, "P136"), "ctry": claim_ids(cl, "P495")[:3], "ac": ac, "links": links[q]}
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
        rows = fetch_json("https://qlever.dev/api/wikidata?" + urllib.parse.urlencode({"query": SITELINK_QUERY % vals}),
                          )["results"]["bindings"]
        for r in rows:
            q = r["f"]["value"].rsplit("/", 1)[1]
            lang = "fr" if "fr.wikipedia" in r["site"]["value"] else "en"
            titles.setdefault(q, {})[lang] = r["t"]["value"]
    for n, q in enumerate(todo, 1):
        entry = {}
        for lang, title in (titles.get(q) or {}).items():
            url = f"https://{lang}.wikipedia.org/api/rest_v1/page/html/" + urllib.parse.quote(title.replace(" ", "_"), safe="")
            page = None
            for wait in (60, 180, 600):  # Wikipedia answers 429 when asked too often: wait and ask again
                try:
                    page = urllib.request.urlopen(urllib.request.Request(url, headers=HDR), timeout=60).read().decode()
                    break
                except Exception as ex:
                    print(q, lang, ex, file=sys.stderr, flush=True)
                    if "429" not in str(ex):
                        break
                    time.sleep(wait)
            if page is None:
                continue
            plot = plot_from_html(page, lang)
            if plot:
                entry[lang] = plot
            time.sleep(1.5)
        cache[q] = entry
        if n % 25 == 0:
            save(SYNOPSES, cache)
            print(" ", n, "done", flush=True)
    save(SYNOPSES, cache)
    print(sum(1 for v in cache.values() if v), "films with a synopsis")


def hide_title(text, *titles):
    """Hides the film's title (and each part of a two-part title) in its synopsis."""
    for t in sorted({x.strip() for t in titles if t for x in [t, *re.split(r"\s*[:–-]\s+", t)] if len(x.strip()) >= 3},
                    key=len, reverse=True):
        text = re.sub(r"(?<!\w)" + re.escape(t) + r"(?!\w)", "•••", text, flags=re.I)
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


def plan_days(films, xmas, daily, horizon):
    """One film per day from START up to `horizon` days: random among the best-known films, with
    seasons (see theme). Days that already have a film keep it; empty days (None) are filled."""
    daily = list(daily) + [None] * max(0, horizon - len(daily))
    rng = random.Random(1975 + sum(1 for q in daily if q))
    ranked = [x for x in films if "documentary" not in x["g"] and "_" not in x["id"]]  # Wikidata films, best-known first
    used = {q for q in daily if q}

    def pick(pool, among=150):
        free = [x["id"] for x in pool if x["id"] not in used]
        if not free:
            return None
        q = rng.choice(free[:among])  # stay among the better-known ones left
        used.add(q)
        return q

    def has(x, gs):
        return bool(gs & set(x["g"]))

    pools = {
        "scary": [x for x in ranked if has(x, {"horror"})],
        "tense": [x for x in ranked if has(x, {"thriller", "mystery"}) and not has(x, {"family", "animation"})],
        "joyful": [x for x in ranked if has(x, {"comedy", "family", "animation", "musical", "romance"})
                   and not has(x, GLOOMY)],
        "christmas": [x for x in ranked if x["id"] in xmas],
        "love": [x for x in ranked if has(x, {"romance"}) and not has(x, {"horror", "war"})],
        "oscars": [x for x in ranked if "oscar" in x.get("w", [])],
        "cannes": [x for x in ranked if "palme" in x.get("w", [])],
        "comedy": [x for x in ranked if has(x, {"comedy"}) and not has(x, GLOOMY)],
        "summer": [x for x in ranked if has(x, BLOCKBUSTER) and x.get("b", 0) >= 300_000_000],
        "everyday": [x for x in ranked[:1000] if x["id"] not in xmas],
    }
    start = datetime.date.fromisoformat(START)
    for n, planned in enumerate(daily):
        if planned:
            continue  # an existing day keeps its film
        d = start + datetime.timedelta(days=n)
        t, roll, q = theme(d), rng.random(), None
        if t == "halloween":
            if d.day >= 25 or roll < 0.6:
                q = pick(pools["scary"], 250)
            elif roll < 0.85:
                q = pick(pools["tense"])
        elif t == "christmas":
            if d.day >= 15 and roll < 0.6:
                q = pick(pools["christmas"], 400)
            if q is None and roll < 0.85:
                q = pick(pools["joyful"])
        elif t == "love":
            if d.day == 14 or roll < 0.75:
                q = pick(pools["love"])
        elif t == "fools":
            q = pick(pools["comedy"])
        elif t in ("oscars", "cannes"):
            if roll < 0.5:
                q = pick(pools[t], 400)
        elif t == "summer":
            if roll < 0.5:
                q = pick(pools["summer"], 300)
        q = q or pick(pools["everyday"]) or pick([x for x in ranked if x["id"] not in xmas], 10**6)
        if q is None:  # every film has had its day: they come round again
            used = {x for x in daily[max(0, n - 365):n] if x}
            q = pick(pools["everyday"]) or rng.choice(pools["everyday"])["id"]
        daily[n] = q
    return daily


# Films from the app's own listings join the game once they've left cinemas for a while
RECENT_CATS = {"B", "A", "C", "D", "T"}          # not documentaries, concerts, events or re-releases
RECENT_DELAY = 75                                 # days after the last screening (2 to 3 months)
COUNTRY_ALIASES = {"USA": "United States", "UK": "United Kingdom"}


def recent_films(country_ids, today):
    """Well-rated or very popular films from data/paris-cinema.json, with the day they may join."""
    app = load(DATA / "paris-cinema.json", {})
    box = load(DATA / "boxoffice.json", {})
    showing = set()
    for fid, s in (app.get("showtimes") or {}).items():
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
                "m": f["duration"], "g": g, "d": d[:2], "c": c[:6], "k": k[:2],
                "p": 30 + min(40, entries // 100_000), "i": f["poster"]}
        for key, src in (("r", "press"), ("a", "spect")):
            if f.get(src):
                item[key] = f[src]
        if entries:
            item["n"] = entries
        if f.get("lang"):
            item["l"] = f["lang"][:4]
        out.append((item, last + datetime.timedelta(days=RECENT_DELAY), f.get("ac")))
    return out


def genres_from_text(text):
    out = []
    for part in text.lower().replace("-", " ").split(","):
        for kw, g in RULES:
            if kw.replace("-", " ") in part.strip() and g not in out:
                out.append(g)
                break
    return out[:3]


def build():
    raw = load(RAW, {})
    names, allo, facts_ = raw["names"], load(POSTERS, {}), load(FACTS, {})
    today = datetime.date.today()

    def name(q, lang="en"):
        n = names.get(q) or {}
        return n.get(lang) or n.get("en") or n.get("fr")

    films, countries, xmas, acs = [], {}, set(), set()
    for f in raw["films"].values():
        fr, en = f.get("fr") or f.get("en"), f.get("en") or f.get("fr")
        if not fr or not en or re.match(r"^Q\d+$", en) or not f["y"] or not 1975 <= f["y"] <= 2025:
            continue
        g = genres(f["gen"], names)
        d = [x for x in (name(q) for q in f["dir"]) if x]
        # Wikidata doesn't keep billing order: the best-known actors first (stable for ties)
        cast = sorted(f["cast"], key=lambda q: -(names.get(q) or {}).get("n", 0))
        c = [x for x in (name(q) for q in cast) if x]
        if not f["m"] or not d or len(c) < 2 or not g:
            continue
        k = []
        for q in f["ctry"]:
            if name(q, "fr") and name(q, "en"):
                countries[q] = [name(q, "fr"), name(q, "en")]
                k.append(q)
        item = {"id": f["q"], "t": fr, "e": en, "y": f["y"], "m": f["m"], "g": g, "d": d[:2], "c": c[:6],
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
    by_name = {v[1]: q for q, v in countries.items()}
    recent = [(it, join) for it, join, ac in recent_films(by_name, today) if not ac or ac not in acs]
    films += [it for it, _ in recent]
    known = {x["id"] for x in films}

    # The plan: past days never change; days from `first_free` on may still be adjusted
    first_free = max(0, day_index(today) + 3)  # a margin for phones still on yesterday's list
    daily = load(DAILY, [])
    for n, q in enumerate(daily):
        if q not in known and n >= first_free:
            daily[n] = None  # a film that left the list: re-picked below
    horizon = max(DAILY_COUNT, day_index(today) + 400)
    filled = plan_days(films, xmas, daily, horizon)

    # Each recent film takes an ordinary day once its time has come, at least 4 days from another one
    start = datetime.date.fromisoformat(START)
    recent_ids = {it["id"] for it, _ in recent}
    placed = [n for n, q in enumerate(filled) if q in recent_ids]
    for it, join in sorted(recent, key=lambda r: r[1]):
        if it["id"] in filled:
            continue
        n = max(day_index(join), first_free)
        while n < len(filled) and (theme(start + datetime.timedelta(days=n))
                                   or any(abs(n - m) < 4 for m in placed)):
            n += 1
        if n < len(filled):
            filled[n] = it["id"]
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
           "daily": filled, "films": films, "countries": countries}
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
    elif cmd == "facts":
        facts()
    elif cmd == "posters":
        posters(int(sys.argv[2]) if len(sys.argv) > 2 else 800)
    elif cmd == "synopses":
        synopses()
    elif cmd == "build":
        build()
    else:
        print(__doc__)
