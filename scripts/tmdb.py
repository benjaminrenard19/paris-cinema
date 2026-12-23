#!/usr/bin/env python3
"""Films to watch at home, from TMDB's official API (The Movie Database), in place of JustWatch's.

    python3 scripts/tmdb.py              # newest year first, back to 1930; skips years read less than 6 days ago
    python3 scripts/tmdb.py 2026 2025    # only those years (read again even if recent)

Needs a TMDB API key (free, themoviedb.org › Settings › API): the TMDB_KEY environment variable, or the
file .tmdb-key at the root of the repo (ignored by git). Either the short "API key" or the long "API Read
Access Token" works.

For each year:
- the films, most voted first (TMDB's discover, 20 a page, at most 10,000 a list: a bigger year is read
  month by month), every film with at least MIN_VOTES votes;
- only the films you can watch in France: on a French platform, or released in French cinemas; before 1980,
  only the ones on a French platform (subscription, free, rent or buy);
- where they are in France: for each French platform, the films it has in a subscription, then free or with
  ads; then the ones that can be rented or bought. TMDB's platforms come from JustWatch;
- once per film, kept in data/home-tmdb-details.json: running time, director, cast, IMDb id, production
  companies (TMDB's text is never copied: synopses stay ours, in data/home-synopses.json);
- IMDb's rating and votes, from IMDb's own ratings file (datasets.imdbws.com, for personal and
  non-commercial use), downloaded again every week.

Years go into data/home-years-tmdb/<year>.json, then scripts/home.py builds data/home-films.json from them,
the same file as before: a film that was already in it keeps its id ("jw…") and poster,
and the platforms keep JustWatch's codes ("nfx", "dnp"…), so the app's lists and "My platforms" stay right.
New films get "tm<TMDB id>".
"""
import concurrent.futures
import datetime
import gzip
import json
import os
import pathlib
import re
import sys
import threading
import time
import urllib.error
import urllib.parse
import urllib.request

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import home  # noqa: E402
from allocine import ROOT  # noqa: E402

YEARS = ROOT / "data" / "home-years-tmdb"
DETAILS = ROOT / "data" / "home-tmdb-details.json"    # {TMDB id: {r, d, c, i, pc}}, kept between runs
RATINGS = ROOT / "data" / "imdb-ratings.tsv.gz"       # IMDb's ratings file, downloaded again every week
API = "https://api.themoviedb.org/3"
IMG = "https://image.tmdb.org/t/p/"
FIRST_YEAR = 1930
MIN_VOTES = 5
PLATFORMS_ONLY_BEFORE = 1980  # older films: only the ones on a French platform
NOT_ALONE = {"ctx"}           # Cultpix (exploitation and erotic films): not enough by itself for an older film
LIST_CAP = 10_000  # TMDB stops a list at 500 pages of 20
WORKERS = 8        # TMDB allows about 50 requests a second; we stay well under

# TMDB's genres, as the JustWatch codes the app already knows
GENRES = {28: "act", 12: "act", 16: "ani", 35: "cmy", 80: "crm", 99: "doc", 18: "drm", 10751: "fml", 14: "fnt",
          36: "hst", 27: "hrr", 10402: "msc", 9648: "trl", 10749: "rma", 878: "scf", 53: "trl", 10752: "war", 37: "wsn"}


def key():
    k = os.environ.get("TMDB_KEY") or ""
    f = ROOT / ".tmdb-key"
    if not k and f.exists():
        k = f.read_text().strip()
    if not k:
        sys.exit("No TMDB key: set TMDB_KEY or put it in .tmdb-key (themoviedb.org › Settings › API)")
    return k


KEY = None
_lock = threading.Lock()
_last = [0.0]
PACE = 0.04  # seconds between two requests, across threads


def get(path, **params):
    """One TMDB request, at most one every PACE seconds across threads, retried on errors and 429."""
    long_token = len(KEY) > 40
    if not long_token:
        params["api_key"] = KEY
    url = f"{API}{path}?{urllib.parse.urlencode(params)}"
    headers = {"Accept": "application/json", "User-Agent": "SlothCinema/1.0 (film app data script)"}
    if long_token:
        headers["Authorization"] = f"Bearer {KEY}"
    for attempt in range(6):
        with _lock:
            wait = _last[0] + PACE - time.time()
            if wait > 0:
                time.sleep(wait)
            _last[0] = time.time()
        try:
            return json.load(urllib.request.urlopen(urllib.request.Request(url, headers=headers), timeout=60))
        except urllib.error.HTTPError as e:
            if e.code == 404:
                return None
            if e.code == 401:
                sys.exit("TMDB refused the key (401): check TMDB_KEY or .tmdb-key")
            if attempt == 5:
                raise
            time.sleep(10 * (attempt + 1) if e.code == 429 else 3 * (attempt + 1))
        except (urllib.error.URLError, TimeoutError, ValueError):
            if attempt == 5:
                raise
            time.sleep(3 * (attempt + 1))


