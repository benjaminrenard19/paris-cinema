#!/usr/bin/env python3
"""The voices of the animated films, in the original version and in French: data/voices.json, for the film pages.

    python3 scripts/voices.py           # look up what isn't known yet, then --build
    python3 scripts/voices.py --build   # only write data/voices.json again from what is already read

Needs a TMDB key (see scripts/tmdb.py). Films: the animated ones among those of scripts/people.py.
- French voices: the "Voix françaises" list of the film's French Wikipedia page, found through its Wikidata page
  (looked up by scripts/facts.py, and here for the films it hasn't met). Never the "Voix québécoises".
- Original voices: the page's "Voix originales" when TMDB's credits agree with it, else TMDB's credits.
- Photos: TMDB's, for a French voice only when a single actor there has exactly that name.

data/voices.json: {"format": 1, "built", "people": [[name, portrait path without "/" and ".jpg"]],
  "films": {film id: [[character, its English name when it's another, original voice, French voice]]}}, the main
characters first, MAIN at most; voices are places in "people", -1 when not known.
What was read stays in data/voices-read.json (not in git), looked up again after RETRY days (RECENT for new films).
"""
import concurrent.futures
import datetime
import json
import re
import sys
import time

import facts
import people
import tmdb
from casts import DATA, fold, load

CACHE = DATA / "voices-read.json"  # {"wiki": {film id: [day, title, its voices, as written there]}, "tmdb": {film id: [day, rows, 1 when they are voices]}, "faces": {name: path}}
OUT = DATA / "voices.json"
MAIN = 5
RETRY, RECENT = 90, 7  # days
WORKERS = 12
# Put right by hand, where one actor has several characters and the pages mix them up:
# {film id: [[character, English name, original voice, French voice]]}
FIXED = {
    "jw21319": [["Titi", "Tweety", "Joe Alaskey", "Patricia Legrand"], ["Mémé", "Granny", "June Foray", "Barbara Tissier"],
                ["Sylvestre", "Sylvester", "Joe Alaskey", "Patrick Préjean"], ["Aoogah", "", "T'Keyah Crystal Keymah", "Barbara Tissier"],
                ["Colonel Rimfire", "", "Joe Alaskey", "Pascal Renwick"]],  # Titi et le Tour du monde en 80 chats
}


