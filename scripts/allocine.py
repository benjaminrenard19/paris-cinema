#!/usr/bin/env python3
"""Adds posters, press and audience ratings and running times to data/extras.json,
from AlloCiné's public weekly release pages and film pages.

  python3 scripts/allocine.py agenda 2026-12-02 2026-12-09   # those weeks
  python3 scripts/allocine.py agenda --missing 8             # the 8 weeks with most gaps
  python3 scripts/allocine.py durations 120                  # running times for up to 120 films
  python3 scripts/allocine.py languages 200                  # spoken languages for up to 200 films
  python3 scripts/allocine.py producers 150                  # production companies for up to 150 films
  python3 scripts/allocine.py theaters                       # session times at the cinemas in data/theaters.json
                                                             # (then a backfill of up to 40 films)
  python3 scripts/allocine.py backfill 60                    # posters and ratings still missing a week
                                                             # after release; films without a synopsis
                                                             # listed in data/synopses-todo.json

data/showtimes.json: {film id: {"week", "updatedAt", "cinemas": [{"name", "address",
                               "times": {"YYYY-MM-DD": ["HH:MM"]}}]}}
  Each cinema's public page lists that day's sessions. Earlier
  days are dropped, today's list is replaced, later days already collected are kept.

data/extras.json: {film id: {"ac": AlloCiné id, "poster": url, "press": 3.8, "spect": 4.0,
                              "duration": 157, "prod": "Palomar, StudioCanal", "checked": "YYYY-MM-DD"}}
Requests are spaced out (1.5 s) and use AlloCiné's ordinary public pages.
"""
import datetime
import difflib
import html
import json
import pathlib
import re
import sys
import time
import unicodedata
import urllib.error
import urllib.parse
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
EXTRAS = DATA / "extras.json"
UA = "Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15"
PAUSE = 1.5


def slug(s):
    s = unicodedata.normalize("NFD", str(s).lower())
    s = "".join(ch for ch in s if not 0x0300 <= ord(ch) <= 0x036F)
    return re.sub(r"[^a-z0-9]+", "-", s).strip("-")


def get(url, tries=5):
    """Fetches a public page, trying up to 5 times (2, 4, 8, 16 s apart)."""
    last = None
    for attempt in range(tries):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": UA, "Accept-Language": "fr-FR,fr;q=0.9"})
            with urllib.request.urlopen(req, timeout=30) as r:
                return r.read().decode("utf-8", "replace")
        except urllib.error.HTTPError as ex:
            if ex.code in (403, 404, 410):
                raise
            last = ex
        except Exception as ex:
            last = ex
        time.sleep(2 ** (attempt + 1))
    raise last


def text(s):
    return html.unescape(re.sub(r"<[^>]+>", "", s)).strip()


def note(card, label):
    m = re.search(label + r"\s*</span>.*?stareval-note[^>]*>\s*([\d,]+)\s*<", card, re.S)
    return float(m.group(1).replace(",", ".")) if m else None


def minutes(s):
    m = re.search(r"(\d+)h\s*(\d+)\s*min", s)
    if m:
        return int(m.group(1)) * 60 + int(m.group(2))
    m = re.search(r"\b(\d{2,3})\s*min\b", s)
    return int(m.group(1)) if m else None


def parse_agenda(page):
    cards = []
    for part in page.split('<li class="mdl">')[1:]:
        m = re.search(r'fichefilm_gen_cfilm=(\d+)\.html"[^>]*>(.*?)</a>', part, re.S)
        if not m:
            continue
        poster = None
        for p in re.findall(r'(?:data-src|src)="(https://[^"]*acsta\.net/[^"]+)"', part):
            if "empty" not in p and not p.endswith(".svg"):
                poster = p
                break
        orig = re.search(r'Titre original\s*</span>\s*<span[^>]*>(.*?)</span>', part, re.S)
        info = re.search(r'meta-body-info">(.*?)</div>', part, re.S)
        cards.append({
            "ac": int(m.group(1)), "title": text(m.group(2)), "orig": text(orig.group(1)) if orig else None,
            "poster": poster, "press": note(part, "Presse"), "spect": note(part, "Spectateurs"),
            "duration": minutes(text(info.group(1))) if info else None,
        })
    return cards


