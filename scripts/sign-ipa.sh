#!/bin/bash
set -euo pipefail

INPUT_IPA="${1:?Usage: sign-ipa.sh input.ipa output.ipa}"
OUTPUT_IPA="${2:?Usage: sign-ipa.sh input.ipa output.ipa}"

WORK="$(mktemp -d)"
KEYCHAIN="$WORK/signing.keychain-db"
PROFILE="$WORK/profile.mobileprovision"
P12="$WORK/certificate.p12"
PROFILE_PLIST="$WORK/profile.plist"
trap 'security delete-keychain "$KEYCHAIN" >/dev/null 2>&1 || true; rm -rf "$WORK"' EXIT

for tool in security codesign ditto plutil /usr/libexec/PlistBuddy; do
  command -v "$tool" >/dev/null 2>&1 || { echo "Required tool not found: $tool"; exit 1; }
done

printf '%s' "$CERTIFICATE_P12_BASE64" | base64 --decode > "$P12"
printf '%s' "$PROVISIONING_PROFILE_BASE64" | base64 --decode > "$PROFILE"
test -s "$P12" && test -s "$PROFILE" || { echo "Signing files are empty."; exit 1; }

security create-keychain -p "$(openssl rand -hex 16)" "$KEYCHAIN"
security set-keychain-settings -lut 21600 "$KEYCHAIN"
security unlock-keychain -p "$(security find-generic-password -s __never_exists__ -w 2>/dev/null || true)" "$KEYCHAIN" 2>/dev/null || true
security import "$P12" -k "$KEYCHAIN" -P "$CERTIFICATE_PASSWORD" -T /usr/bin/codesign
security set-key-partition-list -S apple-tool:,apple: -s -k "$(security show-keychain-info "$KEYCHAIN" 2>&1 | sed -n 's/.*password.*//p')" "$KEYCHAIN" >/dev/null 2>&1 || true
security list-keychains -d user -s "$KEYCHAIN" "$HOME/Library/Keychains/login.keychain-db"

IDENTITY="$(security find-identity -v -p codesigning "$KEYCHAIN" | awk -F '"' '/[0-9A-F]{40}/ {print $2; exit}')"
if [ -z "$IDENTITY" ]; then
  echo "No valid Apple code-signing identity was found in the P12 file."
  exit 1
fi

security cms -D -i "$PROFILE" > "$PROFILE_PLIST"
/usr/libexec/PlistBuddy -c 'Print :ExpirationDate' "$PROFILE_PLIST" >/dev/null || { echo "Provisioning profile is invalid."; exit 1; }
EXPIRY="$(/usr/libexec/PlistBuddy -c 'Print :ExpirationDate' "$PROFILE_PLIST")"
echo "Using signing identity: $IDENTITY"
echo "Provisioning profile expiry: $EXPIRY"

mkdir "$WORK/unpacked"
ditto -x -k "$INPUT_IPA" "$WORK/unpacked"
APP="$(find "$WORK/unpacked/Payload" -maxdepth 1 -type d -name '*.app' -print -quit)"
if [ -z "$APP" ]; then
  echo "No .app bundle was found inside the IPA."
  exit 1
fi

APP_ID=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Info.plist")
PROFILE_APP_ID=$(/usr/libexec/PlistBuddy -c 'Print :Entitlements:application-identifier' "$PROFILE_PLIST")
TEAM_ID=$(/usr/libexec/PlistBuddy -c 'Print :TeamIdentifier:0' "$PROFILE_PLIST")
case "$PROFILE_APP_ID" in
  *.*) PROFILE_BUNDLE="${PROFILE_APP_ID#*.}" ;;
  *) echo "Provisioning profile has no valid application identifier."; exit 1 ;;
esac
if [ "$PROFILE_BUNDLE" != "$APP_ID" ] && [ "$PROFILE_BUNDLE" != "*" ] && [[ "$PROFILE_BUNDLE" != *'*' ]]; then
  echo "Bundle ID mismatch: app=$APP_ID profile=$PROFILE_BUNDLE"
  exit 1
fi

cp "$PROFILE" "$APP/embedded.mobileprovision"
ENTITLEMENTS="$WORK/entitlements.plist"
/usr/libexec/PlistBuddy -x -c 'Print :Entitlements' "$PROFILE_PLIST" > "$ENTITLEMENTS"

# Remove old signatures and sign nested code before the main app.
find "$APP" -type d \( -name '*.framework' -o -name '*.appex' -o -name '*.app' \) -prune -print | sort -r > "$WORK/nested.txt"
while IFS= read -r ITEM; do
  [ "$ITEM" = "$APP" ] && continue
  codesign --force --sign "$IDENTITY" --preserve-metadata=identifier,flags "$ITEM" || codesign --force --sign "$IDENTITY" "$ITEM"
done < "$WORK/nested.txt"

find "$APP" -type f \( -name '*.dylib' -o -name '*.so' \) -print | while IFS= read -r LIB; do
  codesign --force --sign "$IDENTITY" "$LIB"
done

codesign --force --sign "$IDENTITY" --entitlements "$ENTITLEMENTS" --generate-entitlement-der "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"

mkdir -p "$(dirname "$OUTPUT_IPA")"
ditto -c -k --sequesterRsrc --keepParent "$WORK/unpacked" "$OUTPUT_IPA"
echo "Signed IPA created: $OUTPUT_IPA"
