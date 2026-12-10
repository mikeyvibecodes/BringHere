#!/bin/zsh
# Builds BringHere.app.
#
#   ./scripts/build.sh            build into ./build/BringHere.app
#   ./scripts/build.sh --install  build, copy to /Applications and open it
#   ./scripts/build.sh --zip      build and create ./build/BringHere.zip
#   ./scripts/build.sh --release  build and create both BringHere.dmg and BringHere.zip
set -euo pipefail
cd "$(dirname "$0")/.."

ROOT=$PWD
BUILD="$ROOT/build"
APP="$BUILD/BringHere.app"

echo "→ Cleaning"
rm -rf "$BUILD"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo "→ Compiling (universal: Apple silicon + Intel)"
for arch in arm64 x86_64; do
  swiftc -O -swift-version 5 -target "$arch-apple-macos13.0" Sources/main.swift \
    -o "$BUILD/BringHere-$arch" \
    -framework Cocoa -framework Carbon -framework ServiceManagement
done
lipo -create "$BUILD"/BringHere-arm64 "$BUILD"/BringHere-x86_64 -output "$APP/Contents/MacOS/BringHere"
rm "$BUILD"/BringHere-arm64 "$BUILD"/BringHere-x86_64

echo "→ Making the app icon"
swift scripts/make-icon.swift "$BUILD" >/dev/null
ICONSET="$BUILD/AppIcon.iconset"
mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
  sips -z $s $s "$BUILD/logo-1024.png" --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) "$BUILD/logo-1024.png" --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$ICONSET" "$BUILD/logo-1024.png"

cp Resources/Info.plist "$APP/Contents/Info.plist"

echo "→ Signing (ad-hoc)"
codesign --force --sign - "$APP"

echo "✓ Built $APP"

case "${1:-}" in
  --install)
    pkill -x BringHere 2>/dev/null || true
    rm -rf /Applications/BringHere.app
    # A new build is a "new app" to macOS, so clear the old permission entry
    # (otherwise the switch looks on in Settings but doesn't work).
    tccutil reset Accessibility com.mikeyvibecodes.bringhere >/dev/null 2>&1 || true
    cp -R "$APP" /Applications/
    echo "✓ Installed to /Applications/BringHere.app"
    open /Applications/BringHere.app
    ;;
  --zip|--release)
    ditto -c -k --keepParent "$APP" "$BUILD/BringHere.zip"
    echo "✓ Created $BUILD/BringHere.zip"
    if [[ "$1" == "--release" ]]; then
      # Disk image: BringHere.app next to an Applications shortcut, so users just drag one onto the other.
      STAGE="$BUILD/dmg"
      mkdir -p "$STAGE"
      cp -R "$APP" "$STAGE/"
      ln -s /Applications "$STAGE/Applications"
      hdiutil create -volname "BringHere" -srcfolder "$STAGE" -fs HFS+ -format UDZO -ov \
        "$BUILD/BringHere.dmg" >/dev/null
      rm -rf "$STAGE"
      echo "✓ Created $BUILD/BringHere.dmg"
    fi
    ;;
esac
