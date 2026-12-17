#!/usr/bin/env python3
"""Deletes old test accounts whose simulator is gone, with Firebase admin rights.

clean_test_accounts.py can only remove accounts whose sign-in key is still in a simulator. For older
test accounts, this script uses a service account key (Firebase console › Project settings ›
Service accounts › Generate new private key; keep the file outside the repo).

    python3 scripts/clean_orphan_accounts.py --key ~/secrets/sloth-cinema-admin.json UID [UID...]
    python3 scripts/clean_orphan_accounts.py --key ... --dry-run UID [UID...]

It refuses any id listed in scripts/human-accounts.json.
"""
import base64
import json
import os
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request

DB = "https://sloth-cinema-default-rtdb.europe-west1.firebasedatabase.app"
PROJECT = "sloth-cinema"
HERE = os.path.dirname(os.path.abspath(__file__))
SCOPES = "https://www.googleapis.com/auth/firebase.database https://www.googleapis.com/auth/userinfo.email " \
         "https://www.googleapis.com/auth/cloud-platform"


def b64(b):
    return base64.urlsafe_b64encode(b).rstrip(b"=").decode()


def access_token(key_path):
    """OAuth token for the service account (a JWT signed with openssl: no extra Python packages)."""
    with open(key_path) as f:
        sa = json.load(f)
    now = int(time.time())
    head = b64(json.dumps({"alg": "RS256", "typ": "JWT"}).encode())
    claims = b64(json.dumps({"iss": sa["client_email"], "scope": SCOPES, "aud": sa["token_uri"],
                             "iat": now, "exp": now + 3600}).encode())
    msg = f"{head}.{claims}".encode()
    with tempfile.NamedTemporaryFile("w", delete=False) as k:
        k.write(sa["private_key"])
    try:
        sig = subprocess.run(["openssl", "dgst", "-sha256", "-sign", k.name], input=msg,
                             capture_output=True, check=True).stdout
    finally:
        os.unlink(k.name)
    body = urllib.parse.urlencode({"grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
                                   "assertion": f"{head}.{claims}.{b64(sig)}"}).encode()
    with urllib.request.urlopen(urllib.request.Request(sa["token_uri"], data=body)) as r:
        return json.load(r)["access_token"]


class Admin:
    def __init__(self, tok, dry):
        self.tok, self.dry = tok, dry

    def req(self, url, method="GET", data=None):
        r = urllib.request.Request(url, method=method, data=None if data is None else json.dumps(data).encode(),
                                   headers={"Authorization": f"Bearer {self.tok}", "Content-Type": "application/json"})
        with urllib.request.urlopen(r, timeout=60) as resp:
            t = resp.read().decode()
            return json.loads(t) if t else None

    def get(self, path, shallow=False):
        return self.req(f"{DB}/{path}.json" + ("?shallow=true" if shallow else ""))

    def wipe(self, paths):
        if paths and not self.dry:
            self.req(f"{DB}/.json", "PATCH", {p: None for p in paths})

    def delete_user(self, uid):
        if self.dry:
            return
        try:
            self.req(f"https://identitytoolkit.googleapis.com/v1/projects/{PROJECT}/accounts:delete",
                     "POST", {"localId": uid})
        except urllib.error.HTTPError as e:
            if e.code != 400:  # 400: already gone
                raise


def main():
    args = sys.argv[1:]
    dry = "--dry-run" in args
    args = [a for a in args if a != "--dry-run"]
    if "--key" not in args:
        sys.exit(__doc__)
    i = args.index("--key")
    key = os.path.expanduser(args[i + 1])
    uids = set(args[:i] + args[i + 2:])
    with open(os.path.join(HERE, "human-accounts.json")) as f:
        humans = {a["uid"] for a in json.load(f)["accounts"]}
    if uids & humans:
        sys.exit(f"Refused: {', '.join(uids & humans)} listed in human-accounts.json")
    if not uids:
        sys.exit("No ids given.")

    a = Admin(access_token(key), dry)
    paths = []
    for uid in uids:
        for node in ("ratings", "players", "friends", "backups", "ballots", "mail"):
            if a.get(f"{node}/{uid}", shallow=True) is not None:
                paths.append(f"{node}/{uid}")
    for node in ("guess", "guessAt"):
        for day, who in (a.get(node) or {}).items():
            paths += [f"{node}/{day}/{u}" for u in uids if isinstance(who, dict) and u in who]
    for key_, mail in (a.get("mail") or {}).items():  # mail they sent to others
        paths += [f"mail/{key_}/{k}" for k, m in mail.items() if isinstance(m, dict) and m.get("u") in uids]
    names = {v: n for n, v in (a.get("tournamentNames") or {}).items()}
    for tid, t in (a.get("tournaments") or {}).items():
        if t.get("o") in uids:
            others = (set(t.get("m") or {}) | set(t.get("i") or {})) - uids
            if others:
                print(f"tournaments/{tid} kept: owned by a test account but others play in it")
                continue
            paths.append(f"tournaments/{tid}")
            if tid in names:
                paths.append(f"tournamentNames/{names[tid]}")
        else:
            for part in ("m", "i", "s", "b"):
                paths += [f"tournaments/{tid}/{part}/{u}" for u in uids if u in (t.get(part) or {})]
    # A multi-path update can't name a path and one of its children
    paths = sorted(set(paths))
    paths = [p for p in paths if not any(p.startswith(q + "/") for q in paths)]
    for p in paths:
        print(("would remove " if dry else "removing ") + p)
    a.wipe(paths)
    for uid in uids:
        a.delete_user(uid)
        print(("would delete" if dry else "deleted") + f" anonymous account {uid}")


if __name__ == "__main__":
    main()
