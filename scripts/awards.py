#!/usr/bin/env python3
"""Builds data/awards.json: the César and the Oscars of the coming season, their nominees and winners,
cross-checked between several sources, matched to the app's films, with where to watch them in France.

  python3 scripts/awards.py               the coming season (from 1 August: next year's ceremonies)
  python3 scripts/awards.py --year 2026   a given year's ceremonies (2026: the 51st César, the 98th Oscars)
  python3 scripts/awards.py --no-streaming   skip JustWatch (faster)

Sources, each turned into Wikidata ids so they can be compared whatever the language:
  1. Wikipedia in the ceremony's language (Oscars: English, César: French): the main list
  2. Wikipedia in the other language
  3. Wikidata statements "nominated for" (P1411) and "award received" (P166) qualified with the ceremony (P805)
A nominee is confirmed when two sources list it. What doesn't agree is written to data/awards-review.md.
Where to watch in France comes from JustWatch's public API.

The app downloads data/awards.json from GitHub (Awards.swift); a copy is kept in ParisCinema/awards.json
so a fresh build has it too.
"""
import datetime
import json
import pathlib
import re
import sys
import time
import unicodedata
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
OUT = DATA / "awards.json"
APP_COPY = ROOT / "ParisCinema" / "awards.json"
REVIEW = DATA / "awards-review.md"
UA = "SlothCinema-awards/1.0 (film data script)"

FR_MONTHS = ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août",
             "septembre", "octobre", "novembre", "décembre"]
EN_MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August",
             "September", "October", "November", "December"]


def ordinal_en(n):
    return f"{n}{'th' if 10 <= n % 100 <= 20 else {1: 'st', 2: 'nd', 3: 'rd'}.get(n % 10, 'th')}"


def ceremonies(year):
    """The two ceremonies held in `year`, with the defaults the pages may correct."""
    cesar_n, oscars_n = year - 1975, year - 1928
    return [
        {"key": f"cesar-{year}", "kind": "cesar", "number": cesar_n, "year": year,
         "main": ("fr", f"{cesar_n}e cérémonie des César"), "other": ("en", f"{ordinal_en(cesar_n)} César Awards"),
         # The defaults: last Friday of January, last Thursday of February, 21:00 in Paris
         "nominations": None, "date": None, "startTime": "21:00", "startOffset": None},
        {"key": f"oscars-{year}", "kind": "oscars", "number": oscars_n, "year": year,
         "main": ("en", f"{ordinal_en(oscars_n)} Academy Awards"), "other": ("fr", f"{oscars_n}e cérémonie des Oscars"),
         # The show starts at 4 pm in Los Angeles
         "nominations": None, "date": None, "startTime": "16:00", "startOffset": "LA"},
    ]


# Known dates (official announcements), used when the pages don't say
KNOWN = {
    "cesar-2027": {"nominations": "2027-01-22", "date": "2027-02-25"},
    "oscars-2027": {"nominations": "2027-01-21", "date": "2027-03-14"},
    "cesar-2026": {"nominations": "2026-01-28", "date": "2026-02-26"},
    "oscars-2026": {"nominations": "2026-01-22", "date": "2026-03-15"},
}


# MARK: - Fetching

def get_json(url, data=None, headers=None, tries=4):
    for i in range(tries):
        try:
            h = {"User-Agent": UA, "Accept": "application/json"}
            h.update(headers or {})
            req = urllib.request.Request(url, data=data, headers=h)
            with urllib.request.urlopen(req, timeout=40) as r:
                return json.loads(r.read().decode("utf-8"))
        except Exception as e:  # noqa: BLE001 - any network trouble: wait and retry
            if i == tries - 1:
                print(f"  ✗ {url[:90]}: {e}", file=sys.stderr)
                return None
            time.sleep(3 * (i + 1) * (5 if "429" in str(e) else 1))


def wikitext(lang, title):
    q = urllib.parse.urlencode({"action": "parse", "page": title, "prop": "wikitext", "format": "json",
                                "formatversion": 2, "redirects": 1})
    j = get_json(f"https://{lang}.wikipedia.org/w/api.php?{q}")
    if not j or "parse" not in j:
        return None
    return j["parse"]["wikitext"]