def discover(year, **filters):
    """Every film of a list, page by page; a list over 10,000 is read month by month."""
    base = dict(include_adult="false", include_video="false", language="fr-FR", sort_by="vote_count.desc", **filters)
    first = get("/discover/movie", primary_release_year=year, page=1, **base)
    if not first:
        return []
    if first["total_results"] > LIST_CAP:
        out = []
        for m in range(1, 13):
            end = (datetime.date(year + (m == 12), m % 12 + 1, 1) - datetime.timedelta(days=1)).isoformat()
            out += pages({"primary_release_date.gte": f"{year}-{m:02d}-01", "primary_release_date.lte": end, **base})
        return out
    return first["results"] + pages({"primary_release_year": year, **base}, first["total_pages"], start=2)


def pages(params, total=None, start=1):
    out = []
    if total is None:
        first = get("/discover/movie", page=1, **params) or {"results": [], "total_pages": 0}
        out, total, start = first["results"], first["total_pages"], 2
    with concurrent.futures.ThreadPoolExecutor(WORKERS) as pool:
        for page in pool.map(lambda p: get("/discover/movie", page=p, **params), range(start, min(total, 500) + 1)):
            out += (page or {}).get("results", [])
    return out


# MARK: - Platforms in France, with JustWatch's codes

def norm(name):
    return re.sub(r"[^a-z0-9]", "", name.lower().replace("+", "plus"))


def providers():
    """[(TMDB id, code, name, logo)] for every platform TMDB knows in France."""
    known = {}
    if home.OUT.exists():
        for code, (name, _icon) in json.loads(home.OUT.read_text(encoding="utf-8"))["packages"].items():
            known.setdefault(norm(name), code)
    out = []
    for p in (get("/watch/providers/movie", watch_region="FR") or {}).get("results", []):
        n = norm(p["provider_name"])
        code = known.get(n) or known.get(n.removesuffix("plus")) or known.get(n + "plus") or f"t{p['provider_id']}"
        out.append((p["provider_id"], code, p["provider_name"].strip(), IMG + "w92" + p["logo_path"] if p.get("logo_path") else None))
    return out


# MARK: - Details, once per film