def week_films(week):
    path = DATA / "weeks" / f"{week}.json"
    if not path.exists():
        return []
    doc = json.loads(path.read_text(encoding="utf-8"))
    out = []
    for r in doc.get("films", []):
        if isinstance(r, list) and len(r) > 1:
            out.append((f"{r[0]}_{slug(r[1])}", str(r[1]), str(r[8]) if len(r) > 8 and r[8] else None))
    return out


def match(card, films):
    k = slug(card["title"])
    ko = slug(card["orig"]) if card["orig"] else None
    for fid, title, orig in films:
        if slug(title) == k or (ko and (slug(title) == ko or (orig and slug(orig) == ko))):
            return fid
    names = {slug(t): fid for fid, t, _ in films}
    close = difflib.get_close_matches(k, list(names), n=1, cutoff=0.86)
    return names[close[0]] if close else None


def load():
    try:
        return json.loads(EXTRAS.read_text(encoding="utf-8"))
    except FileNotFoundError:
        return {}


def save(extras):
    EXTRAS.write_text(json.dumps(dict(sorted(extras.items())), ensure_ascii=False, indent=1), encoding="utf-8")


def agenda(weeks):
    extras = load()
    today = datetime.date.today().isoformat()
    for w in weeks:
        films = week_films(w)
        if not films:
            continue
        found = 0
        for page_no in (1, 2, 3):
            url = f"https://www.allocine.fr/film/agenda/sem-{w}/" + (f"?page={page_no}" if page_no > 1 else "")
            try:
                page = get(url)
            except Exception as e:
                print(f"{w}: {e}", file=sys.stderr)
                break
            time.sleep(PAUSE)
            cards = parse_agenda(page)
            for c in cards:
                fid = match(c, films)
                if not fid:
                    continue
                e = extras.get(fid, {})
                e["ac"] = c["ac"]
                for key in ("poster", "press", "spect", "duration"):
                    if c[key] is not None:
                        e[key] = c[key]
                e["checked"] = today
                extras[fid] = e
                found += 1
            if f"?page={page_no + 1}" not in page:
                break
        print(f"{w}: {found}/{len(films)} films matched")
        save(extras)


def missing_weeks(n):
    extras = load()
    gaps = []
    for path in sorted((DATA / "weeks").glob("*.json")):
        films = week_films(path.stem)
        missing = sum(1 for fid, _, _ in films if not extras.get(fid, {}).get("poster"))
        if missing:
            gaps.append((missing, path.stem))
    gaps.sort(key=lambda g: (-g[0], g[1]), reverse=False)
    return [w for _, w in gaps[:n]]


def durations(limit):
    extras = load()
    todo = [fid for fid, e in extras.items() if e.get("ac") and not e.get("duration") and not e.get("noDuration")]
    todo.sort(reverse=True)  # most recent first
    done = 0
    for fid in todo[:limit]:
        e = extras[fid]
        try:
            page = get(f"https://www.allocine.fr/film/fichefilm_gen_cfilm={e['ac']}.html")
        except Exception as ex:
            print(f"{fid}: {ex}", file=sys.stderr)
            time.sleep(PAUSE)
            continue
        time.sleep(PAUSE)
        info = re.search(r'meta-body-info">(.*?)</div>', page, re.S)
        d = minutes(text(info.group(1))) if info else None
        if d and 30 <= d <= 400:
            e["duration"] = d
            done += 1
        else:
            e["noDuration"] = True
        if not e.get("poster"):
            m = re.search(r'thumbnail-img[^>]*src="(https://[^"]*acsta\.net/[^"]+)"', page)
            if m and "empty" not in m.group(1):
                e["poster"] = m.group(1)
        if languages(page):
            e["lang"] = languages(page)
        if done % 20 == 0:
            save(extras)
    save(extras)
    print(f"running times found for {done} of {min(limit, len(todo))} films")