def qids(lang, titles):
    """Wikipedia article titles → Wikidata ids (redirects followed). Missing pages map to None."""
    out = {}
    titles = [t for t in dict.fromkeys(titles) if t]
    for i in range(0, len(titles), 50):
        chunk = titles[i:i + 50]
        q = urllib.parse.urlencode({"action": "query", "prop": "pageprops", "ppprop": "wikibase_item",
                                    "titles": "|".join(chunk), "redirects": 1, "format": "json", "formatversion": 2})
        j = get_json(f"https://{lang}.wikipedia.org/w/api.php?{q}") or {}
        query = j.get("query", {})
        alias = {}
        for kind in ("normalized", "redirects"):
            for n in query.get(kind, []):
                alias[n["from"]] = n["to"]
        found = {p["title"]: p.get("pageprops", {}).get("wikibase_item") for p in query.get("pages", [])}
        for t in chunk:
            name = t
            for _ in range(3):
                name = alias.get(name, name)
            out[t] = found.get(name)
    return out


def entities(ids):
    """Labels (fr, en), AlloCiné film id, IMDb id and year for Wikidata items."""
    out = {}
    ids = [i for i in dict.fromkeys(ids) if i and re.match(r"^Q\d+$", i)]
    for i in range(0, len(ids), 50):
        q = urllib.parse.urlencode({"action": "wbgetentities", "ids": "|".join(ids[i:i + 50]),
                                    "props": "labels|claims|sitelinks", "languages": "fr|en", "format": "json"})
        j = get_json(f"https://www.wikidata.org/w/api.php?{q}") or {}
        for qid, e in j.get("entities", {}).items():
            claims = e.get("claims", {})

            def first(p):
                for c in claims.get(p, []):
                    v = c.get("mainsnak", {}).get("datavalue", {}).get("value")
                    if v is not None:
                        return v
                return None

            date = first("P577")
            links = e.get("sitelinks", {})
            out[qid] = {
                "fr": e.get("labels", {}).get("fr", {}).get("value"),
                "en": e.get("labels", {}).get("en", {}).get("value"),
                "frwiki": links.get("frwiki", {}).get("title"),
                "enwiki": links.get("enwiki", {}).get("title"),
                "ac": first("P1265"),
                "imdb": first("P345"),
                "year": int(date["time"][1:5]) if isinstance(date, dict) and date.get("time") else None,
                # The portrait on Wikimedia Commons, for the faces on the ballot
                "image": first("P18"),
                "human": any(c.get("mainsnak", {}).get("datavalue", {}).get("value", {}).get("id") == "Q5"
                             for c in claims.get("P31", [])),
            }
    return out


PREFIXES = """PREFIX wd: <http://www.wikidata.org/entity/>
PREFIX p: <http://www.wikidata.org/prop/>
PREFIX ps: <http://www.wikidata.org/prop/statement/>
PREFIX pq: <http://www.wikidata.org/prop/qualifier/>
"""


def sparql(query):
    """Wikidata's query service, or QLever's copy of Wikidata when it refuses (it rate-limits often)."""
    for base, tries in (("https://query.wikidata.org/sparql?", 1), ("https://qlever.dev/api/wikidata?", 3)):
        q = urllib.parse.urlencode({"query": PREFIXES + query, "format": "json"})
        j = get_json(base + q, headers={"Accept": "application/sparql-results+json"}, tries=tries)
        if j is not None:
            return j.get("results", {}).get("bindings", [])
    return []


# MARK: - Reading the Wikipedia lists

LINK = re.compile(r"\[\[([^\]|]+)(?:\|([^\]]*))?\]\]")


def clean(s):
    """Wikitext → plain text."""
    s = re.sub(r"<ref[^>]*/>|<ref[^>]*>.*?</ref>", "", s, flags=re.S)
    s = re.sub(r"<small>.*?</small>", "", s, flags=re.S)
    s = re.sub(r"<[^>]+>", "", s)
    s = re.sub(r"\{\{(?:abbr|nowrap|lang)\|([^|}]*)(?:\|[^}]*)?\}\}", r"\1", s)
    s = re.sub(r"\{\{[^}]*\}\}", "", s)
    s = LINK.sub(lambda m: m.group(2) or m.group(1), s)
    s = s.replace("'''", "").replace("''", "").replace("‡", "")
    return re.sub(r"\s+", " ", s).strip(" ,;–-")