def details(ids):
    cache = json.loads(DETAILS.read_text(encoding="utf-8")) if DETAILS.exists() else {}
    todo = [i for i in ids if str(i) not in cache]

    def one(i):
        d = get(f"/movie/{i}", language="fr-FR", append_to_response="credits,external_ids")
        if not d:
            return i, {}
        crew = (d.get("credits") or {}).get("crew") or []
        cast = (d.get("credits") or {}).get("cast") or []
        e = {"r": d.get("runtime") or None, "i": (d.get("external_ids") or {}).get("imdb_id") or d.get("imdb_id"),
             "d": ", ".join([c["name"] for c in crew if c.get("job") == "Director"][:2]) or None,
             "c": ", ".join(c["name"] for c in cast[:3]) or None,
             "pc": [c["name"] for c in d.get("production_companies") or []][:3] or None}
        return i, {k: v for k, v in e.items() if v}

    done = 0
    with concurrent.futures.ThreadPoolExecutor(WORKERS) as pool:
        for i, e in pool.map(one, todo):
            cache[str(i)] = e
            done += 1
            if done % 2000 == 0:
                DETAILS.write_text(json.dumps(cache, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
                print(f"  details: {done} / {len(todo)}", flush=True)
    DETAILS.write_text(json.dumps(cache, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    return cache


# MARK: - IMDb ratings (IMDb's own file)

def imdb_ratings():
    fresh = RATINGS.exists() and time.time() - RATINGS.stat().st_mtime < 6 * 86400
    if not fresh:
        try:
            req = urllib.request.Request("https://datasets.imdbws.com/title.ratings.tsv.gz",
                                         headers={"User-Agent": "SlothCinema/1.0 (film app data script)"})
            RATINGS.write_bytes(urllib.request.urlopen(req, timeout=300).read())
        except (urllib.error.URLError, TimeoutError) as e:
            print(f"  IMDb ratings not downloaded ({e}): last week's are used", file=sys.stderr)
    out = {}
    if RATINGS.exists():
        with gzip.open(RATINGS, "rt", encoding="utf-8") as f:
            next(f)
            for line in f:
                t, score, votes = line.rstrip("\n").split("\t")
                out[t] = (float(score), int(votes))
    return out


# MARK: - A year

def offers(i, codes):
    """(subscription codes, free codes, can be rented or bought) in France for one film."""
    fr = ((get(f"/movie/{i}/watch/providers") or {}).get("results") or {}).get("FR") or {}
    sub = [codes[p["provider_id"]] for p in fr.get("flatrate") or [] if p.get("provider_id") in codes]
    free = [codes[p["provider_id"]] for p in (fr.get("free") or []) + (fr.get("ads") or []) if p.get("provider_id") in codes]
    sub = list(dict.fromkeys(sub))
    free = [c for c in dict.fromkeys(free) if c not in sub]
    return sub, free, bool(fr.get("rent") or fr.get("buy"))


KNOWN = None  # the app's films (released in French cinemas), by title and year


def in_france(f):
    """Watchable in France: on a French platform (subscription, free, rent or buy), or released in French
    cinemas (a film the app already knows). The others (never distributed here) stay out of the catalogue."""
    global KNOWN
    if f.get("w") or f.get("f") or f.get("rb"):
        return True
    if KNOWN is None:
        KNOWN = home.app_films()
    return home.match(f, KNOWN) is not None


def old_kept(f):
    """An older film stays if it can be rented or bought, or is on a platform other than the NOT_ALONE ones."""
    return bool(f.get("rb") or set(f.get("w", []) + f.get("f", [])) - NOT_ALONE)


def fetch_year(year, platforms):
    old = year < PLATFORMS_ONLY_BEFORE
    films = {} if old else {m["id"]: m for m in discover(year, **{"vote_count.gte": MIN_VOTES})}
    # Films with a subscription or free offer in France (however few votes): then exactly which platforms, film by film
    on = discover(year, watch_region="FR", with_watch_monetization_types="flatrate|free|ads")
    for m in on:
        films.setdefault(m["id"], m)
    to_rent = discover(year, watch_region="FR", with_watch_monetization_types="rent|buy")
    if old:
        for m in to_rent:
            films.setdefault(m["id"], m)
    rb = {m["id"] for m in to_rent}
    codes = {pid: code for pid, code, _name, _logo in platforms}
    sub, free = {}, {}
    with concurrent.futures.ThreadPoolExecutor(WORKERS) as pool:
        for m, (s, f, r) in zip(on, pool.map(lambda m: offers(m["id"], codes), on)):
            sub[m["id"]], free[m["id"]] = s, f
            if r:
                rb.add(m["id"])
    out = []
    for i, m in films.items():
        if (m.get("release_date") or "")[:4] != str(year):
            continue
        g = []
        for gid in m.get("genre_ids") or []:
            if GENRES.get(gid) and GENRES[gid] not in g:
                g.append(GENRES[gid])
        f = {"tm": i, "t": m.get("title"), "o": m.get("original_title"), "y": year, "g": g or None,
             "pt": m.get("poster_path"), "tv": m.get("vote_count") or None, "ts": m.get("vote_average") or None,
             "w": sub.get(i, []), "f": free.get(i, []), "rb": 1 if i in rb else None}
        if f["o"] == f["t"]:
            f["o"] = None
        f = {k: v for k, v in f.items() if v not in (None, "", [])}
        if old_kept(f) if old else in_france(f):
            out.append(f)
    return {"year": year, "fetchedAt": datetime.date.today().isoformat(), "total": len(out), "films": out}


def enrich(years_data, platforms):
    """Details, IMDb ratings, and what the JustWatch catalogue already had (id, poster). The page is TMDB's
    "where to watch" (some JustWatch pages were another film's)."""
    det = details([f["tm"] for y in years_data for f in y["films"]])
    ratings = imdb_ratings()
    old = {}
    if home.OUT.exists():
        for f in json.loads(home.OUT.read_text(encoding="utf-8"))["films"]:
            if f.get("i") and f.get("jw"):
                old[f["i"]] = f
    packages = {code: [name, logo] for _pid, code, name, logo in platforms}
    for y in years_data:
        y["packages"] = packages
        for f in y["films"]:
            d = det.get(str(f["tm"]), {})
            for k in ("r", "d", "c", "i"):
                if d.get(k):
                    f[k] = d[k]
            if d.get("pc"):
                f["pc"] = ", ".join(d["pc"])
            if f.get("i") in ratings:
                f["s"], f["v"] = ratings[f["i"]]
            was = old.get(f.get("i"))
            if was:
                for k in ("jw", "p"):
                    if was.get(k):
                        f[k] = was[k]


def main():
    global KEY
    KEY = key()
    asked = [int(a) for a in sys.argv[1:]]
    years = asked or list(range(datetime.date.today().year, FIRST_YEAR - 1, -1))
    YEARS.mkdir(parents=True, exist_ok=True)
    fresh = (datetime.date.today() - datetime.timedelta(days=6)).isoformat()
    platforms = providers()
    print(f"{len(platforms)} platforms in France", flush=True)
    for year in years:
        path = YEARS / f"{year}.json"
        if not asked and path.exists() and json.loads(path.read_text(encoding="utf-8"))["fetchedAt"] > fresh:
            continue
        try:
            data = fetch_year(year, platforms)
        except Exception as e:  # keep going; the year is read on the next run
            print(f"{year}: {e}", file=sys.stderr)
            continue
        path.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
        on = sum(1 for f in data["films"] if f.get("w") or f.get("f"))
        print(f"{year}: {len(data['films'])} films, {on} on a subscription or free platform", flush=True)
    every = [json.loads(p.read_text(encoding="utf-8")) for p in sorted(YEARS.glob("*.json"), reverse=True)]
    enrich(every, platforms)
    for y in every:
        (YEARS / f"{y['year']}.json").write_text(json.dumps(y, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    home.YEARS = YEARS
    home.assemble()


if __name__ == "__main__":
    main()