def fill_languages(limit):
    """Languages for films that don't have them yet, most recent first."""
    extras = load()
    todo = sorted((fid for fid, e in extras.items() if e.get("ac") and "lang" not in e and not e.get("noLang")), reverse=True)
    done = 0
    for n, fid in enumerate(todo[:limit], 1):
        e = extras[fid]
        try:
            page = get(f"https://www.allocine.fr/film/fichefilm_gen_cfilm={e['ac']}.html")
        except Exception as ex:
            print(f"{fid}: {ex}", file=sys.stderr)
            time.sleep(PAUSE)
            continue
        time.sleep(PAUSE)
        langs = languages(page)
        if langs:
            e["lang"] = langs
            done += 1
        else:
            e["noLang"] = True
        if n % 20 == 0:
            save(extras)
    save(extras)
    print(f"languages found for {done} of {min(limit, len(todo))} films")


def production(page):
    """Production companies from a film's casting page ("Sociétés" section, role "Production"),
    or, when none is listed, the people credited as "Producteur", else "Producteur délégué" and so on."""
    rows = re.findall(r'md-table-row[^>]*>\s*<(?:span|a)[^>]*>(.*?)</(?:span|a)>\s*<span class="item light">(.*?)</span>', page, re.S)
    # (a row without a name of its own swallows the page up to the next one: only the last line is the name)
    names = lambda role: list(dict.fromkeys(text(n).splitlines()[-1].strip() for n, r in rows if text(r) == role and text(n)))
    for role in ("Production", "Coproduction", "Producteur", "Producteur délégué", "Coproducteur", "Producteur exécutif"):
        if names(role):
            return ", ".join(names(role)[:4])
    return None


def fill_producers(limit):
    """Producers for films that don't have them yet, upcoming and most recent releases first."""
    extras = load()
    today = datetime.date.today().isoformat()
    todo = [fid for fid, e in extras.items() if e.get("ac") and not e.get("prod") and e.get("noProd", "") < today]
    todo.sort(reverse=True)  # upcoming and most recent releases first
    done = 0
    for n, fid in enumerate(todo[:limit], 1):
        e = extras[fid]
        try:
            page = get(f"https://www.allocine.fr/film/fichefilm-{e['ac']}/casting/")
        except Exception as ex:
            print(f"{fid}: {ex}", file=sys.stderr)
            time.sleep(PAUSE)
            continue
        time.sleep(PAUSE)
        prod = production(page)
        if prod:
            e["prod"] = prod
            e.pop("noProd", None)
            done += 1
        else:
            # Often not listed before release: look again in a week
            e["noProd"] = (datetime.date.today() + datetime.timedelta(days=7)).isoformat()
        if n % 20 == 0:
            save(extras)
    save(extras)
    print(f"producers found for {done} of {min(limit, len(todo))} films")


THEATERS = DATA / "theaters.json"
REPERTORY = DATA / "repertory.json"
STRINGS = ROOT / "ParisCinema" / "fr.lproj" / "Data.strings"


def english_terms():
    """French genre and country names to the English ones the app translates."""
    out = {}
    for k, v in re.findall(r'^"(.+?)" = "(.+?)";', STRINGS.read_text(encoding="utf-8"), re.M):
        out.setdefault(v.lower(), k)
    out.update({"u.s.a.": "usa", "etats-unis": "usa", "états-unis": "usa", "royaume-uni": "uk",
                "allemagne de l'ouest": "west germany", "u.r.s.s.": "ussr", "science fiction": "sci-fi",
                "epouvante-horreur": "horror", "épouvante-horreur": "horror", "comédie dramatique": "comedy-drama",
                "évènement sportif": "sports event", "erotique": "erotic", "spectacle": "show", "péplum": "peplum",
                "web séries": "web series", "judiciaire": "courtroom", "classique": "classic", "dessin animé": "animation",
                "egypte": "egypt", "tchécoslovaquie": "czechoslovakia", "grande-bretagne": "uk", "bénin": "benin"})
    return out