def italic_links(line):
    """Links shown in italics (''[[X]]'' or [[X|''Y'']]): the films."""
    out = []
    for m in LINK.finditer(line):
        before, after = line[max(0, m.start() - 2):m.start()], line[m.end():m.end() + 2]
        label = m.group(2) or ""
        if (before == "''" and after.startswith("''")) or label.startswith("''"):
            out.append((m.group(1).strip(), clean(label or m.group(1)), m.start()))
    return out


def parse_entry(line):
    """One nominee line → {film, filmLabel, who, whoLinks, winner}."""
    body = line.lstrip("*: ").strip()
    winner = "‡" in body
    films = italic_links(body)
    film, label, at = (films[0] if films else (None, None, None))
    if film is None:
        # A film without a link: the first text in italics
        m = re.search(r"''([^']+)''", body)
        label = clean(m.group(1)) if m else None
        at = m.start() if m else None
    before = body[:at] if at is not None else body
    # "X pour le rôle de Y dans" / "X – " / "X as Y": keep who
    who = clean(re.split(r"\s+pour\s+(?:le|les|la)\s+r[ôo]les?\b|\s+pour\s*$|\s+dans\s*$", before)[0])
    who = re.sub(r"\s+(pour|dans|from|for|in)$", "", who).strip(" –-:\"")
    # Links before "pour le rôle de": the character played (a real person, sometimes) is not the nominee
    named = re.split(r"\s+pour\s+(?:le|les|la)\s+r[ôo]les?\b", before)[0]
    who_links = [m.group(1).strip() for m in LINK.finditer(named) if not m.group(1).startswith(("Fichier:", "File:"))]
    if not who and at is not None and at > 0:
        who = None
    # Names after the film ("– produced by X, Y", "– X and Y"): only used to compare the sources
    # People linked after the film: the producers of a best film, a song's writers
    after_links = [m.group(1).strip() for m in LINK.finditer(body[at:]) if not m.group(1).startswith(("Fichier:", "File:"))][1:] \
        if at is not None and films else []
    after = clean(body[at:]) if at is not None else ""
    after = after.split("–", 1)[1] if "–" in after else ""
    after_names = [n for n in re.split(r",| et | and |produced by|directed by|produit par|réalisé par", after) if len(slug(n)) > 3]
    return {"film": film, "filmLabel": label, "who": who or None, "whoLinks": who_links, "winner": winner,
            "after": after_names, "afterLinks": after_links, "raw": body}


CATEGORY_TEMPLATE = re.compile(r"\{\{Award category\|[^|]*\|\s*\[\[([^\]|]+)\|?([^\]]*)\]\]")
CATEGORY_HEADING = re.compile(r"^={3,4}\s*(.+?)\s*={3,4}\s*$")


def parse_page(text):
    """Every category with its nominee lines, in page order: [{link, label, entries}]."""
    if not text:
        return []
    text = re.sub(r"<!--.*?-->", "", text, flags=re.S)
    cats, current = [], None
    # Only the part with the winners and nominees
    start = None
    for marker in ("==Winners and nominees", "== Winners and nominees", "== Palmarès", "==Palmarès",
                   "== Nominations et palmarès", "== Nominations", "== Winners", "==Nominees", "== Nominees"):
        i = text.find(marker)
        if i >= 0 and (start is None or i < start):
            start = i
    if start is None:
        return []
    for line in text[start:].split("\n"):
        line = line.rstrip()
        m = CATEGORY_TEMPLATE.search(line)
        h = CATEGORY_HEADING.match(line)
        if m:
            current = {"link": m.group(1).strip(), "label": clean(m.group(2) or m.group(1)), "lines": []}
            cats.append(current)
            continue
        if h:
            inner = h.group(1)
            lm = LINK.search(inner)
            if lm:
                current = {"link": lm.group(1).strip(), "label": clean(lm.group(2) or lm.group(1)), "lines": []}
                cats.append(current)
            else:
                current = None
            continue
        if re.match(r"^==[^=]", line):
            # A new main section (notes, statistics…): stop at the first one after some categories
            if len(cats) >= 5:
                break
            current = None
            continue
        if current is not None and line.startswith("*"):
            current["lines"].append(line)
        elif current is not None and line.startswith(("|-", "|}")):
            pass
    out = []
    for c in cats:
        # Honorary awards have no nominees to choose between
        if len(c["lines"]) < 2 or re.search(r"honneur|honorary|d'honneur", c["label"], re.I):
            continue
        levels = [len(l) - len(l.lstrip("*")) for l in c["lines"]]
        two_levels = 1 in levels and 2 in levels
        entries = []
        for line, lv in zip(c["lines"], levels):
            e = parse_entry(line)
            if lv > 2:
                continue
            # A single first-level line over second-level ones is the winner
            if two_levels and lv == 1 and levels.count(1) == 1:
                e["winner"] = True
            entries.append(e)
        out.append({"link": c["link"], "label": c["label"], "entries": entries})
    return out


