#!/usr/bin/env bash
# Puts the release signing key into the GitHub repository's secrets, for .github/workflows/release.yml.
# The passwords are typed here, hidden, and go straight to GitHub. Nothing is written to disk.
#
#   scripts/set-release-secrets.sh ~/one-glance-upload.jks
set -euo pipefail

repo=simplebash-official/one-glance
keystore=${1:?Usage: $0 path/to/upload-keystore.jks}
keytool=${KEYTOOL:-/opt/homebrew/opt/openjdk@17/bin/keytool}

read -r -p "Key alias [upload]: " alias_name
alias_name=${alias_name:-upload}
read -r -s -p "Keystore password: " store_password
echo
read -r -s -p "Key password (Enter if the same): " key_password
echo
key_password=${key_password:-$store_password}

# Fail here, not in the pipeline, when the alias or password is wrong.
STORE_PASSWORD=$store_password "$keytool" -list -keystore "$keystore" \
  -alias "$alias_name" -storepass:env STORE_PASSWORD >/dev/null

base64 < "$keystore" | gh secret set KEYSTORE_BASE64 --repo "$repo"
printf '%s' "$store_password" | gh secret set KEYSTORE_PASSWORD --repo "$repo"
printf '%s' "$alias_name" | gh secret set KEY_ALIAS --repo "$repo"
printf '%s' "$key_password" | gh secret set KEY_PASSWORD --repo "$repo"
echo "Done. Keep a backup of $keystore: without it, updates cannot be installed over old copies."