def english(names, terms, countries=False):
    """"Drame, Comédie" -> "Drama, comedy"; "U.S.A., Italie" -> "USA, Italy"."""
    words = [terms.get(w.strip().lower(), w.strip().lower()) for w in names.split(",") if w.strip()]
    if not words:
        return None
    if countries:
        upper = {"usa", "uk", "ussr"}
        return ", ".join(w.upper() if w in upper else " ".join(x[:1].upper() + x[1:] for x in w.split(" ")) for w in words)
    out = ", ".join(words)
    return out[:1].upper() + out[1:]


# AlloCiné's language names (French) → ISO codes, which the app turns into a flag and a name
LANG_CODES = {
    "anglais": "en", "français": "fr", "francais": "fr", "espagnol": "es", "allemand": "de", "italien": "it",
    "japonais": "ja", "coréen": "ko", "mandarin": "zh", "chinois": "zh", "cantonais": "yue", "russe": "ru",
    "portugais": "pt", "arabe": "ar", "hindi": "hi", "turc": "tr", "persan": "fa", "farsi": "fa", "hébreu": "he",
    "polonais": "pl", "néerlandais": "nl", "flamand": "nl", "suédois": "sv", "danois": "da", "norvégien": "no",
    "finnois": "fi", "islandais": "is", "grec": "el", "roumain": "ro", "hongrois": "hu", "tchèque": "cs",
    "slovaque": "sk", "serbe": "sr", "croate": "hr", "bosniaque": "bs", "bulgare": "bg", "ukrainien": "uk",
    "géorgien": "ka", "arménien": "hy", "kurde": "ku", "thaï": "th", "thai": "th", "vietnamien": "vi",
    "indonésien": "id", "tagalog": "tl", "tamoul": "ta", "télougou": "te", "bengali": "bn", "ourdou": "ur",
    "wolof": "wo", "swahili": "sw", "amharique": "am", "berbère": "ber", "catalan": "ca", "basque": "eu",
    "breton": "br", "corse": "co", "occitan": "oc", "gallois": "cy", "irlandais": "ga", "latin": "la",
    "yiddish": "yi", "lituanien": "lt", "letton": "lv", "estonien": "et", "albanais": "sq", "macédonien": "mk",
    "slovène": "sl", "mongol": "mn", "tibétain": "bo", "khmer": "km", "langue des signes": "sgn", "créole": "ht",
}


def languages(page):
    """Languages spoken in the film, from the technical details of a film page ("Anglais, Espagnol")."""
    m = re.search(r'Langues?\s*</span>\s*<span[^>]*>(.*?)</span>', page, re.S)
    if not m:
        return []
    out = []
    for name in re.split(r"[,/]", re.sub(r"\s+", " ", text(m.group(1)))):
        code = LANG_CODES.get(name.strip().lower())
        if code and code not in out:
            out.append(code)
    return out