def infobox_date(text, lang):
    if not text:
        return None
    if lang == "fr":
        m = re.search(r"\|\s*date\s*=\s*\{\{date\|(\d{1,2})(?:er)?\s+(\w+)\s+(\d{4})", text)
        if m and m.group(2).lower() in FR_MONTHS:
            return f"{m.group(3)}-{FR_MONTHS.index(m.group(2).lower()) + 1:02d}-{int(m.group(1)):02d}"
    else:
        m = re.search(r"\|\s*date\s*=\s*(\w+) (\d{1,2}), (\d{4})", text)
        if m and m.group(1) in EN_MONTHS:
            return f"{m.group(3)}-{EN_MONTHS.index(m.group(1)) + 1:02d}-{int(m.group(2)):02d}"
    return None


# MARK: - Matching with the app's films

def slug(s):
    s = unicodedata.normalize("NFD", str(s or "").lower())
    s = "".join(ch for ch in s if not 0x0300 <= ord(ch) <= 0x036F)
    return re.sub(r"[^a-z0-9]+", " ", s).strip()


def app_films():
    films = []
    for path in (DATA / "paris-cinema.json", DATA / "history.json"):
        try:
            films += json.loads(path.read_text(encoding="utf-8")).get("films", [])
        except FileNotFoundError:
            pass
    by_ac, by_title = {}, {}
    for f in films:
        if f.get("ac"):
            by_ac.setdefault(int(f["ac"]), f)
        for t in [f.get("title"), f.get("orig")] + (f.get("aka") or []):
            if t and not str(t).isdigit():
                by_title.setdefault(slug(t), []).append(f)
    return by_ac, by_title


def match_app(info, by_ac, by_title):
    if info.get("ac"):
        try:
            f = by_ac.get(int(info["ac"]))
            if f:
                return f
        except ValueError:
            pass
    for t in (info.get("fr"), info.get("en")):
        for f in by_title.get(slug(t), []):
            year = int(f["date"][:4]) if f.get("date") else None
            if not info.get("year") or not year or abs(year - info["year"]) <= 1:
                return f
    return None


# MARK: - Where to watch in France (JustWatch)

JW = "https://apis.justwatch.com/graphql"
JW_QUERY = """query S($q:String!){ popularTitles(country: FR, first: 5, filter:{searchQuery:$q, objectTypes:[MOVIE]}) {
 edges { node { content(country: FR, language: "fr") { title originalReleaseYear fullPath posterUrl externalIds { imdbId } }
 offers(country: FR, platform: WEB) { monetizationType package { clearName } standardWebURL } } } } }"""
KINDS = {"FLATRATE": "sub", "FREE": "free", "ADS": "free", "RENT": "rent", "BUY": "buy"}


