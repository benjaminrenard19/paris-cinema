#!/usr/bin/env python3
"""Print the next TestFlight build number: the latest one on App Store Connect, one step higher.

    python3 scripts/next_build.py KEY_ID ISSUER_ID KEY_PATH BUNDLE_ID

Xcode Cloud numbers its own builds 21, 22, 23…, so this one adds to the second part instead
(21 -> 21.1 -> 21.2): always higher than the last build, never a number Xcode Cloud will want.
Only the standard library and openssl are used.
"""
import base64
import json
import subprocess
import sys
import time
import urllib.parse
import urllib.request

API = "https://api.appstoreconnect.apple.com/v1/"


def b64(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=")


def raw_signature(der):
    """openssl's DER signature as the 64 bytes a token needs (r then s)."""
    i, out = 2, b""
    for _ in range(2):
        size = der[i + 1]
        out += der[i + 2:i + 2 + size].lstrip(b"\0").rjust(32, b"\0")
        i += 2 + size
    return out


def token(key_id, issuer, key_path):
    now = int(time.time())
    head = {"alg": "ES256", "kid": key_id, "typ": "JWT"}
    body = {"iss": issuer, "iat": now, "exp": now + 300, "aud": "appstoreconnect-v1"}
    text = b64(json.dumps(head).encode()) + b"." + b64(json.dumps(body).encode())
    der = subprocess.run(["openssl", "dgst", "-sha256", "-sign", key_path],
                         input=text, stdout=subprocess.PIPE, check=True).stdout
    return (text + b"." + b64(raw_signature(der))).decode()


def get(path, auth, **query):
    url = API + path + "?" + urllib.parse.urlencode(query)
    req = urllib.request.Request(url, headers={"Authorization": "Bearer " + auth})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)["data"]


def following(versions):
    """The number after the highest: 21 -> 21.1, 21.9 -> 21.10, none yet -> 1."""
    known = [tuple(int(p) for p in v.split(".")) for v in versions]
    if not known:
        return "1"
    top = max(known) + (0,)
    return f"{top[0]}.{top[1] + 1}"


def main():
    key_id, issuer, key_path, bundle = sys.argv[1:5]
    auth = token(key_id, issuer, key_path)
    # The filter also returns ids that only start with this one
    apps = [a for a in get("apps", auth, **{"filter[bundleId]": bundle}) if a["attributes"]["bundleId"] == bundle]
    if not apps:
        sys.exit(f"No app {bundle} on App Store Connect")
    builds = get("builds", auth, **{"filter[app]": apps[0]["id"], "sort": "-uploadedDate", "limit": 200, "fields[builds]": "version"})
    print(following([b["attributes"]["version"] for b in builds]))


if __name__ == "__main__":
    main()
