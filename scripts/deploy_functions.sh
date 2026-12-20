#!/bin/zsh
# Deploys functions/ (the push for invitations to play the film of the day with friends) to Firebase.
#
#   scripts/deploy_functions.sh <APNs key ID>
#
# Needs, once: the Firebase project on the Blaze plan, Node.js (nodejs.org), `npx firebase-tools login`,
# and the APNs key from developer.apple.com saved as ~/.appstoreconnect/private_keys/AuthKey_<ID>.p8.
# The key goes to Secret Manager (never into the repo); its ID goes to functions/.env.
set -euo pipefail
cd "${0:A:h}/.."

KEY_ID="${1:?usage: scripts/deploy_functions.sh <APNs key ID>}"
KEY_PATH="$HOME/.appstoreconnect/private_keys/AuthKey_${KEY_ID}.p8"
[[ -f "$KEY_PATH" ]] || { echo "✗ Missing $KEY_PATH"; exit 1; }
command -v npx >/dev/null || { echo "✗ Node.js isn't installed (nodejs.org)"; exit 1; }
FB=(npx --yes firebase-tools@latest --project sloth-cinema)

echo "APNS_KEY_ID=$KEY_ID" > functions/.env
(cd functions && npm install --omit=dev --no-audit --no-fund)
"${FB[@]}" functions:secrets:set APNS_KEY --data-file "$KEY_PATH" --force
"${FB[@]}" deploy --only functions --force
echo "✓ Deployed. Logs: npx firebase-tools functions:log --project sloth-cinema"
