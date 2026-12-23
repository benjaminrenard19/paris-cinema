#!/usr/bin/env python3
"""Fun facts for the film pages, below the cast and producers: data/facts.json.

  python3 scripts/facts.py            # look up the films not looked up yet, then --build
  python3 scripts/facts.py --build    # only rewrite the file from what was already fetched
  python3 scripts/facts.py --todo 40  # the best-known films still without a hand-written story
  python3 scripts/facts.py --upcoming # the films coming to cinemas in the next WEEKS weeks still without one
  python3 scripts/facts.py --status   # what is left before the database is complete
  python3 scripts/facts.py --check    # each hand-written story next to what the film's Wikipedia page says

Two kinds, the stories first:
- data/facts-stories.json, written in our own words in English and French, never copied, no spoilers:
  {IMDb id, or the app's film id when it has none: {"e": emoji, "en", "fr", "k": [words the film's English Wikipedia page
   must have, close together, for the story to hold], "w": "fr" to look at the French page instead, "src": the address
   of the page it was read on, when it isn't Wikipedia}}
- prizes and nominations, the book it comes from, budget and box office, from Wikidata, found by IMDb, TMDB or
  AlloCiné id. Wikidata's lists of prizes have gaps, so a fact names prizes and never counts them.

data/facts.json (the copy built into the app is ParisCinema/facts.json):
  {"format": 1, "built", "films": {film id: [[emoji, English, French]]}}
What Wikidata answered stays in data/facts-wikidata.json (not in git); looked up again after RETRY days.
"""
import collections
import concurrent.futures
import datetime
import json
import math
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

from producers import DATA, ROOT, load, write

CACHE = DATA / "facts-wikidata.json"  # {"ids": {"P345:tt…": [day, Q-id or ""]}, "films": {Q: [day, [[role, value, person]], enwiki]}, "names": {Q: [en, fr]}}
PAGES = DATA / "facts-pages.json"
STORIES = DATA / "facts-stories.json"
RETRY, RECENT = 120, 14  # days; this year's films get their prizes as they come
AGENT = {"User-Agent": "SlothCinema/1.0 (film app data script)"}
KNOWN = 50_000  # the database is complete once every film with this many IMDb votes has a story
WEEKS = 8  # how far ahead --upcoming looks
FAMILIAR = 100_000  # IMDb votes of the films named as examples
NOT_ABOUT = {"Q488169", "Q93701", "Q29050314",  # films whose real person gives away the ending, then those not really about theirs
             "Q104007933", "Q110010607", "Q126041429", "Q159054", "Q1639118", "Q17515125", "Q314642", "Q471362", "Q536756"}
MOST = 3  # facts shown for one film
WORKERS = 4  # Wikidata allows 5 questions at once


def sparql(q):
    for attempt in range(5):
        try:
            req = urllib.request.Request("https://query.wikidata.org/sparql", headers=AGENT,
                                         data=urllib.parse.urlencode({"query": q, "format": "json"}).encode())
            rows = json.load(urllib.request.urlopen(req, timeout=90))["results"]["bindings"]
            time.sleep(0.5)
            return [{k: v["value"].removeprefix("http://www.wikidata.org/entity/") for k, v in r.items()} for r in rows]
        except Exception as e:
            print(f"  Wikidata retry ({e})", file=sys.stderr, flush=True)
            time.sleep(15 * (attempt + 1))
    return None


def films():
    """{film id: {"keys": [Wikidata property:id], "v": votes, "t", "y", "i"}}"""
    out, found = {}, load(DATA / "producers.json", {})
    for f in load(DATA / "home-films.json", {"films": []})["films"]:
        keys = [f"P345:{f['i']}"] if f.get("i") else []
        out[f["id"]] = {"keys": keys + ([f"P4947:{f['tm']}"] if f.get("tm") else []), "v": f.get("v") or 0,
                        "t": f["t"], "o": f.get("o"), "y": f.get("y"), "i": f.get("i"), "d": f.get("d")}
    for name in ("history.json", "paris-cinema.json"):
        for f in load(DATA / name, {"films": []})["films"]:
            e = out.setdefault(f["id"], {"keys": [], "v": 0, "t": f["title"], "o": f.get("orig"), "y": int(f["date"][:4]), "i": None, "d": f.get("dir")})
            if found.get(f["id"], {}).get("tm"):
                e["keys"].append(f"P4947:{found[f['id']]['tm']}")
            if f.get("ac"):
                e["keys"].append(f"P1265:{f['ac']}")
    return out