def film_page(ac, terms):
    """Poster, year, running time, director, genre, country and ratings from a film page.
    (No synopsis: synopses are short summaries written in our own words, in data/details.json.)"""
    page = get(f"https://www.allocine.fr/film/fichefilm_gen_cfilm={ac}.html")
    e = {}
    info = re.search(r'meta-body-info">(.*?)</div>', page, re.S)
    if info:
        parts = [p.strip() for p in re.sub(r"\s+", " ", text(info.group(1))).split("|")]
        d = minutes(" ".join(parts))
        if d and 30 <= d <= 400:
            e["duration"] = d
        if parts and not re.search(r"\d", parts[-1]):
            e["genre"] = english(parts[-1], terms)
    y = re.search(r'Année de production\s*</span>\s*<span[^>]*>\s*(\d{4})', page)
    if y:
        e["year"] = y.group(1)
    elif info and parts:
        y = re.search(r"\b(18|19|20)\d\d\b", parts[0])
        if y:
            e["year"] = y.group(0)
    m = re.search(r'meta-body-item meta-body-direction[^>]*>(.*?)</div>', page, re.S)
    if m:
        e["dir"] = re.sub(r"^De\s+", "", re.sub(r"\s+", " ", text(m.group(1)))).strip() or None
    m = re.search(r'meta-body-item meta-body-actor[^>]*>(.*?)</div>', page, re.S)
    if m:
        e["cast"] = re.sub(r"^Avec\s+", "", re.sub(r"\s+", " ", text(m.group(1)))).strip() or None
    m = re.search(r'Nationalit[ée]s?\s*</span>(.*?)</div>', page, re.S)
    if m:
        e["origin"] = english(re.sub(r"\s+", " ", text(m.group(1))), terms, countries=True)
    for key, label in (("press", "Presse"), ("spect", "Spectateurs")):
        v = note(page, label)
        if v and 0 < v <= 5:
            e[key] = v
    e["lang"] = languages(page)
    m = re.search(r'thumbnail-img[^>]*src="(https://[^"]*acsta\.net/[^"]+)"', page)
    if m and "empty" not in m.group(1):
        e["poster"] = m.group(1)
    return {k: v for k, v in e.items() if v}