def streaming(info):
    """[{name, type, url}] and a poster, for a film, checked against its IMDb id or year."""
    for q in [t for t in (info.get("fr"), info.get("en")) if t]:
        body = json.dumps({"query": JW_QUERY, "variables": {"q": q}}).encode()
        j = get_json(JW, data=body, headers={"Content-Type": "application/json"}) or {}
        edges = (((j.get("data") or {}).get("popularTitles") or {}).get("edges")) or []
        for e in edges:
            node = e.get("node") or {}
            c = node.get("content") or {}
            imdb = (c.get("externalIds") or {}).get("imdbId")
            same = (info.get("imdb") and imdb == info["imdb"]) or (
                not info.get("imdb") and slug(c.get("title")) == slug(q)
                and (not info.get("year") or abs((c.get("originalReleaseYear") or 0) - info["year"]) <= 1))
            if not same:
                continue
            offers, seen = [], set()
            for o in node.get("offers") or []:
                kind = KINDS.get(o.get("monetizationType"))
                name = ((o.get("package") or {}).get("clearName") or "").strip()
                if not kind or not name or (name, kind) in seen:
                    continue
                seen.add((name, kind))
                offers.append({"name": name, "type": kind, "url": o.get("standardWebURL")})
            order = {"free": 0, "sub": 1, "rent": 2, "buy": 3}
            offers.sort(key=lambda o: (order[o["type"]], o["name"].lower()))
            poster = c.get("posterUrl")
            poster = "https://images.justwatch.com" + poster.replace("{profile}", "s332").replace("{format}", "jpg") if poster else None
            return offers[:8], poster, "https://www.justwatch.com" + c["fullPath"] if c.get("fullPath") else None
        time.sleep(0.4)
    return [], None, None


# MARK: - Building a ceremony

