#!/usr/bin/env python3
"""Posters for the films TMDB has none for, into data/found-posters.json.

  python3 scripts/posters.py            # look up the films still without one, then --apply
  python3 scripts/posters.py --fetch    # only look them up (every source at the same time)
  python3 scripts/posters.py --apply    # only write them into home-films.json, history.json and paris-cinema.json

In this order:
- hand: a TMDB poster chosen by hand, for titles worded differently (a programme takes the poster of one of its films);
- td: for the cinema lists, the film's own poster on TMDB, found by title and director;
- jw: JustWatch, in several countries' catalogues, by title, kept when its IMDb or TMDB id, its title, its year and its director agree;
- ac: AlloCiné's search page, kept when the title and the director agree;
- om: OMDb, by IMDb id (free key in .omdb-key, ignored by git, or OMDB_KEY; 1,000 look-ups a day);
- wp: the main picture of the film's Wikipedia page in any language (found by IMDb or TMDB id), when it's upright;
- still: a picture from the film on TMDB, when there is no poster anywhere.

data/found-posters.json: {key: {"hand": path, "td": path, "jw": id, "ac": url, "om": url, "wp": url, "still": path, "no": [sources whose picture was wrong],
"at": {source: day looked up}}}. The key is "tm<TMDB id>" for the films to watch at home, the film's id for the others.
A source that had nothing is asked again after RETRY days. A poster TMDB gets later goes first.
"""
import concurrent.futures
import datetime
import difflib
import hashlib
import json
import os
import re
import sys
import threading
import time
import unicodedata
import urllib.error
import urllib.parse
import urllib.request

import casts
import home
import tmdb
from allocine import ROOT, decode_link, get, text

DATA = ROOT / "data"
OUT = DATA / "found-posters.json"
RETRY = 60
OMDB_DAY = 950
SLOW = 6  # seconds between AlloCiné searches: it answers 429 to one every 2 seconds
COUNTRIES = (("FR", "fr"), ("US", "en"), ("GB", "en"), ("IN", "en"), ("DE", "de"))  # JustWatch catalogues
SOURCES = ("jw", "ac", "om", "wp", "still")
AGENT = {"User-Agent": "SlothCinema/1.0 (film app data script)"}
TODAY = datetime.date.today().isoformat()
_lock = threading.Lock()


def load(path, default):
    return json.loads(path.read_text(encoding="utf-8")) if path.exists() else default


def write(path, data, **kw):
    part = path.with_name(path.name + ".part")  # never half a file
    part.write_text(json.dumps(data, ensure_ascii=False, **(kw or {"separators": (",", ":")})), encoding="utf-8")
    part.replace(path)


def fold(s):
    """Lower case, no accents or punctuation, in any alphabet."""
    s = unicodedata.normalize("NFKD", (s or "").lower())
    return " ".join(re.sub(r"[^\w]+|_", " ", "".join(c for c in s if unicodedata.category(c) != "Mn")).split())


def ask(url, data=None, headers=None):
    """A JustWatch, Wikipedia or Wikidata answer, waiting as long as they say when we go too fast."""
    for attempt in range(6):
        try:
            return json.load(urllib.request.urlopen(urllib.request.Request(url, data=data, headers={**AGENT, **(headers or {})}), timeout=90))
        except urllib.error.HTTPError as ex:
            if ex.code not in (429, 502, 503, 504) or attempt == 5:
                raise
            wait = ex.headers.get("Retry-After") or ""
            time.sleep(min(int(wait) if wait.isdigit() else 0, 120) or 10 * (attempt + 1))
        except (urllib.error.URLError, TimeoutError, ConnectionError):  # a dropped connection
            if attempt == 5:
                raise
            time.sleep(2 * (attempt + 1))


def same_title(f, *names):
    ours, theirs = [fold(t) for t in (f["t"], f["o"]) if fold(t)], [fold(n) for n in names if fold(n)]
    return any(a == b or difflib.SequenceMatcher(None, a, b).ratio() >= 0.85 for a in ours for b in theirs)


def missing():
    """The films without a poster: {key, t, o, y, d, i, tm, ac}, best known first."""
    out = []
    for f in load(DATA / "home-films.json", {"films": []})["films"]:
        if not f.get("pt") and (not f.get("p") or f.get("px")) and f.get("tm"):
            out.append({"key": f"tm{f['tm']}", "t": f["t"], "o": f.get("o"), "y": f.get("y"), "d": f.get("d"),
                        "i": f.get("i"), "tm": f["tm"], "v": f.get("v") or 0})
    seen = set()
    for name in ("history.json", "paris-cinema.json"):
        for f in load(DATA / name, {"films": []})["films"]:
            if (not f.get("poster") or f.get("px")) and f["id"] not in seen:
                seen.add(f["id"])
                out.append({"key": f["id"], "t": f["title"], "o": f.get("orig"), "y": int(f["date"][:4]), "d": f.get("dir"),
                            "i": None, "tm": int(f["id"][2:]) if re.fullmatch(r"tm\d+", f["id"]) else None, "v": 10 ** 9, "date": f["date"]})
    return sorted(out, key=lambda f: -f["v"])


