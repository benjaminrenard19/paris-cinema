#!/usr/bin/env python3
"""Removes the Firebase accounts Claude made while testing the app in the iOS Simulator.

Every install of the app in a simulator signs in anonymously and keeps its id and refresh token in its
preferences. This script finds those installs on this Mac, signs in as each one and deletes what that
account wrote (shared ratings, leaderboard entry, friend card, cloud backup, ballots, mail, Film of the day
results, tournaments it alone plays in, Film of the day duos it started), then deletes the anonymous account itself.

Accounts on real iPhones are never touched: the script only knows the tokens of simulator installs, and
any id listed in scripts/human-accounts.json is skipped even if a simulator holds it. A tournament that
anyone else has joined is left alone (the test account just leaves it).

    python3 scripts/clean_test_accounts.py            # clean
    python3 scripts/clean_test_accounts.py --dry-run  # only show what would go
"""
import datetime
import glob
import json
import os
import plistlib
import sys
import unicodedata
import urllib.error
import urllib.parse
import urllib.request

KEY = "AIzaSyDhwNYb_7czm9aA0qL_mdWTstSP864TR_w"
DB = "https://sloth-cinema-default-rtdb.europe-west1.firebasedatabase.app"
BUNDLE = "com.benjaminrenard.pariscinema"
HERE = os.path.dirname(os.path.abspath(__file__))
DRY = "--dry-run" in sys.argv


def humans():
    with open(os.path.join(HERE, "human-accounts.json")) as f:
        return {a["uid"] for a in json.load(f)["accounts"]}


def simulator_installs():
    """(uid, refresh token, plist path) for every simulator install of the app that has signed in."""
    root = os.path.expanduser("~/Library/Developer/CoreSimulator/Devices")
    found = {}
    for p in glob.glob(f"{root}/*/data/Containers/Data/Application/*/Library/Preferences/{BUNDLE}.plist") + \
             glob.glob(f"{root}/*/data/Library/Preferences/{BUNDLE}.plist"):
        try:
            with open(p, "rb") as f:
                d = plistlib.load(f)
        except Exception:
            continue
        uid, rt = d.get("communityUid"), d.get("communityRefresh")
        if uid and rt:
            found.setdefault(uid, (rt, p, d))
    return [(u, rt, p, d) for u, (rt, p, d) in found.items()]


def call(url, data=None, method=None, form=False):
    body = None
    headers = {}
    if data is not None:
        if form:
            body = urllib.parse.urlencode(data).encode()
        else:
            body = json.dumps(data).encode()
            headers["Content-Type"] = "application/json"
    req = urllib.request.Request(url, data=body, method=method, headers=headers)
    with urllib.request.urlopen(req, timeout=30) as r:
        txt = r.read().decode()
        return json.loads(txt) if txt else None


def token(rt):
    try:
        j = call(f"https://securetoken.googleapis.com/v1/token?key={KEY}",
                 {"grant_type": "refresh_token", "refresh_token": rt}, form=True)
        return j["id_token"], j["user_id"]
    except urllib.error.HTTPError:
        return None, None  # account already deleted


def fold(name):
    """Same as Tournaments.fold in the app: the key under tournamentNames/."""
    f = unicodedata.normalize("NFKD", name).encode("ascii", "ignore").decode().lower()
    out, dash = "", False
    for ch in f:
        if ch.isascii() and ch.isalnum():
            out += ch
            dash = False
        elif not dash and out:
            out += "-"
            dash = True
    return out.rstrip("-")[:60]


class Account:
    def __init__(self, uid, tok):
        self.uid, self.tok = uid, tok
        self.gone = []

    def url(self, path):
        return f"{DB}/{path}.json?auth={urllib.parse.quote(self.tok)}"

    def get(self, path):
        try:
            return call(self.url(path))
        except urllib.error.HTTPError:
            return None

    def delete(self, path):
        if self.get(path) is None:
            return
        self.gone.append(path)
        if not DRY:
            try:
                call(self.url(path), method="DELETE")
            except urllib.error.HTTPError as e:
                self.gone[-1] += f" (refused: {e.code})"

    def patch_null(self, paths):
        self.gone += paths
        if not DRY:
            call(self.url(""), {p: None for p in paths}, method="PATCH")


def clean(uid, tok, prefs, keep, tests):
    a = Account(uid, tok)
    for node in ("ratings", "players", "friends", "backups", "push"):
        a.delete(f"{node}/{uid}")
    for ceremony in (a.get(f"ballots/{uid}") or {}):
        a.delete(f"ballots/{uid}/{ceremony}")
    for key in (a.get(f"mail/{uid}") or {}):
        a.delete(f"mail/{uid}/{key}")
    # Film of the day: the last 90 days (guessAt entries can't be removed by their author, by design)
    today = datetime.date.today()
    for i in range(90):
        day = (today - datetime.timedelta(days=i)).isoformat()
        a.delete(f"guess/{day}/{uid}")
    # Tournaments this install knows about
    try:
        local = json.loads(prefs.get("tournaments") or "[]")
    except ValueError:
        local = []
    for t in local:
        tid = t.get("id")
        doc = a.get(f"tournaments/{tid}") if tid else None
        if not doc:
            continue
        others = set((doc.get("m") or {}).keys()) | set((doc.get("i") or {}).keys())
        others.discard(uid)
        if doc.get("o") == uid and others <= tests and not (others & keep):
            a.patch_null([f"tournamentNames/{fold(doc.get('n', ''))}", f"tournaments/{tid}"])
        else:
            for part in ("s", "b", "m"):
                a.delete(f"tournaments/{tid}/{part}/{uid}")
            if doc.get("o") == uid:
                a.gone.append(f"tournaments/{tid} kept: someone else plays in it")
    # Film of the day with a friend: the duos it started (only the one who started a duo can delete it)
    try:
        duos = json.loads(prefs.get("filmDuos2") or prefs.get("filmDuos") or "[]")
    except ValueError:
        duos = []
    for d in duos:
        did = d.get("id")
        doc = a.get(f"duos/{did}") if did else None
        if doc and doc.get("o") == uid:
            a.delete(f"duos/{did}")
    if not DRY:
        try:
            call(f"https://identitytoolkit.googleapis.com/v1/accounts:delete?key={KEY}", {"idToken": tok})
            a.gone.append("anonymous account")
        except urllib.error.HTTPError as e:
            a.gone.append(f"anonymous account (refused: {e.code})")
    else:
        a.gone.append("anonymous account")
    return a.gone


def main():
    keep = humans()
    installs = simulator_installs()
    tests = {u for u, *_ in installs if u not in keep}
    if not installs:
        print("No simulator accounts to clean.")
    for uid, rt, path, prefs in installs:
        if uid in keep:
            print(f"{uid}: listed in human-accounts.json, kept")
            continue
        tok, real = token(rt)
        if not tok:
            print(f"{uid}: already gone")
            continue
        if real != uid:
            print(f"{uid}: token belongs to {real}, skipped")
            continue
        gone = clean(uid, tok, prefs, keep, tests)
        print(f"{uid}: {'would remove' if DRY else 'removed'} " + ", ".join(gone))


if __name__ == "__main__":
    main()
