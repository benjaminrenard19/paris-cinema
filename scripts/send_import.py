#!/usr/bin/env python3
"""Sends films read from someone's screen recording to their phone, through Firebase (imports/<uid>).

The app takes it the next time it opens (ParisCinema/PendingImport.swift): sure films go straight into
Watched, and it asks once about the doubtful ones. Each import has an id the phone remembers, so it is
applied only once.

    python3 scripts/send_import.py --key SDK/<admin key>.json --uid <their id> read.json [--dry-run]

read.json: the films read from the recording, one object each, as the app's RecordingReader gives them:
{title, year, stars, votes: {stars: frames}, frames, doubtful, listYear, match: film id or null}.
"""
import datetime
import json
import os
import sys
import time
import uuid

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import clean_orphan_accounts as admin  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def film_dates():
    dates = {}
    for path in ("data/paris-cinema.json", "data/history.json"):
        with open(os.path.join(ROOT, path)) as f:
            for film in json.load(f)["films"]:
                dates.setdefault(film["id"], film["date"])
    return dates


def day_seen(release, list_year, year_read):
    """Same rule as the app's "Year of the list": seen in the list's year, on the release day if it came out
    then, else on 1 January, or 31 December for a preview of a film out the year after."""
    today = datetime.date.today().isoformat()
    if list_year:
        y = int(list_year)
        if release and release.startswith(f"{y + 1}-"):
            d = f"{y}-12-31"
        elif release and release.startswith(f"{y}-"):
            d = release
        else:
            d = f"{y}-01-01"
    else:
        d = release or (f"{year_read}-01-01" if year_read else today)
    return min(d, today)


def build(read, dates):
    sure, ask = [], []
    by_film = {}
    for r in read:
        if r.get("match") and not r.get("doubtful"):
            by_film.setdefault(r["match"], []).append(r)
    for fid, reads in by_film.items():
        votes = {}
        for r in reads:
            for k, v in (r.get("votes") or {}).items():
                votes[int(k)] = votes.get(int(k), 0) + v
        best = max(reads, key=lambda r: r["frames"])
        stars = max(votes, key=lambda k: (votes[k], k)) if votes else 0
        item = {"key": fid, "f": fid, "t": best["title"], "y": best["year"], "r": stars,
                "d": day_seen(dates.get(fid), best.get("listYear"), best["year"])}
        # Stars read the same in every frame: sure. Read differently, or not read at all: ask.
        if len(votes) == 1 and stars > 0:
            sure.append(item)
        else:
            ask.append({**item, "q": "stars"})
    seen = set(by_film)
    for i, r in enumerate(read):
        fid = r.get("match")
        if r.get("doubtful"):
            # Only glimpsed: worth asking only when it is a real film not read clearly elsewhere
            if fid and fid not in seen and r.get("conf", 0) >= 0.5:
                seen.add(fid)
                ask.append({"key": fid, "f": fid, "t": r["title"], "y": r["year"], "r": r.get("stars", 0), "q": "film",
                            "d": day_seen(dates.get(fid), r.get("listYear"), r["year"])})
        elif not fid:
            ask.append({"key": f"find-{i}", "t": r["title"], "y": r["year"], "r": r.get("stars", 0), "q": "find",
                        "d": day_seen(None, r.get("listYear"), r["year"])})
    return sure, ask


def main():
    args = sys.argv[1:]
    dry = "--dry-run" in args
    args = [a for a in args if a != "--dry-run"]
    key = args[args.index("--key") + 1]
    uid = args[args.index("--uid") + 1]
    src = [a for a in args if a.endswith(".json") and a != key][0]
    with open(src) as f:
        read = json.load(f)
    sure, ask = build(read, film_dates())
    doc = {"id": uuid.uuid4().hex[:12], "sure": sure, "ask": ask}
    kinds = {q: sum(1 for a in ask if a["q"] == q) for q in ("stars", "film", "find")}
    print(f"{len(sure)} sure, to ask: {kinds['stars']} stars, {kinds['film']} seen?, {kinds['find']} not found")
    for a in ask:
        print(f"  {a['q']:5} {a['t']} ({a['y']}) {a['r']}★ {a['d']}")
    if dry:
        return
    a = admin.Admin(admin.access_token(key), False)
    a.req(f"{admin.DB}/imports/{uid}.json", "PUT", {"j": json.dumps(doc, ensure_ascii=False), "ts": int(time.time() * 1000)})
    print(f"Sent as import {doc['id']} to imports/{uid}")


if __name__ == "__main__":
    main()