def build(c, by_ac, by_title, with_streaming, review):
    main_lang, main_title = c["main"]
    other_lang, other_title = c["other"]
    print(f"▶ {c['key']}: {main_title} / {other_title}")
    main_text, other_text = wikitext(main_lang, main_title), wikitext(other_lang, other_title)
    main, other = parse_page(main_text), parse_page(other_text)
    print(f"  {main_lang}: {len(main)} categories · {other_lang}: {len(other)} categories")

    known = KNOWN.get(c["key"], {})
    date = infobox_date(main_text, main_lang) or infobox_date(other_text, other_lang) or known.get("date")
    nominations = known.get("nominations")

    # Every link → Wikidata id, per language
    def links(cats):
        out = set()
        for cat in cats:
            out.add(cat["link"])
            for e in cat["entries"]:
                if e["film"]:
                    out.add(e["film"])
                out.update(e["whoLinks"])
                out.update(e["afterLinks"])
        return out

    q_main = qids(main_lang, links(main) | {main_title})
    q_other = qids(other_lang, links(other) | {other_title})
    ceremony_q = q_main.get(main_title) or q_other.get(other_title)

    def keyed(cats, q):
        out = []
        for cat in cats:
            entries = []
            for e in cat["entries"]:
                ids = {q.get(e["film"])} if e["film"] else set()
                people = {q.get(l) for l in e["whoLinks"]} - {None}
                # Films and people without an article: their title or name, the same in both languages more often than not
                names = {"t:" + slug(e["filmLabel"])} if e["filmLabel"] else set()
                names |= {"p:" + slug(n) for n in re.split(r",| et | and ", e["who"] or "") + e["after"] if len(slug(n)) > 3}
                entries.append(dict(e, filmQ=q.get(e["film"]) if e["film"] else None,
                                    peopleQ=sorted(people), keys=(ids | people | names) - {None},
                                    afterQ=[q.get(l) for l in e["afterLinks"] if q.get(l)],
                                    whoQ=list(dict.fromkeys(q.get(l) for l in e["whoLinks"] if q.get(l)))))
            out.append({"q": q.get(cat["link"]), "label": cat["label"], "entries": entries})
        return out

    main_k, other_k = keyed(main, q_main), keyed(other, q_other)
    other_by_cat = {cat["q"]: cat for cat in other_k if cat["q"]}

    # Wikidata's own statements for this ceremony
    wd = {}
    if ceremony_q:
        rows = sparql(f"""SELECT ?who ?award ?work ?won WHERE {{
          {{ ?who p:P1411 ?st . ?st ps:P1411 ?award ; pq:P805 wd:{ceremony_q} . BIND(false AS ?won) }}
          UNION {{ ?who p:P166 ?st . ?st ps:P166 ?award ; pq:P805 wd:{ceremony_q} . BIND(true AS ?won) }}
          OPTIONAL {{ ?st pq:P1686 ?work }} }}""")
        for r in rows:
            award = r["award"]["value"].rsplit("/", 1)[-1]
            who = r["who"]["value"].rsplit("/", 1)[-1]
            work = r.get("work", {}).get("value", "").rsplit("/", 1)[-1] or None
            won = r.get("won", {}).get("value") == "true"
            wd.setdefault(award, []).append({"keys": {who, work} - {None}, "won": won})
    print(f"  wikidata: {sum(len(v) for v in wd.values())} statements" if ceremony_q else "  wikidata: no ceremony id")

    # Item details for every film and person
    all_q = set()
    for cat in main_k + other_k:
        for e in cat["entries"]:
            all_q.update(k for k in e["keys"] if k.startswith("Q"))
            all_q.update(e["afterQ"])
    ent = entities(sorted(all_q))

    start_utc = None
    if date:
        hh, mm = map(int, c["startTime"].split(":"))
        d = datetime.date.fromisoformat(date)
        if c["startOffset"] == "LA":
            # Los Angeles: summer time from the second Sunday of March
            second_sunday = min(x for x in (datetime.date(d.year, 3, k) for k in range(8, 15)) if x.weekday() == 6)
            offset = -7 if d >= second_sunday else -8
        else:
            # Paris: winter time until the last Sunday of March
            last_sunday = max(x for x in (datetime.date(d.year, 3, k) for k in range(25, 32)) if x.weekday() == 6)
            offset = 2 if d >= last_sunday else 1
        start_utc = (datetime.datetime(d.year, d.month, d.day, hh, mm) - datetime.timedelta(hours=offset))
    now = datetime.datetime.utcnow()
    night_over = start_utc is not None and now >= start_utc + datetime.timedelta(hours=3)

    films, categories, issues = {}, [], []
    for cat in main_k:
        twin = other_by_cat.get(cat["q"])
        wd_rows = wd.get(cat["q"], [])
        nominees = []
        for e in cat["entries"]:
            sources = 1
            twin_e = None
            if twin and e["keys"]:
                twin_e = next((t for t in twin["entries"] if t["keys"] & e["keys"]), None)
            if twin_e:
                sources += 1
            wd_e = next((r for r in wd_rows if r["keys"] & e["keys"]), None) if e["keys"] else None
            if wd_e:
                sources += 1
            wins = [e["winner"], bool(twin_e and twin_e["winner"]), bool(wd_e and wd_e["won"])]
            winner = sum(wins) >= 2 or (e["winner"] and night_over)
            fq = e["filmQ"]
            fid = fq or ("t:" + slug(e["filmLabel"])) if (fq or e["filmLabel"]) else None
            if fid and fid not in films:
                info = dict(ent.get(fq, {})) if fq else {}
                # The page's own title in each language wins over Wikidata's label
                main_label = e["filmLabel"]
                twin_label = twin_e["filmLabel"] if twin_e else None
                info[main_lang] = main_label or info.get(main_lang)
                info[other_lang] = twin_label or info.get(other_lang) or main_label
                films[fid] = info
            # Faces: the people named, or else those linked after the film (a best film's producers), with a portrait
            faces = []
            for pq in [pq for pq in e["whoQ"] if ent.get(pq, {}).get("human")] or [a for a in e["afterQ"] if ent.get(a, {}).get("human")]:
                p = ent.get(pq, {})
                name = p.get(main_lang) or p.get(other_lang)
                if name and p.get("image") and len(faces) < 4:
                    faces.append({"n": name, "p": "https://commons.wikimedia.org/wiki/Special:FilePath/"
                                  + urllib.parse.quote(p["image"].replace(" ", "_")) + "?width=240"})
            nominees.append({
                "film": fid,
                "who": e["who"],
                # The other language's way of writing it, for categories that name a song or a person
                "whoAlt": twin_e["who"] if twin_e and twin_e["who"] and twin_e["who"] != e["who"] else None,
                "winner": winner or None,
                "sources": sources,
                "faces": faces or None,
            })
            if sources < 2:
                issues.append(f"- {cat['label']}: **{e['who'] or ''} {('— ' + e['filmLabel']) if e['filmLabel'] else ''}** only on {main_lang} Wikipedia")
        if twin:
            for t in twin["entries"]:
                if t["keys"] and not any(t["keys"] & e["keys"] for e in cat["entries"]):
                    issues.append(f"- {cat['label']}: {other_lang} Wikipedia also lists **{t['who'] or ''} {t['filmLabel'] or ''}**")
        labels = {main_lang: cat["label"], other_lang: twin["label"] if twin else cat["label"]}
        categories.append({"id": cat["q"] or slug(cat["label"]), "en": labels["en"], "fr": labels["fr"], "nominees": nominees})

    # Films: the app's film, counts, posters, where to watch
    for fid, info in films.items():
        app = match_app(info, by_ac, by_title)
        noms = sum(1 for cat in categories for n in cat["nominees"] if n["film"] == fid)
        wins = sum(1 for cat in categories for n in cat["nominees"] if n["film"] == fid and n["winner"])
        row = {"fr": info.get("fr") or info.get("en"), "en": info.get("en") or info.get("fr"),
               "year": info.get("year"), "nominations": noms}
        if wins:
            row["wins"] = wins
        if app:
            row["app"] = app["id"]
            row["poster"] = app.get("poster")
        if info.get("ac"):
            row["ac"] = int(info["ac"]) if str(info["ac"]).isdigit() else None
        if info.get("imdb"):
            row["imdb"] = info["imdb"]
        if with_streaming:
            offers, poster, page = streaming(info)
            if offers:
                row["watch"] = offers
            if page:
                row["justwatch"] = page
            if poster and not row.get("poster"):
                row["poster"] = poster
        films[fid] = {k: v for k, v in row.items() if v is not None}

    announced = sum(len(cat["nominees"]) for cat in categories) >= 15
    out = {
        "key": c["key"], "kind": c["kind"], "number": c["number"], "year": c["year"],
        "nominations": nominations, "date": date,
        "start": start_utc.strftime("%Y-%m-%dT%H:%M:00Z") if start_utc else None,
        "announced": announced,
        "checked": {"sources": [f"{main_lang}.wikipedia", f"{other_lang}.wikipedia", "wikidata"],
                    "unconfirmed": len(issues)},
        "categories": categories if announced else [],
        "films": films if announced else {},
    }
    if announced:
        review.append(f"## {main_title}\n")
        review.extend(issues or ["Every nominee is listed by at least two sources. ✓"])
        review.append("")
    print(f"  {len(categories)} categories, {sum(len(x['nominees']) for x in categories)} nominees, "
          f"{len(films)} films, {len(issues)} to check")
    return out


