#!/bin/zsh
# Send a new build of Sloth Cinema to App Store Connect (TestFlight).
#
#   scripts/release.sh            next build number, archive, sign, upload
#   scripts/release.sh --dry-run  same, but export the .ipa to build/ instead of uploading
#
# The build number comes from App Store Connect (scripts/next_build.py), so the project file is never changed.
# Signing uses the App Store Connect API key in ~/.appstoreconnect/private_keys/AuthKey_<KEY_ID>.p8.
# Key ID and issuer ID are not secret; the .p8 file is, and stays out of the repo.
set -euo pipefail

KEY_ID="${ASC_KEY_ID:-HJK82VFHD3}"
ISSUER_ID="${ASC_ISSUER_ID:-b850643f-d41a-4cd8-8657-afac7393fbe9}"
KEY_PATH="$HOME/.appstoreconnect/private_keys/AuthKey_${KEY_ID}.p8"
TEAM_ID="C8X93FV7HX"
SCHEME="ParisCinema"
BUNDLE_ID="com.benjaminrenard.pariscinema"

cd "${0:A:h}/.."
PROJECT="ParisCinema.xcodeproj"
PBX="$PROJECT/project.pbxproj"

DRY=0
[[ "${1:-}" == "--dry-run" ]] && DRY=1

[[ -f "$KEY_PATH" ]] || { echo "Missing API key: $KEY_PATH"; exit 1; }

# 1. Next build number: one step above the latest build Apple has, whoever sent it (Xcode Cloud included)
NEW=$(python3 scripts/next_build.py "$KEY_ID" "$ISSUER_ID" "$KEY_PATH" "$BUNDLE_ID") \
  || { echo "✗ Couldn't read the latest build number from App Store Connect"; exit 1; }
# Apple lists a new build only after processing it (10–30 min): never go below the last number this Mac uploaded
LAST_FILE="$(git rev-parse --git-common-dir)/sloth-last-build"
NEW=$(python3 - "$NEW" "$(cat "$LAST_FILE" 2>/dev/null)" <<'PY'
import sys
new, last = sys.argv[1], sys.argv[2]
t = lambda v: tuple(int(p) for p in v.split("."))
if last and t(last) >= t(new):
    top = t(last) + (0,)
    new = f"{top[0]}.{top[1] + 1}"
print(new)
PY
)
VERSION=$(grep -m1 -o 'MARKETING_VERSION = [0-9.]*' "$PBX" | grep -o '[0-9.]*$')
echo "▶ Sloth Cinema $VERSION ($NEW)"

# 1b. Every update comes with a note and a picture for "What's new" (ParisCinema/whats-new.json, newest first).
#     NO_NEWS=1 sends a build without one (a fix nobody will notice).
NEWS=$(python3 -c 'import json; print(json.load(open("ParisCinema/whats-new.json"))["items"][0]["id"])') \
  || { echo "✗ ParisCinema/whats-new.json is missing or broken"; exit 1; }
NEWS_FILE="$(git rev-parse --git-common-dir)/sloth-last-whats-new"
if [[ "${NO_NEWS:-0}" != 1 ]]; then
  if [[ "$NEWS" == "$(cat "$NEWS_FILE" 2>/dev/null)" ]]; then
    echo "✗ No new note in ParisCinema/whats-new.json since the last build (still \"$NEWS\")."
    echo "  Add one at the top of the list, with a screenshot in Assets.xcassets, or run with NO_NEWS=1."
    exit 1
  fi
  echo "  What's new: $NEWS"
fi

# 1b bis. Every note added since the last build has a picture, NO_NEWS or not: a note never ships without one.
NO_PICTURE=$(python3 - "$(cat "$NEWS_FILE" 2>/dev/null)" <<'PY'
import json, pathlib, sys
items = json.load(open("ParisCinema/whats-new.json"))["items"]
ids = [i["id"] for i in items]
# Newest first: the notes above the last one shipped are new (only the newest when we can't tell)
new = items[:ids.index(sys.argv[1])] if sys.argv[1] in ids else items[:1]
for i in new:
    name = i.get("image")
    folder = pathlib.Path(f"ParisCinema/Assets.xcassets/{name}.imageset")
    if not name:
        print(f"    {i['id']}: no \"image\"")
    elif not any(f.suffix.lower() in (".png", ".jpg", ".jpeg", ".heic", ".pdf") for f in folder.glob("*")):
        print(f"    {i['id']}: {name} has no picture in Assets.xcassets")
PY
) || { echo "✗ Couldn't check the pictures of the What's new notes"; exit 1; }
if [[ -n "$NO_PICTURE" ]]; then
  echo "✗ Every What's new note needs a picture. Missing:"
  echo "$NO_PICTURE"
  echo "  Add a screenshot to ParisCinema/Assets.xcassets and its name as the note's \"image\"."
  exit 1
fi

# 1c. The tour of every feature (ParisCinema/features.json) keeps up: each What's new note belongs to a feature there.
MISSING=$(python3 - <<'PY'
import json
notes = [i["id"] for i in json.load(open("ParisCinema/whats-new.json"))["items"]]
tour = json.load(open("ParisCinema/features.json"))
covered = {n for c in tour["chapters"] for f in c["features"] for n in f.get("notes", [])}
print(" ".join(n for n in notes if n not in covered))
PY
) || { echo "✗ ParisCinema/features.json is missing or broken"; exit 1; }
if [[ -n "$MISSING" ]]; then
  echo "✗ The feature tour doesn't cover: $MISSING"
  echo "  Add or update a feature in ParisCinema/features.json (English and French) and list the note in its \"notes\"."
  exit 1
fi

AUTH=(-allowProvisioningUpdates
      -authenticationKeyPath "$KEY_PATH"
      -authenticationKeyID "$KEY_ID"
      -authenticationKeyIssuerID "$ISSUER_ID")

ARCHIVE="build/SlothCinema-$VERSION-$NEW.xcarchive"
OPTIONS="build/ExportOptions.plist"
mkdir -p build

# 2. Archive a Release build for devices
if ! xcodebuild -project "$PROJECT" -scheme "$SCHEME" -configuration Release \
      -destination "generic/platform=iOS" -archivePath "$ARCHIVE" "${AUTH[@]}" \
      CURRENT_PROJECT_VERSION="$NEW" archive -quiet; then
  echo "✗ Archive failed"; exit 1
fi

# 3. Sign for the App Store and upload (or just export with --dry-run)
DEST=upload; (( DRY )) && DEST=export
cat > "$OPTIONS" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>$DEST</string>
  <key>teamID</key><string>$TEAM_ID</string>
  <key>signingStyle</key><string>automatic</string>
  <key>manageAppVersionAndBuildNumber</key><false/>
  <key>uploadSymbols</key><true/>
</dict></plist>
EOF
if ! xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportOptionsPlist "$OPTIONS" \
      -exportPath "build/export-$NEW" "${AUTH[@]}"; then
  echo "✗ Export/upload failed"; exit 1
fi

if (( DRY )); then
  echo "✓ Dry run OK: signed app in build/export-$NEW"
  exit 0
fi

echo "$NEW" > "$LAST_FILE"
[[ "${NO_NEWS:-0}" != 1 ]] && echo "$NEWS" > "$NEWS_FILE"
echo "✓ Uploaded $VERSION ($NEW). It shows in TestFlight once Apple has processed it (usually 10–30 min)."