def ask(todo, size, question, cache, label):
    """(some of `todo`, Wikidata's rows) as they come, several questions at once. What fails waits for the next run."""
    parts = [todo[n:n + size] for n in range(0, len(todo), size)]
    with concurrent.futures.ThreadPoolExecutor(WORKERS) as pool:
        for n, (some, rows) in enumerate(zip(parts, pool.map(lambda p: sparql(question(p)), parts)), 1):
            if rows is not None:
                yield some, rows
            if n % 20 == 0:
                print(f"{label}: {n * size} / {len(todo)}", flush=True)
                save(cache)
    save(cache)


def fetch():
    cache = load(CACHE, {"ids": {}, "films": {}, "names": {}})
    today = datetime.date.today()
    ago = lambda d: str(today - datetime.timedelta(days=d))
    all_films = films()
    fresh = {k for f in all_films.values() if (f["y"] or 0) >= today.year - 1 for k in f["keys"]}
    stale = lambda e, new: not e or e[0] < ago(RECENT if new else RETRY)
    # 1. Which Wikidata page each film has: by its first id, and by the next one when that finds nothing
    for turn in range(3):
        todo = collections.defaultdict(set)
        for f in all_films.values():
            keys = list(dict.fromkeys(f["keys"]))
            if len(keys) <= turn or any(cache["ids"].get(k, ["", ""])[1] for k in keys):
                continue
            k = keys[turn]
            if stale(cache["ids"].get(k), k in fresh):
                todo[k.split(":")[0]].add(k)
        for prop, keys in todo.items():
            ids = lambda some: " ".join(f'"{k.split(":", 1)[1]}"' for k in some)
            for some, rows in ask(sorted(keys), 800, lambda p: f"SELECT ?id ?film WHERE {{ VALUES ?id {{ {ids(p)} }} ?film wdt:{prop} ?id }}", cache, prop):
                for k in some:
                    cache["ids"][k] = [str(today), ""]
                # Two pages with the same id (a film and its long version): the older page is the film's
                for r in sorted(rows, key=lambda r: -int(r["film"][1:]) if re.fullmatch(r"Q\d+", r["film"]) else 0):
                    if re.fullmatch(r"Q\d+", r["film"]):
                        cache["ids"][f"{prop}:{r['id']}"] = [str(today), r["film"]]
    # 2. What it says about them
    known = {cache["ids"][k][1] for k in cache["ids"]} - {""}
    new = {cache["ids"][k][1] for k in fresh if k in cache["ids"]}
    todo = sorted(q for q in known if stale(cache["films"].get(q), q in new) or len(cache["films"][q]) < 4)
    print(len(todo), "films to read", flush=True)
    about = lambda some: f"""SELECT DISTINCT ?film ?role ?x ?who WHERE {{ VALUES ?film {{ {" ".join("wd:" + q for q in some)} }}
 {{ ?film wdt:P166 ?x . BIND("won" AS ?role) }} UNION {{ ?film wdt:P1411 ?x . BIND("nom" AS ?role) }}
 UNION {{ ?s pq:P1686 ?film ; ps:P166 ?x . ?who p:P166 ?s . ?who wdt:P31 wd:Q5 . BIND("won" AS ?role) }}
 UNION {{ ?s pq:P1686 ?film ; ps:P1411 ?x . ?who p:P1411 ?s . ?who wdt:P31 wd:Q5 . BIND("nom" AS ?role) }}
 UNION {{ ?film wdt:P144 ?x . ?x wdt:P50 ?who . BIND("book" AS ?role) }}
 UNION {{ ?film wdt:P915 ?x . BIND("place" AS ?role) }}
 UNION {{ ?film wdt:P921 ?x . ?x wdt:P31 wd:Q5 . BIND("about" AS ?role) }}
 UNION {{ ?film wdt:P144 ?x . ?x wdt:P31/wdt:P279? wd:Q11424 ; wdt:P577 ?date . BIND(STR(YEAR(?date)) AS ?who) BIND("remake" AS ?role) }}
 UNION {{ ?film p:P2130/psv:P2130 [ wikibase:quantityAmount ?x ; wikibase:quantityUnit wd:Q4917 ] . BIND("cost" AS ?role) }}
 UNION {{ ?film p:P2142 ?b . ?b psv:P2142 [ wikibase:quantityAmount ?x ; wikibase:quantityUnit wd:Q4917 ] ; pq:P3005 wd:Q13780930 . BIND("box" AS ?role) }}
 UNION {{ ?page schema:about ?film ; schema:isPartOf <https://en.wikipedia.org/> ; schema:name ?x . BIND("page" AS ?role) }} }}"""
    for some, rows in ask(todo, 300, about, cache, "films"):
        for q in some:
            cache["films"][q] = [str(today), [], "", 2]  # 2: asked with places, people and remakes
        for r in rows:
            if r["role"] == "page":
                cache["films"][r["film"]][2] = r["x"]
            else:
                cache["films"][r["film"]][1].append([r["role"], r["x"], r.get("who", "")])
    # 3. The names of the prizes, books and people
    todo = sorted({x for e in cache["films"].values() for r in e[1] for x in r[1:] if re.fullmatch(r"Q\d+", x)} - set(cache["names"]))
    print(len(todo), "names", flush=True)
    label = lambda some: """SELECT ?x ?en ?mul ?fr WHERE { VALUES ?x { %s } OPTIONAL { ?x rdfs:label ?en FILTER(LANG(?en) = "en") }
 OPTIONAL { ?x rdfs:label ?mul FILTER(LANG(?mul) = "mul") } OPTIONAL { ?x rdfs:label ?fr FILTER(LANG(?fr) = "fr") } }""" % " ".join(f"wd:{q}" for q in some)
    for _, rows in ask(todo, 500, label, cache, "names"):
        for r in rows:
            cache["names"][r["x"]] = [r.get("en") or r.get("mul") or "", r.get("fr") or r.get("mul") or ""]
    save(cache)