# MARK: - Sources: each yields (film, value or None)

def justwatch(films):
    """Country by country: a film with no poster in the French catalogue often has one in another."""
    left = [f for f in films if f["tm"]]
    for country, lang in COUNTRIES:
        rest = []
        for f, hit in justwatch_in(country, lang, left):
            if hit:
                yield f, hit
            else:
                rest.append(f)
        left = rest
    yield from ((f, None) for f in left)


def justwatch_in(country, lang, films):
    for n in range(0, len(films), 12):
        part = films[n:n + 12]
        q = " ".join(f"""a{k}: popularTitles(country: {country}, first: 5, filter: {{searchQuery: $q{k}, objectTypes: [MOVIE]}}) {{
 edges {{ node {{ ... on Movie {{ content(country: {country}, language: "{lang}") {{ title originalTitle originalReleaseYear posterUrl
 credits {{ role name }} externalIds {{ imdbId tmdbId }} }} }} }} }} }}""" for k in range(len(part)))
        names = [f["t"] if country == "FR" else f["o"] or f["t"] for f in part]
        body = {"query": "query(" + ",".join(f"$q{k}: String!" for k in range(len(part))) + ") {" + q + "}",
                "variables": {f"q{k}": t for k, t in enumerate(names)}}
        data = ask(home.JW, json.dumps(body).encode(), {"Content-Type": "application/json"})["data"]
        for k, f in enumerate(part):
            hit = None
            for e in data[f"a{k}"]["edges"]:
                c = e["node"]["content"]
                ours = {fold(d) for d in re.split(r"[,/]", f["d"] or "")} - {""}
                theirs = {fold(p["name"]) for p in c.get("credits") or [] if p.get("role") == "DIRECTOR"}
                x, m = c.get("externalIds") or {}, re.search(r"/poster/(\d+)/", c.get("posterUrl") or "")
                imdb = bool(f["i"]) and x.get("imdbId") == f["i"]
                if not m or not (imdb or str(x.get("tmdbId")) == str(f["tm"])):
                    continue
                if ours and theirs and not ours & theirs:  # its ids are sometimes another film's of the same title
                    continue
                if (same_title(f, c.get("title"), c.get("originalTitle")) or (imdb and ours & theirs)) \
                        and abs((c.get("originalReleaseYear") or 0) - (f["y"] or 0)) <= 2:
                    hit = int(m.group(1))
                    break
            yield f, hit
        time.sleep(home.PAUSE)


def allocine(films):
    for f in films:
        directors, hit = {fold(d) for d in re.split(r"[,/]", f["d"] or "")} - {""}, None
        names = [t for t in dict.fromkeys((f["t"], f["o"])) if t and re.search(r"[A-Za-z]", t)] if directors else []
        for name in names:
            try:
                page = get("https://www.allocine.fr/rechercher/movie/?q=" + urllib.parse.quote(name))
            except urllib.error.HTTPError as ex:
                if ex.code != 400:  # 400: a title it can't search, such as one partly in Bengali
                    raise
                page = ""
            for card in page.split('<div class="card entity-card')[1:]:
                pic = re.search(r'thumbnail-img[^>]*src="(https://[^"]*acsta\.net/[^"]+)"', card)
                title = re.search(r'meta-title-link">(.*?)</span>', card, re.S)
                by = re.search(r'meta-body-direction[^>]*>(.*?)</div>', card, re.S)
                if not (pic and title and by) or "empty" in pic.group(1):
                    continue
                title = text(title.group(1))
                theirs = {fold(d) for d in re.sub(r"^De\s+", "", re.sub(r"\s+", " ", text(by.group(1)))).split(",")}
                if directors & theirs and same_title(f, title, re.sub(r"\s*\(.*\)\s*$", "", title), *re.findall(r"\((.*?)\)", title)):
                    hit = pic.group(1)
                    break
            time.sleep(SLOW)
            if hit:
                break
        yield f, hit