def main():
    args = sys.argv[1:]
    with_streaming = "--no-streaming" not in args
    if "--year" in args:
        year = int(args[args.index("--year") + 1])
    else:
        today = datetime.date.today()
        year = today.year + 1 if today.month >= 8 else today.year
    by_ac, by_title = app_films()
    review = [f"# Awards: what to check ({datetime.date.today().isoformat()})\n",
              "Nominees found in only one source, or missing from the main list. Fix the page, or ignore.\n"]
    cer = [build(c, by_ac, by_title, with_streaming, review) for c in ceremonies(year)]
    # The calendars: César from its nominations to its night, Oscars from the next day to theirs
    cesar, oscars = cer[0], cer[1]
    if cesar["date"]:
        cesar["calendarFrom"] = cesar["nominations"] or (cesar["date"][:8] + "01")
        cesar["calendarTo"] = cesar["date"]
    if oscars["date"]:
        after = (datetime.date.fromisoformat(cesar["date"]) + datetime.timedelta(days=1)).isoformat() if cesar["date"] else None
        oscars["calendarFrom"] = after if after and after < oscars["date"] else oscars["date"][:8] + "01"
        oscars["calendarTo"] = oscars["date"]
    # The nominees' fun facts, written by hand (data/awards-facts.json), for a third of the calendar's doors
    facts_file = pathlib.Path(__file__).resolve().parent.parent / "data" / "awards-facts.json"
    hand = json.loads(facts_file.read_text(encoding="utf-8")) if facts_file.exists() else {}
    for c in cer:
        if c.get("announced") and hand.get(c["key"]):
            c["facts"] = hand[c["key"]]
    doc = {"format": 1, "updatedAt": datetime.datetime.utcnow().strftime("%Y-%m-%dT%H:%M:%SZ"), "ceremonies": cer}
    target = OUT if "--out" not in args else pathlib.Path(args[args.index("--out") + 1])
    target.write_text(json.dumps(doc, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    if target == OUT:
        APP_COPY.write_text(target.read_text(encoding="utf-8"), encoding="utf-8")
        REVIEW.write_text("\n".join(review) + "\n", encoding="utf-8")
    print(f"✓ {target.relative_to(ROOT) if target.is_relative_to(ROOT) else target}")


if __name__ == "__main__":
    main()