def api(host, **args):
    """A MediaWiki API, one question at a time, waiting as long as it says to."""
    url = f"https://{host}/w/api.php?" + urllib.parse.urlencode({"format": "json", "formatversion": 2, **args})
    for attempt in range(4):
        try:
            return json.load(urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=60))
        except urllib.error.HTTPError as e:
            time.sleep(min(int(e.headers.get("Retry-After") or 10), 90) + 1)
        except Exception:
            time.sleep(5 * (attempt + 1))
    return {}


def plain(text):
    """An article's wikitext without its notes, templates and links."""
    text = re.sub(r"<ref[^>]*/>|<ref.*?</ref>|<!--.*?-->", "", text, flags=re.S)
    text = re.sub(r"\{\{(?:convert|cvt)\|([^{}|]*)\|([^{}|]*)[^{}]*\}\}", r"\1 \2", text, flags=re.I)
    for _ in range(4):
        text = re.sub(r"\{\{[^{}]*\}\}", " ", text)
    return re.sub(r"\[\[(?:[^\]|]*\|)?([^\]]*)\]\]", r"\1", text).replace("''", "").replace("&nbsp;", " ")


def page_of(f, cache):
    """The Wikidata page of a film: the first of its ids that has one."""
    return next((cache["ids"][k][1] for k in f["keys"] if cache["ids"].get(k, ["", ""])[1]), "")


def articles(ids):
    """{story key: (title, text)} from Wikipedia, 20 pages a question; kept in data/facts-pages.json (not in git)."""
    pages, cache, stories, listed = load(PAGES, {}), load(CACHE, {"ids": {}}), load(STORIES, {}), films()
    kept = lambda i, w: i in pages and (pages[i][2] if len(pages[i]) > 2 else "en") == w
    for w in ("en", "fr"):
        some = [i for i in ids if stories.get(i, {}).get("w", "en") == w and not kept(i, w)]
        qid = {i: cache["ids"].get(f"P345:{i}", ["", ""])[1] or (page_of(listed[i], cache) if i in listed else "") for i in some}
        some, title = [i for i in some if qid[i]], {}
        for n in range(0, len(some), 50):
            ents = api("www.wikidata.org", action="wbgetentities", ids="|".join(qid[i] for i in some[n:n + 50]), props="sitelinks", sitefilter=w + "wiki").get("entities", {})
            for i in some[n:n + 50]:
                t = ents.get(qid[i], {}).get("sitelinks", {}).get(w + "wiki", {}).get("title")
                if t:
                    title[t] = i
        names = list(title)
        for n in range(0, len(names), 20):
            for page in api(w + ".wikipedia.org", action="query", prop="revisions", rvprop="content", rvslots="main",
                            titles="|".join(names[n:n + 20])).get("query", {}).get("pages", []):
                if page.get("revisions") and page["title"] in title:
                    pages[title[page["title"]]] = [page["title"], plain(page["revisions"][0]["slots"]["main"]["content"]), w]
            write(PAGES, pages)
    return pages