def wikipedia(films):
    films, pages = [f for f in films if f["tm"]], {}  # {key: {language: article}}
    for prop, field in (("P345", "i"), ("P4947", "tm")):
        by = {str(f[field]): f["key"] for f in films if f[field]}
        ids = list(by)
        for n in range(0, len(ids), 300):
            q = """SELECT ?k ?page WHERE { VALUES ?k { %s } ?film wdt:%s ?k . ?page schema:about ?film .
 FILTER(CONTAINS(STR(?page), ".wikipedia.org/")) }""" % (" ".join(f'"{i}"' for i in ids[n:n + 300]), prop)
            for r in ask("https://query.wikidata.org/sparql",
                         urllib.parse.urlencode({"query": q, "format": "json"}).encode())["results"]["bindings"]:
                lang, name = re.match(r"https://([^.]+)\.wikipedia\.org/wiki/(.+)", r["page"]["value"]).groups()
                pages.setdefault(by[r["k"]["value"]], {})[lang] = urllib.parse.unquote(name).replace("_", " ")
            time.sleep(1)
    found, langs = {}, {}
    for k, v in pages.items():
        for lang, name in v.items():
            langs.setdefault(lang, []).append((name, k))
    for lang in sorted(langs, key=lambda x: (x != "fr", x != "en", x)):
        todo = [(n, k) for n, k in langs[lang] if k not in found]
        for n in range(0, len(todo), 50):
            part = dict(todo[n:n + 50])
            q = {"action": "query", "format": "json", "formatversion": 2, "prop": "pageimages", "piprop": "thumbnail|name",
                 "pithumbsize": 330, "pilimit": 50, "pilicense": "any", "titles": "|".join(part)}
            data = ask(f"https://{lang}.wikipedia.org/w/api.php?{urllib.parse.urlencode(q)}").get("query", {})
            back = {x["to"]: x["from"] for x in data.get("normalized", [])}
            for p in data.get("pages", []):
                pic, k = p.get("thumbnail"), part.get(p["title"]) or part.get(back.get(p["title"]))
                if k and pic and pic["height"] >= 1.2 * pic["width"] and not p.get("pageimage", "").lower().endswith(".svg"):
                    found.setdefault(k, pic["source"].split("?")[0])
            time.sleep(1)
    for f in films:
        yield f, found.get(f["key"])


def live(url):
    try:
        return urllib.request.urlopen(urllib.request.Request(url, method="HEAD", headers=AGENT), timeout=20).status == 200
    except (urllib.error.URLError, TimeoutError, ConnectionError):
        return False


def omdb(films):
    path = ROOT / ".omdb-key"
    key = os.environ.get("OMDB_KEY") or (path.read_text().strip() if path.exists() else "")
    for f in [f for f in films if f["i"]][:OMDB_DAY] if key else []:
        try:
            m = ask("https://www.omdbapi.com/?" + urllib.parse.urlencode({"i": f["i"], "apikey": key}))
        except urllib.error.HTTPError as ex:  # the message only: never the address, which has the key
            print(f"om: refused ({ex.code}): bad key, or the day's look-ups are used up", file=sys.stderr, flush=True)
            return
        pic = m.get("Poster") or ""
        yield f, pic if pic.startswith("https://") and live(pic) else None  # half its links are dead
        time.sleep(0.2)


def find_any_year(f):
    """The TMDB id of a film with exactly this title and director, whatever its date: some reached France years late."""
    words = lambda name: " ".join(sorted(fold(name).split()))  # some have the family name first
    ours, titles = {words(d) for d in re.split(r"[,/]", f["d"] or "")} - {""}, [t for t in (f["t"], f["o"]) if fold(t)]
    for t in dict.fromkeys(titles) if ours else ():
        for h in (tmdb.get("/search/movie", query=t, language="fr-FR") or {}).get("results", []):
            if fold(h["title"]) != fold(t) != fold(h["original_title"]):
                continue
            crew = (tmdb.get(f"/movie/{h['id']}/credits") or {}).get("crew", [])
            if ours & {words(c["name"]) for c in crew if c.get("job") == "Director"}:
                return h["id"]
    return None


def identify(films):
    """The TMDB and IMDb numbers of the films of the cinema lists, by title and director: the other sources go by them."""
    def one(f):
        i = f["tm"] or casts.find({"titles": [f["t"], f["o"]], "dir": f["d"], "date": f["date"], "rep": False}) or find_any_year(f)
        m = (tmdb.get(f"/movie/{i}") or {}) if i else {}
        f["tm"], f["i"], f["pp"] = i, m.get("imdb_id"), m.get("poster_path")
    with concurrent.futures.ThreadPoolExecutor(tmdb.WORKERS) as pool:
        list(pool.map(one, films))