def repertory(new, limit=80):
    """Adds the classics found on cinema pages to data/repertory.json, then fills in their details."""
    rep = json.loads(REPERTORY.read_text(encoding="utf-8")) if REPERTORY.exists() else {}
    for ac, title in new.items():
        rep.setdefault(f"rep-{ac}", {"ac": ac, "title": title})
    terms = english_terms()
    todo = [fid for fid, e in rep.items() if not e.get("checked")][:limit]
    for fid in todo:
        e = rep[fid]
        try:
            e.update(film_page(e["ac"], terms))
            e["checked"] = datetime.date.today().isoformat()
        except Exception as ex:
            print(f"{e.get('title')}: {ex}", file=sys.stderr)
        time.sleep(PAUSE)
    REPERTORY.write_text(json.dumps(dict(sorted(rep.items())), ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    print(f"data/repertory.json: {len(rep)} films ({len(new)} seen today, {len(todo)} looked up)")


def parse_theater(page):
    """[(AlloCiné film id, title, [(day, "HH:MM", version)])] from a cinema's public page."""
    import sessions
    out = []
    for part in page.split('class="card entity-card entity-card-list movie-card-theater')[1:]:
        m = re.search(r'fichefilm_gen_cfilm=(\d+)\.html"[^>]*>(.*?)</a>', part, re.S)
        if not m:
            continue
        found = []
        blocks = part.split('class="showtimes-version"')
        for block in blocks[1:] or [part]:
            label = re.search(r'<div class="text">(.*?)</div>', block, re.S)
            ver = sessions.version(text(label.group(1))) if label else None
            for day, hhmm in re.findall(r'data-showtime-time="(\d{4}-\d\d-\d\d)T(\d\d:\d\d)', block):
                found.append((day, hhmm, ver))
        if found:
            out.append((int(m.group(1)), text(m.group(2)), found))
    return out


def theaters():
    """Today's sessions from each cinema's public AlloCiné page. The coming days aren't on it: the page loads
    them from an address AlloCiné's robots.txt closes to robots, so they come from the cinemas' own websites."""
    import sessions
    col = sessions.Collector(sessions.Films())
    addresses = sessions.cinema_addresses()
    theaters_list = json.loads(THEATERS.read_text(encoding="utf-8"))
    for t in theaters_list:
        if t.get("address"):
            addresses.setdefault(t["name"], t["address"])
    today = datetime.date.today().isoformat()
    done, failed = [], []
    mk2 = {n for names in sessions.MK2.values() for n in ([names] if isinstance(names, str) else names.values())}
    known = {c["name"] for e in sessions.load_json(sessions.SHOWTIMES, {}).values() for c in e.get("cinemas") or []
             if (c.get("times") or {}).get(today)}
    for t in theaters_list:
        name = t["name"]
        if name in mk2 and name in known:
            continue      # read on mk2.com, which also tells Bibliothèque's two sites apart
        got = False
        for code in t["codes"]:
            try:
                page = get(f"https://www.allocine.fr/seance/salle_gen_csalle={code}.html")
            except Exception as ex:
                print(f"{name} ({code}): {ex}", file=sys.stderr)
                time.sleep(PAUSE)
                continue
            time.sleep(PAUSE)
            got = True
            for ac, title, found in parse_theater(page):
                for day, hhmm, ver in found:
                    col.add(name, day, hhmm, title=title, ac=ac, ver=ver)
        if got:
            done.append(name)
            col.cover(name, today)
        else:
            failed.append(name)
    print(f"{len(done)} cinemas read, {len(failed)} failed {failed if failed else ''}".rstrip())
    col.report("AlloCiné")
    repertory(col.new_rep)
    sessions.merge(col.scraped, col.covered, addresses, col.versions)
    backfill(40)


DETAILS = DATA / "details.json"
SYNOPSES_TODO = DATA / "synopses-todo.json"
BACKFILL_AFTER = 7  # days after release: by then AlloCiné normally has the poster and ratings


def decode_link(cls):
    """AlloCiné hides some links in a class: "ACr" + base64 of the path, with "ACr" scattered in it."""
    import base64
    try:
        return base64.b64decode(cls.replace("ACr", "") + "===").decode("utf-8", "ignore")
    except Exception:
        return ""


def search(title, date, orig=None):
    """AlloCiné id of a film from the public search page: same title (or original title),
    released within two months of `date`, or made in the year given as `orig` (re-releases)."""
    year = re.match(r"^(\d{4})", orig or "")
    wanted = {slug(title)} | ({slug(orig)} if orig and not year else set())
    day = datetime.date.fromisoformat(date)
    months = {m: i for i, m in enumerate(["janvier", "février", "mars", "avril", "mai", "juin", "juillet",
                                          "août", "septembre", "octobre", "novembre", "décembre"], 1)}
    made = range(int(year.group(1)), int(year.group(1)) + 3) if year else range(0)
    queries = [title] + ([orig] if orig and not year and slug(orig) != slug(title) else [])
    for query in queries:
        page = get("https://www.allocine.fr/rechercher/movie/?q=" + urllib.parse.quote(query))
        for card in page.split('<h2 class="meta-title">')[1:8]:
            link = re.search(r'class="(ACr[A-Za-z0-9+/=]+) meta-title-link">(.*?)</span>', card, re.S)
            ac = re.search(r"cfilm=(\d+)", decode_link(link.group(1))) if link else None
            if not ac:
                continue
            # "À bras-le-corps (Silent Rebellion)": the French title, then the original one
            name = text(link.group(2))
            names = {slug(name), slug(re.sub(r"\s*\(.*\)\s*$", "", name))} | {slug(x) for x in re.findall(r"\((.*?)\)", name)}
            if not names & wanted:
                continue
            d = re.search(r'class="date">\s*(\d{1,2})(?:er)?\s+(\S+)\s+(\d{4})', card)
            if d and months.get(d.group(2).lower()):
                released = datetime.date(int(d.group(3)), months[d.group(2).lower()], int(d.group(1)))
                if abs((released - day).days) <= 62 or released.year in made:
                    return int(ac.group(1))
            elif made and any(re.search(rf"\b{y}\b", card) for y in made):
                return int(ac.group(1))
        time.sleep(PAUSE)
    return None


def backfill(limit=60, today=None):
    """For films released more than a week ago that still have no poster or no ratings, reads their
    AlloCiné page again (finding the film by its title when we don't have its AlloCiné id yet) and
    adds whatever is now there. A film that is still missing something is looked at again a week
    later (a month later once it is three months old).

    Synopses are short summaries in our own words, so they can't be copied: films with none go to
    data/synopses-todo.json, with their AlloCiné page, for the daily run to write them into
    data/details.json ("synopsis" and "synopsisFr")."""
    today = today or datetime.date.today()
    cut = (today - datetime.timedelta(days=BACKFILL_AFTER)).isoformat()
    extras = load()
    rep = json.loads(REPERTORY.read_text(encoding="utf-8")) if REPERTORY.exists() else {}
    details = json.loads(DETAILS.read_text(encoding="utf-8")) if DETAILS.exists() else {}
    terms = english_terms()

    films = []  # (id, title, date, original title, record holding poster and ratings, synopsis in week file)
    for path in sorted((DATA / "weeks").glob("*.json")):
        for r in json.loads(path.read_text(encoding="utf-8")).get("films", []):
            if isinstance(r, list) and len(r) > 1 and str(r[0]) <= cut:
                fid = f"{r[0]}_{slug(r[1])}"
                orig = str(r[8]) if len(r) > 8 and r[8] else None
                films.append((fid, str(r[1]), str(r[0]), orig, extras.setdefault(fid, {}), len(r) > 10 and bool(r[10])))
    showing = set(json.loads((DATA / "showtimes.json").read_text(encoding="utf-8")))
    for fid, e in rep.items():  # classics: only those cinemas are showing, the others aren't in the app
        if e.get("checked") and e.get("title") and fid in showing:
            films.append((fid, e["title"], e["checked"], e.get("year"), e, False))

    def missing(e):
        return [k for k in ("poster", "press", "spect") if not e.get(k)]

    def due(e, date):
        last = e.get("backfilled")
        if not last:
            return True
        wait = 30 if date < (today - datetime.timedelta(days=90)).isoformat() else 7
        return last <= (today - datetime.timedelta(days=wait)).isoformat()

    todo = [f for f in films if missing(f[4]) and due(f[4], f[2])]
    todo.sort(key=lambda f: f[2], reverse=True)  # most recent first
    found = {"poster": 0, "press": 0, "spect": 0, "ids": 0}
    for n, (fid, title, date, orig, e, _) in enumerate(todo[:limit], 1):
        before = missing(e)
        try:
            if not e.get("ac"):
                ac = search(title, date, orig)
                time.sleep(PAUSE)
                if ac:
                    e["ac"] = ac
                    found["ids"] += 1
            if e.get("ac"):
                page = film_page(e["ac"], terms)
                time.sleep(PAUSE)
                for key in before:
                    if page.get(key):
                        e[key] = page[key]
                        found[key] += 1
                for key in ("duration", "lang"):
                    if page.get(key) and not e.get(key):
                        e[key] = page[key]
        except Exception as ex:
            print(f"{fid}: {ex}", file=sys.stderr)
            time.sleep(PAUSE)
        e["backfilled"] = today.isoformat()
        if n % 20 == 0:
            save(extras)
    for fid, *_ in films:  # films with nothing yet stay out of extras.json
        if extras.get(fid) == {}:
            del extras[fid]
    save(extras)
    if rep:
        REPERTORY.write_text(json.dumps(dict(sorted(rep.items())), ensure_ascii=False, indent=1) + "\n", encoding="utf-8")

    no_syn = []
    for fid, title, date, orig, e, in_week in films:
        if in_week or (details.get(fid) or {}).get("synopsis"):
            continue
        item = {"id": fid, "title": title, "date": date}
        if orig:
            item["orig"] = orig
        if e.get("ac"):
            item["allocine"] = f"https://www.allocine.fr/film/fichefilm_gen_cfilm={e['ac']}.html"
        no_syn.append(item)
    no_syn.sort(key=lambda x: x["date"], reverse=True)
    SYNOPSES_TODO.write_text(json.dumps(no_syn, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")

    left = sum(1 for f in films if missing(f[4]))
    print(f"backfill: {min(limit, len(todo))} of {len(todo)} films due looked up; found {found['ids']} AlloCiné ids, "
          f"{found['poster']} posters, {found['press']} press and {found['spect']} audience ratings; "
          f"{left} films still missing a poster or a rating; {len(no_syn)} synopses to write (data/synopses-todo.json)")


BOXOFFICE = DATA / "boxoffice.json"


def parse_boxoffice(page):
    """[[week start "YYYY-MM-DD", admissions that week, total so far]] from a film's public box-office page (France)."""
    import base64
    part = page.split("Box Office France", 1)[-1].split("</table>", 1)[0]
    weeks = []
    for row in re.findall(r"<tr class=\"responsive-table-row\">(.*?)</tr>", part, re.S):
        cells = re.findall(r"<td[^>]*>(.*?)</td>", row, re.S)
        if len(cells) < 3:
            continue
        m = re.search(r'class="(ACr[A-Za-z0-9+/=]+)', cells[0])
        start = None
        if m:
            try:
                path = base64.b64decode(m.group(1).replace("ACr", "") + "===").decode("utf-8", "ignore")
                d = re.search(r"sem-(\d{4}-\d\d-\d\d)", path)
                start = d.group(1) if d else None
            except Exception:
                start = None
        nums = [re.sub(r"\D", "", text(c)) for c in cells[1:3]]
        if start and all(nums):
            weeks.append([start, int(nums[0]), int(nums[1])])
    return weeks


def boxoffice(limit=400, recent_weeks=10):
    """France admissions week by week (CBO, via AlloCiné's public box-office pages) into data/boxoffice.json.
    Films out in the last `recent_weeks` weeks are read again every day; older ones once, then monthly if empty."""
    feed = json.loads((DATA / "paris-cinema.json").read_text(encoding="utf-8"))
    bo = json.loads(BOXOFFICE.read_text(encoding="utf-8")) if BOXOFFICE.exists() else {}
    today = datetime.date.today()
    recent = (today - datetime.timedelta(weeks=recent_weeks)).isoformat()
    todo = []
    for f in feed["films"]:
        if not f.get("ac") or f.get("rep") or f["date"] > today.isoformat() or f.get("cat") == "E":
            continue
        e = bo.get(f["id"], {})
        checked = e.get("checked", "")
        if f["date"] >= recent:
            due = checked < today.isoformat()
        elif e.get("weeks"):
            due = not checked
        else:
            due = checked < (today - datetime.timedelta(days=30)).isoformat()
        if due:
            todo.append(f)
    todo.sort(key=lambda f: f["date"], reverse=True)
    done = found = 0
    for f in todo[:limit]:
        try:
            page = get(f"https://www.allocine.fr/film/fichefilm-{f['ac']}/box-office/")
            weeks = parse_boxoffice(page)
            bo[f["id"]] = {"checked": today.isoformat(), "weeks": weeks}
            done += 1
            found += bool(weeks)
        except Exception as ex:
            print(f"{f['title']}: {ex}", file=sys.stderr)
        time.sleep(PAUSE)
        if done % 25 == 0:
            BOXOFFICE.write_text(json.dumps(dict(sorted(bo.items())), ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
    BOXOFFICE.write_text(json.dumps(dict(sorted(bo.items())), ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
    print(f"data/boxoffice.json: {done} films read, {found} with admissions ({len(todo) - done} left for next time)")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    cmd = sys.argv[1]
    if cmd == "agenda":
        if len(sys.argv) > 2 and sys.argv[2] == "--missing":
            agenda(missing_weeks(int(sys.argv[3]) if len(sys.argv) > 3 else 8))
        else:
            agenda(sys.argv[2:])
    elif cmd == "durations":
        durations(int(sys.argv[2]) if len(sys.argv) > 2 else 100)
    elif cmd == "languages":
        fill_languages(int(sys.argv[2]) if len(sys.argv) > 2 else 200)
    elif cmd == "producers":
        fill_producers(int(sys.argv[2]) if len(sys.argv) > 2 else 150)
    elif cmd == "theaters":
        theaters()
    elif cmd == "backfill":
        backfill(int(sys.argv[2]) if len(sys.argv) > 2 else 60)
    elif cmd == "boxoffice":
        boxoffice(int(sys.argv[2]) if len(sys.argv) > 2 else 400)
    else:
        print(__doc__)