def check(only=None):
    """Each story whose words aren't found close together on the film's Wikipedia page, with the nearest passage."""
    stories = load(STORIES, {})
    todo = [i for i in stories if not only or i in only]
    pages, wrong = articles(todo), 0
    for i in todo:
        if stories[i].get("src"):
            print(f"SRC {i}: {stories[i]['en']}\n    > read on {stories[i]['src']}")
            continue
        title, text = pages.get(i, ("no page", ""))[:2]
        found = [[m.start() for m in re.finditer(k, text, re.I)] for k in stories[i]["k"]]
        close = lambda at: sum(any(abs(at - x) < 500 for x in p) for p in found)
        at = max(min(found, key=len) or [x for p in found for x in p], key=close, default=None)
        ok = at is not None and close(at) == len(found)
        wrong += not ok
        print(f"{'ok ' if ok else 'NO '} {i} {title}: {stories[i]['en']}\n    > "
              + (" ".join(text[max(0, at - 260):at + 260].split()) if at is not None else "not found" if text else "NO PAGE"))
    print(f"{len(todo) - wrong} of {len(todo)} hold", file=sys.stderr)


def save(cache):
    write(CACHE, cache)


# The prizes worth a line, the most famous first: (Wikidata's English name, how much it matters)
FAMOUS = [(r"^Palme d'Or$", 0), (r"^Academy Award for Best Picture$", 1), (r"^Academy Award for Best (Director|Actor|Actress|International|Animated Feature|Documentary Feature)", 2),
          (r"^Golden Lion$|^Golden Bear$", 2), (r"^César Award for Best Film$", 3), (r"^Academy Award for Best (Supporting|Writing)", 4),
          (r"^Cannes Film Festival Grand Prix$|^Cannes Film Festival Award for|^Cannes Best Director|^Jury Prize$|^Un Certain Regard$|^Caméra d'Or$", 5),
          (r"^César Award for Best (Director|Act|First)", 6), (r"^Academy Award for", 7), (r"^Grand Jury Prize of the Venice|^Silver Bear|^Volpi Cup|^Silver Lion", 8),
          (r"^Louis Delluc Prize$|^Annecy Cristal", 9), (r"^Golden Globe Award for Best Motion", 10), (r"^BAFTA Award for Best Film", 11), (r"^César Award for", 12), (r"^Golden Globe Award for", 13),
          (r"^BAFTA Award for", 14), (r"^European Film Award for Best (Film|Director|Act|Animated|Documentary|Comedy)", 15), (r"^(David di Donatello|Goya Award) for Best (Film|Director|Act)", 16),
          (r"^Hong Kong Film Award for Best Film|^Japan Academy Prize for Picture|^Golden Leopard$|^Hugo Award for Best Dramatic|^AACTA Award for Best (Film|Direction|Act)|^Filmfare Award for Best (Film|Director|Act)", 17)]
RAZZIES = {"Worst Picture": "pire film", "Worst Actor": "pire acteur", "Worst Actress": "pire actrice", "Worst Director": "pire réalisateur", "Worst Screenplay": "pire scénario",
           "Worst Supporting Actor": "pire second rôle masculin", "Worst Supporting Actress": "pire second rôle féminin"}
ENTRY = "International Submission to the Academy Awards"


def rank(name):
    return next((n for p, n in FAMOUS if re.search(p, name)), None)


def english(name):
    name = re.sub(r"^Academy Award for (Best )?(Writing, )?(Best )?", "Oscar for best ", name)
    name = re.sub(r"^(César|Golden Globe|BAFTA|European Film|Goya|AACTA|Filmfare) Award for Best ", lambda m: m[1] + {"European Film": " Award"}.get(m[1], "") + " for best ", name)
    name = name.replace("Hugo Award for Best Dramatic Presentation", "Hugo for best film or series").replace("Cannes Best Director Award", "Best director at Cannes")
    name = {"Cannes Film Festival Grand Prix": "Grand Prix at Cannes", "Jury Prize": "Jury Prize at Cannes", "Louis Delluc Prize": "Louis Delluc Prize"}.get(name, name)
    name = re.sub(r"^Cannes Film Festival Award for Best (\w+)", lambda m: f"Best {m[1].lower()} at Cannes", name)
    head, sep, tail = name.partition(" for best ")
    tail = re.sub(r"\b(?!English|European|British|Non|I\b)([A-Z])([a-z]+)", lambda m: m[1].lower() + m[2], tail)
    return re.sub(r"\s*[–-] motion picture\b,?", ",", head + sep + tail).replace(", ,", ",").strip(" ,")


