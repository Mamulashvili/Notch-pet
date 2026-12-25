#!/bin/bash
# Makes the versions for other people, in dist/.
#   VERSION=1.0.1 BUILD=2 ./release.sh github     signed and notarized DMG
#   VERSION=1.0.1 BUILD=2 ./release.sh appstore   signed package to upload with Apple's Transporter app
#   ./release.sh test                           unsigned DMG, to try the packaging only
# Uploads nothing except the DMG that "github" sends to Apple's notary service.
set -euo pipefail
cd "$(dirname "$0")"
TEAM="Q63G74WNR3"          # personal team; never sign with another one
PROFILE="notchfriend"      # saved with: xcrun notarytool store-credentials notchfriend
export VERSION="${VERSION:-1.0.1}" BUILD="${BUILD:-2}"
MODE="${1:-}"
APP="NotchFriend.app"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

identity() {   # prints the certificate of our team whose name starts with $1
  local id
  id="$(security find-identity -v | sed -n "s/.*\"\($1: .*($TEAM)\)\".*/\1/p" | head -1)"
  if [ -z "$id" ]; then
    echo "No \"$1\" certificate for team $TEAM on this Mac. Create it in Xcode › Settings › Accounts › Manage Certificates." >&2
    return 1
  fi
  echo "$id"
}
make_dmg() {
  mkdir -p dist "$WORK/dmg"
  ditto "$APP" "$WORK/dmg/$APP"
  ln -s /Applications "$WORK/dmg/Applications"
  hdiutil create -quiet -ov -volname NotchFriend -srcfolder "$WORK/dmg" -format UDZO "$1"
}

case "$MODE" in
  test)
    ./build.sh --universal
    make_dmg "dist/NotchFriend-$VERSION-unsigned.dmg"
    echo "Made dist/NotchFriend-$VERSION-unsigned.dmg (for testing only)" ;;
  github)
    ID="$(identity "Developer ID Application")"
    ./build.sh --universal
    codesign --force --options runtime --timestamp --entitlements NotchFriend.entitlements --sign "$ID" "$APP"
    codesign --verify --strict "$APP"
    DMG="dist/NotchFriend-$VERSION.dmg"
    make_dmg "$DMG"
    codesign --force --timestamp --sign "$ID" "$DMG"
    xcrun notarytool submit "$DMG" --keychain-profile "$PROFILE" --wait
    xcrun stapler staple "$DMG"
    spctl --assess --type open --context context:primary-signature --verbose "$DMG"
    echo "Ready: $DMG" ;;
  appstore)
    ID="$(identity "Apple Distribution")"
    INSTALLER="$(identity "3rd Party Mac Developer Installer")"
    ./build.sh --universal
    ENT="$WORK/app.entitlements"
    cp NotchFriend.entitlements "$ENT"
    # Mac App Store profile from developer.apple.com, needed for TestFlight. Not kept in Git.
    if [ -f NotchFriend.provisionprofile ]; then
      cp NotchFriend.provisionprofile "$APP/Contents/embedded.provisionprofile"
      /usr/libexec/PlistBuddy -c "Add :com.apple.application-identifier string $TEAM.io.github.mamulashvili.notchfriend" \
        -c "Add :com.apple.developer.team-identifier string $TEAM" "$ENT"
    else
      echo "Note: no NotchFriend.provisionprofile here. TestFlight will not work with this build." >&2
    fi
    xattr -cr "$APP"
    codesign --force --options runtime --timestamp --entitlements "$ENT" --sign "$ID" "$APP"
    codesign --verify --strict "$APP"
    mkdir -p dist
    productbuild --component "$APP" /Applications --sign "$INSTALLER" "dist/NotchFriend-$VERSION-$BUILD.pkg"
    echo "Ready: dist/NotchFriend-$VERSION-$BUILD.pkg. Upload it with Transporter." ;;
  *) sed -n '2,6p' "$0"; exit 2 ;;
esac