def save(path, d):
    part = path.with_suffix(".part")  # never half a file
    part.write_text(json.dumps(d, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    part.replace(path)


def films():
    """{film id: {tm, keys, date, fr}}: the animated ones."""
    wanted, keys, out = people.films(), facts.films(), {}
    animated = {f["id"] for f in load(DATA / "home-films.json", {"films": []})["films"] if "ani" in (f.get("g") or [])}
    for name in ("history.json", "paris-cinema.json"):
        animated |= {f["id"] for f in load(DATA / name, {"films": []})["films"] if f.get("cat") == "A" or "nimation" in (f.get("genre") or "")}
    for i in animated & wanted.keys():
        out[i] = {"tm": wanted[i].get("tm"), "date": wanted[i]["date"], "keys": keys.get(i, {}).get("keys", [])}
    return out


# MARK: reading a French Wikipedia page

def clean(s):
    s = re.sub(r"\{\{\s*Doublage\s*\|([^{}]*(?:\{\{!\}\}[^{}]*)*)\}\}", inline, s, flags=re.I)
    s = re.sub(r"\{\{\s*(?:nombre|unité|nb)\s*\|([^{}|]*)\|?([^{}|]*)[^{}]*\}\}", r"\1 \2", s, flags=re.I)
    s = re.sub(r"\{\{\s*(Mme|Mlle|Mrs?\.?|Ms\.?|M\.|Dr\.?|Pr)\s*\|([^{}|]*)[^{}]*\}\}", r"\1 \2", s)
    s = re.sub(r"\{\{\s*(Mme|Mlle|Mr\.?|M\.|Dr|Jr\.?|Sr\.?|Pr)\s*\}\}", r"\1", s)
    s = re.sub(r"\{\{\s*Lien\s*\|([^{}]*)\}\}", lambda m: link(m.group(1)), s, flags=re.I)
    s = re.sub(r"\{\{\s*(?:lang|langue|japonais|petit|small|nobr|citation|abréviation|abr)[^{}|]*\|(?:[a-z]{2}\|)?([^{}|]*)[^{}]*\}\}", r"\1", s, flags=re.I)
    s = re.sub(r"\{\{[^{}]*\}\}", " ", s)
    s = re.sub(r"\[\[(?:[^\]|]*\|)?([^\]|]*)\]\]", r"\1", s)
    s = re.sub(r"\[https?:\S*\s*([^\]]*)\]", r"\1", s)
    s = re.sub(r"<[^>]*>|'{2,}", " ", s).replace("&nbsp;", " ").replace("\u00a0", " ")
    return " ".join(s.split())


def inline(m):
    """{{Doublage|VF=Arthur Pestel|VQ=Xavier Dolan}} → (VF : Arthur Pestel)"""
    vf = re.search(r"(?:^|\|)\s*VF\d?\s*=\s*([^|{}]+)", m.group(1))
    return f" (VF : {re.sub(r' *[(].*', '', vf.group(1)).strip()}) " if vf else " "


def link(args):
    """{{Lien|langue=ja|trad=…|fr=Yumi Tamai|texte=Yumi Tamai}}, {{Lien|Yumi Tamai}}"""
    parts = [a.split("=", 1) for a in args.split("|")]
    named = {a[0].strip(): a[1].strip() for a in parts if len(a) == 2}
    return named.get("texte") or named.get("fr") or next((a[0].strip() for a in parts if len(a) == 1), "")


def person(s):
    """"Pascal Casanova (dialogues), Daniel Beretta (chant)" → the first one, without what's in brackets."""
    s = re.sub(r"\([^()]*\)|\[[^\[\]]*\]", " ", s)
    s = re.split(r",|/|;| et | puis | & ", " ".join(s.split()))[0].strip(" .:–-")
    s = s.strip(" []")
    return s if 2 < len(s) < 45 and not re.search(r"\d|voix|inconnu|non crédité|\?", s, re.I) else ""


def character(s):
    s = re.sub(r"\([^()]*\)?|\[[^\[\]]*\]?|\{\{.*?\}\}", " ", s)
    s = re.sub(r"[«“\"][^»”\"]*[»”\"]", " ", s) if re.search(r"\w[^«“\"]*[«“\"]", s) else re.sub(r"[«»“”\"]", "", s)
    s = re.split(r"\s?/\s?|;|, | – | - | alias ", " ".join(s.split()))[0].strip(" .:,")
    s = re.sub(r"\s(adulte|(et )?à \d+ ans?|et à|\)).*$", "", s)
    return s[:60] if not re.search(r"voix (additionnelle|diverse)|additionnel|additional|ambiance|ch(œ|oe)ur", s, re.I) else ""


def other_name(s):
    """The French name in brackets: "Joy (Joie)", "Moana (Vaiana en Europe)", "Francis (Marcel ou Doris au Québec)"."""
    for b in re.findall(r"\(([^()]*)\)", s):
        b = re.sub(r"\s+(en|au|dans)\s.*", "", re.split(r"\sou\s|,|/|;", b)[0]).strip()
        if re.match(r"(l[ae] |l['’])?[A-ZÀ-Ý]", b) and 1 < len(b) < 30 and not re.search(r"\d|chant|dialogue|V\.?[FOQ]|version|voix|jeune|enfant|adulte", b, re.I):
            return b
    return ""


def listed(text):
    """[[voice, character, its French name in brackets, French voice named on the same line]] from "* Voice : Character"."""
    out = []
    for line in text.split("\n"):
        if not re.match(r"\*[^*]", line):
            continue
        flat = re.sub(r"\(\s*(voix|version|doublage) fran[cç]aise?\s*:", "(VF :", clean(line.lstrip("* ")), flags=re.I)
        dub = re.search(r"\(\s*V\.?\s?F\.?\s*:\s*(.*?)(?:\)|;|\bV\.?Q|$)", flat)
        flat = re.sub(r"\(\s*V\.?\s?[FQ]\.?[^()]*\)", " ", flat)
        parts = re.split(r"\s+:\s*|:\s+| – ", flat, maxsplit=1)
        if len(parts) == 2 and "(" not in person(parts[0]) and person(parts[0]) and character(parts[1]):
            out.append([person(parts[0]), character(parts[1]), other_name(parts[1]), person(dub.group(1)) if dub else ""])
    return out


def tables(text):
    """(original, French) from a table: a character a row, a column for each version."""
    for table in re.findall(r"\{\|.*?\n\|\}", text, re.S):
        rows = []
        for row in re.split(r"\n\|-[^\n]*", table)[0:]:
            cells = []
            for line in row.split("\n"):
                if line[:1] in "|!" and line[:2] not in ("|}", "|+") and line:
                    for c in re.split(r"\|\||!!", line[1:]):
                        c = re.sub(r"^[^\[\]{}|]*=[^\[\]{}|]*\|(?!\|)", "", c)
                        cells.append(clean(c))
            if cells:
                rows.append(cells)
        head = next((r for r in rows if any(re.search(r"fran[cç]ais|^VF", c, re.I) for c in r) and not re.search("rowspan", str(r))), None)
        if not head or len(head) < 2:
            continue
        at = {}
        for n, c in enumerate(head):
            if re.search(r"qu[eé]b|canad", c, re.I) or n == 0:
                continue
            if re.search(r"fran[cç]ais|^VF", c, re.I):
                at.setdefault("fr", n)
            elif re.search(r"original|^VO|japon|cor[eé]en|anglais|am[eé]ric|chinois|mandarin|espagnol|allemand|russe|seiy", c, re.I):
                at.setdefault("vo", n)
        lists = {"vo": [], "fr": []}
        for r in rows[rows.index(head) + 1:]:
            for k, n in at.items():
                if len(r) == len(head) and character(r[0]) and person(r[n]):
                    lists[k].append([person(r[n]), character(r[0]), other_name(r[0]), ""])
        if lists["fr"]:
            return lists["vo"], lists["fr"]
    return [], []


def section(text):
    """The parts of an article that say who voices whom, to be kept."""
    text = re.sub(r"<ref[^>/]*/>|<ref.*?</ref>|<!--.*?-->", "", text, flags=re.S)
    parts = re.split(r"(?m)^(?===[^=])", text)
    return "\n".join(p for p in parts if re.match(r"==[^=\n]*(distribution|voix|doublage|casting|version)", p, re.I))[:20000]


def dub_rank(title):
    """How late a dub is, by the heading it's under; a longer cut or the songs alone aren't another dub."""
    if re.search(r"longue|retravaill|chant|chanson|bande originale|jeu video|quebec|redoublage partiel", title):
        return -1
    if re.search(r"trois|\b3e?\b", title):
        return 3
    if re.search(r"second|deux|nouveau|redoublage|\b2e?\b", title):
        return 2
    return 1 if re.search(r"premier|\b1er\b|\b1\b|original", title) else 0


def voices(text):
    """(original, French) lists of a page."""
    text = re.sub(r"<ref[^>/]*/>|<ref.*?</ref>|<!--.*?-->", "", text, flags=re.S)
    text = re.sub(r"\{\{\s*(1er|2e|3e)\s*\|([^{}|]*)[^{}]*\}\}", r"\1 \2", text)
    heads = list(re.finditer(r"^(=+)\s*(.*?)\s*=+\s*$|^\s*;\s*(.*?)\s*$|^'''(.*?)'''\s*:?\s*$", text, re.M))
    original, plain, dubs, under = [], [], [], 0
    for n, h in enumerate(heads):
        title = fold(next(g for g in h.groups()[1:] if g is not None))
        body = text[h.end():heads[n + 1].start() if n + 1 < len(heads) else len(text)]
        depth = len(h.group(1) or "") or 9
        if under and depth <= under:
            under = 0  # no longer in "Voix françaises"
        if re.search(r"quebec|canad|belg|anglais|americ|japon", title) and not re.search(r"original", title):
            continue
        if re.search(r"(voix|version|doublage|distribution|acteurs?) (vocale )?(francaise?s?|en francais)|doublage francais|^vf$|^francais", title):
            under = under or depth
            dubs.append((dub_rank(title), listed(body)))
        elif under:
            dubs.append((dub_rank(title), listed(body)))
        elif re.search(r"origin|^vo$", title):
            original = original or listed(body)
        elif re.search(r"distribution|voix|doublage|casting", title):
            plain = plain or listed(body)
    original = original or plain
    # Dubbed several times: the latest one, the one shown today (the first in the page when nothing says)
    french = max((d for d in dubs if len(d[1]) > 1), key=lambda d: d[0], default=max(dubs, key=lambda d: len(d[1]), default=(0, [])))[1]
    if not french:
        french = [[r[3], r[1], r[2], ""] for r in original if r[3]]
    if not french:
        vo, french = tables(text)
        original = original or vo
    return [r[:3] for r in original][:20], [r[:3] for r in french][:40]


# MARK: looking up

def old(e, date, today):
    recent = date >= str(today - datetime.timedelta(days=120))
    return not e or e[0] < str(today - datetime.timedelta(days=RECENT if recent else RETRY))


def wiki(all_films, cache, today):
    known = {k: v[1] for k, v in load(facts.CACHE, {"ids": {}})["ids"].items() if v[1]}  # read only: facts.py writes it
    todo = [i for i, f in all_films.items() if old(cache["wiki"].get(i), f["date"], today)]
    qid = {i: next((known[k] for k in all_films[i]["keys"] if k in known), "") for i in todo}
    for prop in ("P345", "P4947"):
        ask = {k.split(":", 1)[1]: i for i in todo if not qid[i] for k in all_films[i]["keys"] if k.startswith(prop + ":")}
        ids = sorted(ask)
        for n in range(0, len(ids), 500):
            values = " ".join(f'"{x}"' for x in ids[n:n + 500])
            for r in facts.sparql(f"SELECT ?id ?film WHERE {{ VALUES ?id {{ {values} }} ?film wdt:{prop} ?id }}") or []:
                qid[ask[r["id"]]] = r["film"]
    print(sum(1 for q in qid.values() if q), "of", len(todo), "films on Wikidata", flush=True)
    by_page, title = {}, {}
    for i in todo:
        if qid[i]:
            by_page.setdefault(qid[i], []).append(i)
        else:
            cache["wiki"][i] = [str(today), "", ""]
    # The French page of each, hundreds at a time: Wikimedia limits how many questions one computer asks
    ids = sorted(by_page)
    for n in range(0, len(ids), 400):
        some = ids[n:n + 400]
        rows = facts.sparql(f"""SELECT ?film ?name WHERE {{ VALUES ?film {{ {" ".join("wd:" + q for q in some)} }}
 ?page schema:about ?film ; schema:isPartOf <https://fr.wikipedia.org/> ; schema:name ?name }}""")
        if rows is None:
            continue
        for r in rows:
            title.setdefault(r["name"], []).extend(by_page[r["film"]])
        for q in set(some) - {r["film"] for r in rows}:
            for i in by_page[q]:
                cache["wiki"][i] = [str(today), "", ""]
    names = sorted(title)
    print(len(names), "French pages to read", flush=True)
    for n in range(0, len(names), 20):
        for p in facts.api("fr.wikipedia.org", action="query", prop="revisions", rvprop="content", rvslots="main",
                           titles="|".join(names[n:n + 20])).get("query", {}).get("pages", []):
            if p.get("revisions"):
                for i in title.get(p["title"], []):
                    cache["wiki"][i] = [str(today), p["title"], section(p["revisions"][0]["slots"]["main"]["content"])]
        time.sleep(1)
        if n % 400 == 0:
            save(CACHE, cache)
            print(n, "/", len(names), flush=True)
    save(CACHE, cache)


def credits(all_films, cache, today):
    """TMDB's cast with the characters: [[name, face, character]]"""
    todo = [i for i, f in all_films.items() if f["tm"] and old(cache["tmdb"].get(i), f["date"], today)]
    print(len(todo), "casts to read", flush=True)

    def one(i):
        try:
            d = tmdb.get(f"/movie/{all_films[i]['tm']}/credits") or {}
        except Exception as e:
            print(f"{i}: {e}", file=sys.stderr)
            return i, None, 0
        rows, heard = [], re.search(r"voice|voix", " ".join(c.get("character") or "" for c in d.get("cast") or []), re.I)
        for c in sorted(d.get("cast") or [], key=lambda c: c.get("order", 999)):
            if not re.search(r"uncredited|archive|non crédité", c.get("character") or "", re.I):
                rows.append([c["name"], (c.get("profile_path") or "").strip("/").removesuffix(".jpg"), character(c.get("character") or "")])
        return i, rows[:20], int(bool(heard))

    with concurrent.futures.ThreadPoolExecutor(WORKERS) as pool:
        for n, (i, rows, heard) in enumerate(pool.map(one, todo), 1):
            if rows is not None:
                cache["tmdb"][i] = [str(today), rows, heard]
            if n % 500 == 0:
                save(CACHE, cache)
                print(n, "/", len(todo), flush=True)
    save(CACHE, cache)


def portraits(cache):
    """The photo of each French voice shown, by name: only when one single actor on TMDB has it."""
    names = sorted({r[3] for rows in shown(cache).values() for r in rows if r[3] and r[3] not in cache["faces"]})
    print(len(names), "French voices to find", flush=True)

    def one(name):
        try:
            found = (tmdb.get("/search/person", query=name) or {}).get("results", [])
        except Exception:
            return name, None
        same = [p for p in found if fold(p["name"]) == fold(name) and p.get("known_for_department") == "Acting"]
        return name, (same[0].get("profile_path") or "").strip("/").removesuffix(".jpg") if len(same) == 1 else ""

    with concurrent.futures.ThreadPoolExecutor(WORKERS) as pool:
        for name, face in pool.map(one, names):
            if face is not None:
                cache["faces"][name] = face
    save(CACHE, cache)


# MARK: putting both together

SMALL = set("le la les l un une des du de d the a an of and et mr mrs mme m dr roi reine prince princesse chef capitaine "
            "king queen princess captain adulte adult voice voix".split())
CHILD = re.compile(r"\b(enfant|jeune|petite?|bebe|ans|child|young|kid|baby|chant|singing)\b")


def words(s):
    return set(fold(s).split()) - SMALL or set(fold(s).split())


def match(names, rows):
    """The row whose character is this one, by any of its names: the same words, or all of one's words in the other's."""
    best = None
    for name in filter(None, names):
        w = words(name)
        for r in rows:
            for other in filter(None, r[1:3]):
                x = words(other)
                if not w or not x or not (w <= x or x <= w):
                    continue
                same_age = bool(CHILD.search(fold(r[1]))) == bool(CHILD.search(fold(name)))
                score = (same_age, len(w & x) / len(w | x))
                if best is None or score > best[0]:
                    best = (score, r)
    return best[1] if best else None


def shown(cache):
    """{film id: [[character, English character, original voice, French voice, original voice's face]]}"""
    out = {}
    for i in cache["tmdb"].keys() | cache["wiki"].keys():
        _, cast, heard = cache["tmdb"].get(i, ["", [], 0])
        original, french = voices(cache["wiki"].get(i, ["", "", ""])[2])
        if not heard and not french:
            continue  # filmed with actors, or nothing says these are voices
        by_name = {fold(r[0]): r for r in cast}
        rows, used = [], set()
        if original and (not cast or any(fold(r[0]) in by_name for r in original)):
            for name, role, other in original:
                t = by_name.get(fold(name))
                if not CHILD.search(fold(role)) or len(original) <= MAIN:
                    rows.append([[role, other], t[2] if t else role if other else "", name, t[1] if t else ""])
        else:
            rows = [[[r[2], ""], r[2], r[0], r[1]] for r in cast if r[2]]
        # A character once: not again for the one who sings, or for another age
        rows = [r for n, r in enumerate(rows) if not any(words(r[0][0]) == words(o[0][0]) for o in rows[:n])]
        # TMDB names each part of someone with several: its English name only holds when it's the same one
        rows = [[r[0], r[1] if r[1] == r[0][0] or r[0][1] or sum(o[2] == r[2] for o in rows) == 1 else "", *r[2:]] for r in rows]
        film = []
        for roles, en, name, face in rows[:MAIN]:
            dub = match(roles + [en], [r for r in french if r[0] + r[1] not in used])
            used.add(dub[0] + dub[1] if dub else "")
            # Its French name: in brackets, on the French list when the first one is the English name, else as listed
            role = roles[1] or (dub[1] if dub and fold(roles[0]) == fold(en) else roles[0])
            film.append([role, en, name, dub[0] if dub else "", face])
        if not film:
            film = [[role, "", "", name, ""] for name, role, _ in french[:MAIN]]
        if film:
            out[i] = [[c[:1].upper() + c[1:], e, o, f, p] for c, e, o, f, p in film]
        if i in FIXED:
            faces = {fold(r[0]): r[1] for r in cast}
            out[i] = [[*r, faces.get(fold(r[2]), "")] for r in FIXED[i]]
    return out


def build():
    cache = load(CACHE, None)
    if not cache:
        sys.exit("Nothing read yet: run without --build first")
    wanted, folk, index, out = films(), [], {}, {}

    def place(name, face):
        if not name:
            return -1
        if (name, face) not in index:
            index[(name, face)] = len(folk)
            folk.append([name, face])
        return index[(name, face)]

    for i, rows in sorted(shown(cache).items()):
        if i in wanted:
            out[i] = [[c, e if e and fold(e) != fold(c) else "", place(o, p), place(f, cache["faces"].get(f) or "")] for c, e, o, f, p in rows]
    save(OUT, {"format": 1, "built": datetime.datetime.now().strftime("%Y-%m-%dT%H:%M"), "people": folk, "films": out})
    dubbed = [r for r in out.values() if any(x[3] >= 0 for x in r)]
    heard = {x[3] for r in dubbed for x in r if x[3] >= 0}
    print(f"{len(out)} of {len(wanted)} animated films, {len(dubbed)} with French voices; {len(heard)} French voices, "
          f"{sum(1 for k in heard if folk[k][1])} with a photo; {round(OUT.stat().st_size / 1e6, 1)} MB")


def update():
    tmdb.KEY, tmdb.PACE = tmdb.key(), 0.05
    cache, today = load(CACHE, {"wiki": {}, "tmdb": {}, "faces": {}}), datetime.date.today()
    all_films = films()
    print(len(all_films), "animated films", flush=True)
    wiki(all_films, cache, today)
    credits(all_films, cache, today)
    portraits(cache)


if __name__ == "__main__":
    if "--build" not in sys.argv:
        update()
    build()