def french(name):
    name = name.replace("British Academy Film Award", "BAFTA").replace("’", "'").replace("'", "’")
    return re.sub(r"\s+", " ", name[:1].upper() + name[1:])


# The awards a film's prizes are grouped under, in the order shown: (Wikidata's English name, English, French)
AWARDS = [(r"^Academy Award", "Oscar", "Oscar"), (r"^César Award", "César", "César"),
          (r"^Palme d'Or$|^Cannes |^Jury Prize$|^Un Certain Regard$|^Caméra d'Or$", "Cannes", "Cannes"),
          (r"^Golden Lion$|^Silver Lion|^Volpi Cup|Venice", "Venice", "Venise"), (r"^Golden Bear$|^Silver Bear", "Berlin", "Berlin"),
          (r"^Golden Globe", "Golden Globe", "Golden Globe"), (r"^BAFTA", "BAFTA", "BAFTA"),
          (r"^European Film Award", "European Film Award", "Prix du cinéma européen"), (r"^Goya", "Goya", "Goya"),
          (r"^David di Donatello", "David di Donatello", "David di Donatello"), (r"^AACTA", "AACTA", "AACTA"),
          (r"^Filmfare", "Filmfare", "Filmfare"), (r"", "Other awards", "Autres prix")]
# Under each award, the main prizes first
ORDER = [r"^Palme d'Or$|^Golden (Lion|Bear)$", r"Best (Picture|Film|Motion Picture)( –| -|,|$)", r"(?<!Supporting )Actor(?!.*(Supporting|Series|Miniseries))", r"(?<!Supporting )Actress(?!.*(Supporting|Series|Miniseries))",
         r"Supporting Actor|Actor.*Supporting", r"Supporting Actress|Actress.*Supporting", r"Direct(or|ion)(?!.*Assistant)", r"Writing|Screenplay|Adaptation$", r"Film|Feature"]


def award(name):
    return next(n for n, (p, _, _) in enumerate(AWARDS) if re.search(p, name))


def place(name):
    return next((n for n, p in enumerate(ORDER) if re.search(p, name) and not re.search(r"Art Direction|Assistant|Dance|Film Editing|Newcomer|New Star", name)), len(ORDER))


def short(text, name):
    """A prize without its award's name, for the list under that award: Oscar du meilleur film → Meilleur film"""
    head = AWARDS[award(name)][1]
    if head in ("Venice", "Berlin", "Other awards"):
        return text
    text = re.sub(r" at Cannes$| du Festival de Cannes$", "", text)
    text = re.sub(r"^(Prix )?(Oscar|César|Golden Globe|BAFTA|European Film|Goya|David di Donatello|AACTA|Filmfare|du cinéma européen)( Award)?( for| du| de la| des| de l’) ?", "", text)
    text = re.sub(r"^Best ([A-Z])", lambda m: "Best " + m[1].lower(), text)
    return text[:1].upper() + text[1:]


def money(n):
    """1200000 → ("$1.2 million", "1,2 million de dollars")"""
    for size, en, fr in ((1e9, "billion", "milliard"), (1e6, "million", "million")):
        if n >= size:
            v = round(n / size, 1) if n / size < 10 else round(n / size)
            t = f"{v:g}"
            return f"${t} {en}", f"{t.replace('.', ',')} {fr}{'s' if v >= 2 else ''} de dollars"
    n = round(n, -3)
    return f"${n:,.0f}", f"{n:,.0f} dollars".replace(",", "\u202f")


def in_common(all_films, cache):
    """What the app's films share: {place, author or person: [their Wikidata pages, the best known first]}, and
    {page: (votes, title in English, in French)}. A title comes from the film's English Wikipedia page."""
    films_of, known = collections.defaultdict(set), {}
    for f in all_films.values():
        q = page_of(f, cache)
        e = cache["films"].get(q)
        if not e:
            continue
        if f["v"] >= known.get(q, (0,))[0] and e[2]:
            known[q] = (f["v"], re.sub(r" \([^)]*\)$", "", e[2]), f["t"] if re.search("[A-Za-zÀ-ÿ0-9]", f["t"]) else re.sub(r" \([^)]*\)$", "", e[2]))
        for role, x, who in e[1]:
            if role in ("place", "about", "book"):
                films_of[who if role == "book" else x].add(q)
    return {x: sorted(qs, key=lambda q: (-known.get(q, (0,))[0], q)) for x, qs in films_of.items()}, known


