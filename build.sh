#!/bin/bash
# Builds build/Deck.app from the Swift package.
#   ./build.sh                                          dev build: com.matejgerek.deck.dev, local signing identity if present
#   HUB_VERSION=0.1.42 HUB_SIGN_IDENTITY=<id> ./build.sh  release build, what CI runs
set -euo pipefail
cd "$(dirname "$0")"

APP="build/Deck.app"
if [[ -n ${HUB_VERSION:-} ]]; then
  VERSION="$HUB_VERSION" BUNDLE_ID="com.matejgerek.deck" DISPLAY_NAME="Deck"
else
  VERSION="0.0.0" BUNDLE_ID="com.matejgerek.deck.dev" DISPLAY_NAME="Deck Dev"
fi

if ! command -v swiftlint >/dev/null && command -v brew >/dev/null; then
  echo "› Installing SwiftLint"
  HOMEBREW_NO_AUTO_UPDATE=1 brew install swiftlint >/dev/null 2>&1 || echo "› SwiftLint could not be installed with Homebrew"
fi
if command -v swiftlint >/dev/null; then
  echo "› SwiftLint"
  swiftlint lint --strict --quiet
else
  echo "› Skipping SwiftLint (not installed)"
fi

echo "› Compiling"
SWIFT_FLAGS=(-c release --arch arm64)
# The self-hosted CI Mac keeps SwiftPM's build folder outside the checkout, which every run wipes.
if [[ -n ${HUB_BUILD_CACHE:-} ]]; then
  SWIFT_FLAGS+=(--scratch-path "$HUB_BUILD_CACHE/deck")
fi
swift build "${SWIFT_FLAGS[@]}" --product Deck
BIN="$(swift build "${SWIFT_FLAGS[@]}" --show-bin-path)"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/Deck" "$APP/Contents/MacOS/Deck"
sed -e "s/__VERSION__/$VERSION/g" -e "s/__BUILD__/${VERSION##*.}/g" \
    -e "s/__BUNDLE_ID__/$BUNDLE_ID/g" -e "s/__DISPLAY_NAME__/$DISPLAY_NAME/g" \
    Resources/Info.plist > "$APP/Contents/Info.plist"

if [[ ! -f build/AppIcon.icns || scripts/make_icon.swift -nt build/AppIcon.icns ]]; then
  rm -rf build/AppIcon.iconset
  swiftc -O scripts/make_icon.swift -o build/make_icon
  build/make_icon build/AppIcon.iconset
  iconutil -c icns build/AppIcon.iconset -o build/AppIcon.icns
fi
cp build/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

# A stable identity keeps privacy grants across rebuilds; ad hoc signing loses them every time.
if [[ -n ${HUB_SIGN_IDENTITY:-} ]]; then
  IDENTITY="$HUB_SIGN_IDENTITY" LABEL="$HUB_SIGN_IDENTITY"
else
  VALID=$(security find-identity -v -p codesigning 2>/dev/null || true)
  # An Apple-issued certificate keeps keychain access across rebuilds; a self-signed one prompts every time.
  read -r IDENTITY LABEL < <(awk -F'"' '/"Apple Development: / {split($1, a, " "); print a[2], $2; exit}' <<<"$VALID") || true
  if [[ -z ${IDENTITY:-} ]]; then
    IDENTITY=$(awk '/"Hub Personal Signing"/ {print $2; exit}' <<<"$VALID")
    LABEL="Hub Personal Signing"
  fi
  if [[ -z $IDENTITY ]]; then
    read -r IDENTITY LABEL < <(awk -F'"' '/Local Signing"/ {split($1, a, " "); print a[2], $2; exit}' <<<"$VALID") || true
  fi
fi
if [[ -n ${IDENTITY:-} ]]; then
  echo "› Signing with $LABEL"
  codesign --force --sign "$IDENTITY" --identifier "$BUNDLE_ID" "$APP"
else
  echo "› Signing ad hoc (privacy grants reset on every rebuild)"
  codesign --force --sign - --identifier "$BUNDLE_ID" "$APP"
fi
echo "✓ $APP ($BUNDLE_ID $VERSION)"
