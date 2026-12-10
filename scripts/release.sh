#!/bin/zsh
# Send a new build of Sloth Cinema to App Store Connect (TestFlight).
#
#   scripts/release.sh            raise the build number, archive, sign, upload, commit the new number
#   scripts/release.sh --dry-run  same, but export the .ipa to build/ instead of uploading (nothing is committed)
#
# Signing uses the App Store Connect API key in ~/.appstoreconnect/private_keys/AuthKey_<KEY_ID>.p8.
# Key ID and issuer ID are not secret; the .p8 file is, and stays out of the repo.
set -euo pipefail

KEY_ID="${ASC_KEY_ID:-HJK82VFHD3}"
ISSUER_ID="${ASC_ISSUER_ID:-b850643f-d41a-4cd8-8657-afac7393fbe9}"
KEY_PATH="$HOME/.appstoreconnect/private_keys/AuthKey_${KEY_ID}.p8"
TEAM_ID="C8X93FV7HX"
SCHEME="ParisCinema"

cd "${0:A:h}/.."
PROJECT="ParisCinema.xcodeproj"
PBX="$PROJECT/project.pbxproj"

DRY=0
[[ "${1:-}" == "--dry-run" ]] && DRY=1

[[ -f "$KEY_PATH" ]] || { echo "Missing API key: $KEY_PATH"; exit 1; }

# 1. Next build number (Apple refuses one it has already received)
OLD=$(grep -m1 -o 'CURRENT_PROJECT_VERSION = [0-9]*' "$PBX" | grep -o '[0-9]*$')
NEW=$((OLD + 1))
VERSION=$(grep -m1 -o 'MARKETING_VERSION = [0-9.]*' "$PBX" | grep -o '[0-9.]*$')
sed -i '' "s/CURRENT_PROJECT_VERSION = [0-9]*;/CURRENT_PROJECT_VERSION = $NEW;/g" "$PBX"
restore() { sed -i '' "s/CURRENT_PROJECT_VERSION = [0-9]*;/CURRENT_PROJECT_VERSION = $OLD;/g" "$PBX"; }
echo "▶ Sloth Cinema $VERSION ($NEW)"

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
      archive -quiet; then
  restore; echo "✗ Archive failed"; exit 1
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
  restore; echo "✗ Export/upload failed"; exit 1
fi

if (( DRY )); then
  restore
  echo "✓ Dry run OK: signed app in build/export-$NEW (build number left at $OLD)"
  exit 0
fi

# 4. Keep the new build number in git
git add "$PBX"
git commit -q -m "Release $VERSION ($NEW) to TestFlight"
echo "✓ Uploaded $VERSION ($NEW). It shows in TestFlight once Apple has processed it (usually 10–30 min)."
echo "  Commit made; push it when you like."