SHARED = {  # what is said of one other film, of two, and of many, in English and French
    "place": (" {} was shot there too.", " {} were shot there too.", " At least {} other films in the app were shot there too, such as {}.",
              " {} y a aussi été tourné.", " {} y ont aussi été tournés.", " Au moins {} autres films de l’app y ont aussi été tournés, dont {}."),
    "book": (" By the same author: {}.", " By the same author: {}.", " At least {} other films in the app come from the same author, such as {}.",
             " De la même plume : {}.", " De la même plume : {}.", " Au moins {} autres films de l’app viennent de la même plume, dont {}."),
    "about": (" {} is about the same person.", " {} are about the same person.", " At least {} other films in the app are about the same person, such as {}.",
              " {} parle de la même personne.", " {} parlent de la même personne.", " Au moins {} autres films de l’app parlent de la même personne, dont {}."),
}


def like(role, q, x, common):
    """" At least 91 other films in the app were shot there too, such as “Scarface” and “Iron Man”.", in English and
    French; nothing when the film is alone. "At least": Wikidata doesn't list everything. The examples change from film to film."""
    films_of, known = common
    others = [o for o in films_of.get(x, []) if o != q]
    titles = {known.get(q, (0, "", ""))[1]}
    named = [o for o in others if o in known and not (known[o][1] in titles or titles.add(known[o][1]))]
    famous = [o for o in named[:8] if known[o][0] >= FAMILIAR] or named[:2]
    if not famous:
        return "", ""
    start = int(q[1:]) % len(famous)
    some = [known[o] for o in dict.fromkeys((famous[start], famous[(start + 1) % len(famous)]))]
    en, fr = " and ".join(f"“{k[1]}”" for k in some), " et ".join(f"« {k[2]} »" for k in some)
    say = SHARED[role]
    if len(others) <= len(some):
        return say[len(some) - 1].format(en), say[len(some) + 2].format(fr)
    n = f"{len(others):,}"
    return say[2].format(n, en), say[5].format(n.replace(",", chr(0x202f)), fr)