def stills(films):
    def one(f):
        if not f["tm"]:
            return None
        pics = (tmdb.get(f"/movie/{f['tm']}/images") or {}).get("backdrops") or []
        return max(pics, key=lambda p: (not p.get("iso_639_1"), p.get("vote_average") or 0))["file_path"] if pics else None
    with concurrent.futures.ThreadPoolExecutor(tmdb.WORKERS) as pool:
        yield from zip(films, pool.map(one, films))


def fetch():
    tmdb.KEY = tmdb.key()
    found, films = load(OUT, {}), missing()
    old = (datetime.date.today() - datetime.timedelta(days=RETRY)).isoformat()
    identify([f for f in films if f.get("date") and any(found.get(f["key"], {}).get("at", {}).get(s, "") <= old for s in SOURCES)])
    for f in films:
        if f.get("pp"):
            found.setdefault(f["key"], {}).setdefault("at", {})["td"] = TODAY
            found[f["key"]]["td"] = f["pp"]
    films = [f for f in films if not f.get("pp")]  # the others are looked up everywhere

    def run(name, source):
        todo = [f for f in films if not found.get(f["key"], {}).get(name)
                and found.get(f["key"], {}).get("at", {}).get(name, "") <= old]
        n = got = 0
        try:
            for n, (f, hit) in enumerate(source(todo), 1):
                with _lock:
                    e = found.setdefault(f["key"], {})
                    e.setdefault("at", {})[name] = TODAY
                    if hit and name not in e.get("no", []):
                        e[name] = hit
                        got += 1
                    if n % 50 == 0:
                        write(OUT, dict(sorted(found.items())), indent=0)
        except Exception as ex:  # what's left is looked up on the next run
            print(f"{name}: stopped, {type(ex).__name__} {ex}".replace(tmdb.KEY, "…"), file=sys.stderr, flush=True)
        print(f"{name}: {got} found, {n} of {len(todo)} films looked up", flush=True)

    with concurrent.futures.ThreadPoolExecutor(5) as pool:
        list(pool.map(run, SOURCES, (justwatch, allocine, omdb, wikipedia, stills)))
    write(OUT, dict(sorted(found.items())), indent=0)


# MARK: - Into the lists ("px" marks a poster from here, so a better one can still replace it)

def pick(e):
    return next(((s, e[s]) for s in ("hand", "td") + SOURCES if e.get(s) and s not in e.get("no", [])), (None, None))


def fill_home(films, found=None):
    found, n = load(OUT, {}) if found is None else found, 0
    for f in films:
        if f.pop("px", None):
            for k in ("pt", "p", "pu", "ps"):
                f.pop(k, None)
        if f.get("pt") or f.get("p") or not f.get("tm"):
            continue
        source, value = pick(found.get(f"tm{f['tm']}", {}))
        if source:
            f[{"hand": "pt", "td": "pt", "jw": "p", "still": "ps"}.get(source, "pu")] = value
            f["px"] = 1
            n += 1
    return n


def fill_listed(films, found=None):
    found, n = load(OUT, {}) if found is None else found, 0
    for f in films:
        if f.get("poster") and not f.get("px"):
            continue
        source, value = pick(found.get(f["id"], {}))
        if source:
            f["poster"] = (tmdb.IMG + "w342" + value if source in ("still", "hand", "td") else
                           f"https://images.justwatch.com/poster/{value}/s332/poster.jpg" if source == "jw" else value)
            f["px"] = 1
            n += 1
    return n


def apply():
    """Film by film, in the lists as they are: nothing else in them changes."""
    for name, fill in (("home-films.json", fill_home), ("history.json", fill_listed), ("paris-cinema.json", fill_listed)):
        d = load(DATA / name, {"films": []})
        n = fill(d["films"])
        if n and "digest" in d:  # the app only takes this list when its date is newer (same as build.py)
            body = {k: d[k] for k in ("format", "films", "showtimes", "cinemas", "boxoffice")}
            digest = hashlib.sha256(json.dumps(body, sort_keys=True, ensure_ascii=False).encode()).hexdigest()
            if digest != d["digest"]:
                d["digest"] = digest
                d["exportedAt"] = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        write(DATA / name, d)
        if name == "paris-cinema.json":
            write(ROOT / "ParisCinema" / name, d)  # the copy inside the app
        left = sum(1 for f in d["films"] if not any(f.get(k) for k in ("pt", "p", "pu", "ps", "poster")))
        print(f"{name}: {n} posters added, {left} of {len(d['films'])} films still without")


if __name__ == "__main__":
    if "--apply" not in sys.argv:
        fetch()
    if "--fetch" not in sys.argv:
        apply()
