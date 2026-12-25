#!/bin/bash
# Builds NotchFriend.app next to this script, for this Mac only.
#   ./build.sh               this Mac's processor
#   ./build.sh --universal   Apple silicon and Intel
# VERSION and BUILD can be set in the environment. release.sh makes the versions for other people.
set -euo pipefail
cd "$(dirname "$0")"
VERSION="${VERSION:-1.0.1}"
BUILD="${BUILD:-2}"
ARGS=(-c release)
if [ "${1:-}" = "--universal" ]; then ARGS+=(--arch arm64 --arch x86_64); fi
swift build "${ARGS[@]}"
BIN="$(swift build "${ARGS[@]}" --show-bin-path)/NotchFriend"
APP="NotchFriend.app"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$WORK/icon.iconset"
cp "$BIN" "$APP/Contents/MacOS/NotchFriend"
cp PrivacyInfo.xcprivacy "$APP/Contents/Resources/"
"$BIN" --render "$WORK"
for s in 16 32 128 256 512; do
  sips -z $s $s "$WORK/icon.png" --out "$WORK/icon.iconset/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) "$WORK/icon.png" --out "$WORK/icon.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$WORK/icon.iconset" -o "$APP/Contents/Resources/AppIcon.icns"
# The App Store reads these to see which Xcode and SDK made the app.
SDK="$(xcrun --sdk macosx --show-sdk-version)"
SDKBUILD="$(xcrun --sdk macosx --show-sdk-build-version)"
XCODEBUILD="$(xcodebuild -version | awk '/Build version/{print $3}')"
XCODE="$(xcodebuild -version | awk '/^Xcode/{split($2,v,"."); printf "%02d%d%d", v[1], v[2], v[3]}')"
cat > "$APP/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>NotchFriend</string>
<key>CFBundleDisplayName</key><string>NotchFriend</string>
<key>CFBundleIdentifier</key><string>io.github.mamulashvili.notchfriend</string>
<key>CFBundleExecutable</key><string>NotchFriend</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleShortVersionString</key><string>$VERSION</string>
<key>CFBundleVersion</key><string>$BUILD</string>
<key>CFBundleSupportedPlatforms</key><array><string>MacOSX</string></array>
<key>DTPlatformName</key><string>macosx</string>
<key>DTPlatformVersion</key><string>$SDK</string>
<key>DTSDKName</key><string>macosx$SDK</string>
<key>DTSDKBuild</key><string>$SDKBUILD</string>
<key>DTXcode</key><string>$XCODE</string>
<key>DTXcodeBuild</key><string>$XCODEBUILD</string>
<key>LSApplicationCategoryType</key><string>public.app-category.entertainment</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
<key>NSHumanReadableCopyright</key><string>© 2026 Shota Mamulashvili</string>
<key>ITSAppUsesNonExemptEncryption</key><false/>
</dict></plist>
P
codesign --force --options runtime --entitlements NotchFriend.entitlements --sign - "$APP"
echo "Built $PWD/$APP"