def told(rows, names, q="Q0", common=({}, {})):
    """The facts Wikidata's rows give, the best first: [[emoji, English, French]]"""
    out, won, nom, razz = [], {}, {}, {}
    for role, x, who in rows:
        en, fr = names.get(x, ("", ""))
        if role not in ("won", "nom") or not en:
            continue
        if en.startswith("Golden Raspberry Award for ") and en[27:] in RAZZIES:
            razz.setdefault(role, []).append(en[27:])
        elif rank(en) is not None and fr and "Short" not in en:
            who = names.get(who, ("",))[0] if re.search(r"Act(or|ress)", en) else ""
            (won if role == "won" else nom).setdefault((rank(en), en, fr), set()).update({who} - {""})

    def line(prizes, emoji, en, fr):
        # One prize: a sentence. Several: under each award's name, a line for each prize
        who = lambda k: f" ({', '.join(sorted(prizes[k])[:2])})" if prizes[k] else ""
        texts = []
        for n, name, head in ((1, english, en), (2, french, fr + " ")):
            if len({name(k[n]) + who(k) for k in prizes}) == 1:
                k = min(prizes)
                texts.append(f"{head}: {name(k[n])}{who(k)}.")
                continue
            groups = {}
            for k in sorted(prizes, key=lambda k: (award(k[1]), place(k[1]), k)):
                groups.setdefault(AWARDS[award(k[1])][n], {})[short(name(k[n]), k[1]) + who(k)] = 1
            texts.append(f"{head}:" + "\n".join(f"\n{g}{' ' if n == 2 else ''}:" + "".join(f"\n• {p}" for p in ps) for g, ps in groups.items()))
        out.append([emoji] + texts)

    if won:
        line(won, "🏆", "Won", "Récompensé")
    left = {k: v for k, v in nom.items() if k[1] not in {w[1] for w in won}}
    if left:
        line(left, "🎖️", "Also nominated for" if won else "Nominated for", "Aussi nommé" if won else "Nommé")
    if any(names.get(r[1], ("",))[0] == ENTRY for r in rows) and not any("International Feature" in k[1] for k in {**won, **nom}):
        out.append(["🌍", "It was its country's entry for the Oscar for best international film.", "Il a représenté son pays dans la course à l’Oscar du meilleur film international."])
    books = collections.defaultdict(list)
    for role, x, who in rows:
        if role == "book" and names.get(x, ("",))[0] and names.get(who, ("",))[0] and who not in books[x]:
            books[x].append(who)
    if len(books) == 1:
        (x, who), = books.items()
        if len(who) <= 3:
            en, fr = names[x]
            more = like("book", q, who[0], common) if len(who) == 1 and len(common[0].get(who[0], [])) >= 3 else ("", "")
            out.append(["📖", f"It's based on “{en}”, by {' and '.join(names[w][0] for w in who)}.{more[0]}", f"Il est tiré de « {fr or en} » ({', '.join(names[w][1] or names[w][0] for w in who)}).{more[1]}"])
    about = list(dict.fromkeys(r[1] for r in rows if r[0] == "about" and names.get(r[1], ("",))[0]))
    if len(about) == 1 and q not in NOT_ABOUT:
        en, fr = names[about[0]]
        more = like("about", q, about[0], common)
        out.append(["👤", f"It's about a real person: {en}.{more[0]}", f"Il parle d’une personne réelle : {fr or en}.{more[1]}"])
    first = sorted({(r[2], names[r[1]]) if not isinstance(names[r[1]], list) else (r[2], tuple(names[r[1]])) for r in rows if r[0] == "remake" and names.get(r[1], ("",))[0]})
    if first and len({n for _, n in first}) == 1 and not books:
        year, (en, fr) = first[0]
        out.append(["🔁", f"It's based on an earlier film, “{en}” ({year}).", f"Il est tiré d’un film plus ancien, « {fr or en} » ({year})."])
    cost, box = ([float(r[1]) for r in rows if r[0] == role] for role in ("cost", "box"))
    if cost and box and max(cost) <= 1.3 * min(cost) and max(box) <= 1.3 * min(box) and min(cost) >= 1000:
        c, b = max(cost), max(box)
        (cen, cfr), (ben, bfr) = money(c), money(b)
        if b >= 8 * c and b >= 1e6 and b / c < 5000:
            out.append(["💰", f"It cost about {cen} to make and took about {ben} worldwide: some {b / c:,.0f} times as much.",
                        f"Il a coûté environ {cfr} et en a rapporté environ {bfr} dans le monde : à peu près {f'{b / c:,.0f}'.replace(',', chr(0x202f))} fois plus."])
        elif c >= 2e7 and c / 50 < b < c / 2:
            out.append(["📉", f"It cost about {cen} to make and took only about {ben} worldwide.", f"Il a coûté environ {cfr} et n’en a rapporté qu’environ {bfr} dans le monde."])
    for role, en, fr in (("won", "It won Razzies, the prizes for the year's worst films", "Il a « gagné » aux Razzies, les prix des pires films de l’année"),
                         ("nom", "It was nominated at the Razzies, the prizes for the year's worst films", "Il a été nommé aux Razzies, les prix des pires films de l’année")):
        if razz.get(role):
            some = sorted(set(razz[role]), key=list(RAZZIES).index)[:3]
            out.append(["🍅", f"{en}: {', '.join(s.lower() for s in some)}.", f"{fr} : {', '.join(RAZZIES[s] for s in some)}."])
            break
    places = list(dict.fromkeys(r[1] for r in rows if r[0] == "place" and names.get(r[1], ("",))[0]))
    if places:
        # The place whose films are the best known, and rather a small one than a whole country
        films_of, known = common
        def fame(p):
            others = [known.get(o, (0,))[0] for o in films_of.get(p, []) if o != q][:2]
            return math.log10(1 + sum(others)) - 0.7 * math.log10(1 + len(films_of.get(p, []))) if others else -1
        best = max(places, key=fame)
        more = like("place", q, best, common)
        if more[0]:
            out.append(["📍", f"Filming places include {names[best][0]}.{more[0]}", f"Parmi ses lieux de tournage : {names[best][1] or names[best][0]}.{more[1]}"])
        else:
            some = [names[p] for p in places[:4]]
            out.append(["📍", f"Filming places include {', '.join(p[0] for p in some)}.", f"Parmi ses lieux de tournage : {', '.join(p[1] or p[0] for p in some)}."])
    return [[e, *(re.sub(r"(?<!\.)\.\.(?!\.)", ".", t) for t in texts)] for e, *texts in out]  # "Jr.." is "Jr."


def build():
    cache, stories, out, kinds = load(CACHE, {"ids": {}, "films": {}, "names": {}}), load(STORIES, {}), {}, collections.Counter()
    if not cache["films"]:
        sys.exit("Nothing fetched yet: run without --build first")
    known = {cache["ids"].get(f"P345:{i}", ["", ""])[1]: s for i, s in stories.items()}
    all_films = films()
    common = in_common(all_films, cache)
    for i, f in all_films.items():
        q = page_of(f, cache)
        s = stories.get(f["i"]) or stories.get(i) or (known.get(q) if q else None)
        facts = [[s["e"], s["en"], s["fr"]]] if s else []
        facts += told(cache["films"].get(q, ["", [], ""])[1], cache["names"], q, common)
        if facts:
            out[i] = facts[:MOST]
            kinds.update("story" if s and n == 0 else x[0] for n, x in enumerate(out[i]))
    file = {"format": 1, "built": datetime.datetime.now().strftime("%Y-%m-%dT%H:%M"), "films": out}
    if load(DATA / "facts.json", {}).get("films") == out:
        print("nothing new")
    else:
        for path in (DATA / "facts.json", ROOT / "ParisCinema" / "facts.json"):
            write(path, file)
    print(len(out), "films with facts,", ", ".join(f"{k} {n}" for k, n in kinds.most_common()))


def told_already():
    """The films with a hand-written story, by film id."""
    stories, cache = load(STORIES, {}), load(CACHE, {"ids": {}})
    known = {cache["ids"].get(f"P345:{i}", ["", ""])[1] for i in stories} - {""}
    return lambda i, f: i in stories or f["i"] in stories or page_of(f, cache) in known


def without_story():
    """The well-known films still without a story, the best known first: {IMDb id: film}"""
    has = told_already()
    best = sorted(((i, f) for i, f in films().items() if f["i"] and f["v"] >= KNOWN and not has(i, f)), key=lambda x: -x[1]["v"])
    return {f["i"]: f for _, f in best}


def todo(count):
    for i, f in list(without_story().items())[:count]:
        print(i, "|", f["o"] or f["t"], "|", f["y"], "|", f["d"])


def upcoming():
    today, has, all_films = datetime.date.today(), told_already(), films()
    last = str(today + datetime.timedelta(weeks=WEEKS))
    listed = load(DATA / "paris-cinema.json", {"films": []})["films"]
    soon = [f for f in listed if str(today) <= f["date"] <= last and not f.get("rep") and not has(f["id"], all_films[f["id"]])]
    for f in sorted(soon, key=lambda f: f["date"]):
        e = all_films[f["id"]]
        print(e["i"] or f["id"], "|", f["title"], "|", f.get("orig") or "", "|", f["date"], "|", f.get("dir"), "| AlloCiné", f.get("ac"))
    print(f"{len(soon)} without a story, releases listed up to {max((f['date'] for f in listed), default='')}", file=sys.stderr)


def status():
    cache, all_films = load(CACHE, {"ids": {}, "films": {}}), films()
    asked = lambda f: any(cache["ids"].get(k, ["", ""])[1] for k in f["keys"]) or all(k in cache["ids"] for k in f["keys"])
    left = sum(1 for f in all_films.values() if not asked(f))
    read = {page_of(f, cache) for f in all_films.values()} - {""}
    unread = sum(1 for q in read if len(cache["films"].get(q, [])) < 4)
    stories, shown = len(without_story()), len(load(DATA / "facts.json", {"films": {}})["films"])
    print(f"{len(all_films)} films, {shown} with facts; {left} to find on Wikidata, {unread} to read there, {stories} stories to write")
    print("COMPLETE" if not (left or unread or stories) else "NOT COMPLETE")


def busy():
    """Another run writing the same files."""
    import os
    import subprocess
    out = subprocess.run(["pgrep", "-f", r"[Pp]ython[^ ]* (-u )?([^ ]*/)?facts\.py"], capture_output=True, text=True).stdout.split()
    return [p for p in out if int(p) != os.getpid()]


if __name__ == "__main__":
    if "--check" in sys.argv:
        check(set(sys.argv[2:]))
    elif "--todo" in sys.argv:
        todo(int(sys.argv[2]) if len(sys.argv) > 2 else 40)
    elif "--upcoming" in sys.argv:
        upcoming()
    elif "--status" in sys.argv:
        status()
    elif busy():
        sys.exit("WAITING: another run is writing the same files")
    else:
        if "--build" not in sys.argv:
            fetch()
        build()
