#!/bin/zsh
# Sade.app paketini üretir: ./scripts/build-app.sh [--install] [--dmg]
#   --install  ~/Applications/Sade.app olarak kurar ve açar
#   --dmg      build/Sade.dmg üretir
set -euo pipefail

ROOT="${0:A:h:h}"
cd "$ROOT"

VERSION="${SADE_VERSION:-1.0.0}"
BUILD_NUMBER="${SADE_BUILD:-$(date +%Y%m%d%H%M)}"
APP="build/Sade.app"

echo "→ Derleniyor (Apple Silicon + Intel)…"
swift build -c release --arch arm64 --arch x86_64 >/dev/null
BIN="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/Sade"

echo "→ Paket hazırlanıyor…"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources/tr.lproj"
cp "$BIN" "$APP/Contents/MacOS/Sade"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key><string>tr</string>
    <key>CFBundleLocalizations</key><array><string>tr</string></array>
    <key>CFBundleExecutable</key><string>Sade</string>
    <key>CFBundleIdentifier</key><string>com.ozdmrysn.sade</string>
    <key>CFBundleName</key><string>Sade</string>
    <key>CFBundleDisplayName</key><string>Sade</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>${VERSION}</string>
    <key>CFBundleVersion</key><string>${BUILD_NUMBER}</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleIconName</key><string>AppIcon</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSHumanReadableCopyright</key><string>© 2026 Yasin Özdemir. MIT lisansı.</string>
</dict>
</plist>
PLIST

echo '"CFBundleDisplayName" = "Sade";' > "$APP/Contents/Resources/tr.lproj/InfoPlist.strings"

echo "→ Simge derleniyor…"
TMP="$(mktemp -d)"
ICONSET="$TMP/Assets.xcassets/AppIcon.appiconset"
mkdir -p "$ICONSET"
[[ -f Resources/icon/icon-1024.png ]] || swift scripts/make-icon.swift Resources/icon >/dev/null
for size in 16 32 128 256 512; do
  sips -z $size $size Resources/icon/icon-1024.png --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z $double $double Resources/icon/icon-1024.png --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
done
cat > "$ICONSET/Contents.json" <<'JSON'
{
  "images" : [
    { "filename" : "icon_16x16.png", "idiom" : "mac", "scale" : "1x", "size" : "16x16" },
    { "filename" : "icon_16x16@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "16x16" },
    { "filename" : "icon_32x32.png", "idiom" : "mac", "scale" : "1x", "size" : "32x32" },
    { "filename" : "icon_32x32@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "32x32" },
    { "filename" : "icon_128x128.png", "idiom" : "mac", "scale" : "1x", "size" : "128x128" },
    { "filename" : "icon_128x128@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "128x128" },
    { "filename" : "icon_256x256.png", "idiom" : "mac", "scale" : "1x", "size" : "256x256" },
    { "filename" : "icon_256x256@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "256x256" },
    { "filename" : "icon_512x512.png", "idiom" : "mac", "scale" : "1x", "size" : "512x512" },
    { "filename" : "icon_512x512@2x.png", "idiom" : "mac", "scale" : "2x", "size" : "512x512" }
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}
JSON
echo '{ "info" : { "author" : "xcode", "version" : 1 } }' > "$TMP/Assets.xcassets/Contents.json"
xcrun actool "$TMP/Assets.xcassets" --compile "$APP/Contents/Resources" --platform macosx \
  --minimum-deployment-target 14.0 --app-icon AppIcon --output-partial-info-plist "$TMP/partial.plist" >/dev/null
if [[ ! -f "$APP/Contents/Resources/AppIcon.icns" ]]; then
  # actool icns üretmediyse iconutil ile üret
  mkdir -p "$TMP/AppIcon.iconset"
  cp "$ICONSET"/*.png "$TMP/AppIcon.iconset/"
  iconutil -c icns "$TMP/AppIcon.iconset" -o "$APP/Contents/Resources/AppIcon.icns"
fi
rm -rf "$TMP"

echo "→ İmzalanıyor (yerel, ad-hoc)…"
codesign --force --deep --sign - "$APP" >/dev/null 2>&1
codesign --verify "$APP"

echo "✓ $APP ($(du -sh "$APP" | cut -f1))"

if [[ " $* " == *" --install "* ]]; then
  DEST="$HOME/Applications/Sade.app"
  mkdir -p "$HOME/Applications"
  if pgrep -xq Sade; then
    pkill -x Sade || true
    sleep 1
  fi
  rm -rf "$DEST"
  cp -R "$APP" "$DEST"
  open "$DEST"
  echo "✓ Kuruldu ve açıldı: $DEST"
fi

if [[ " $* " == *" --dmg "* ]]; then
  echo "→ DMG hazırlanıyor…"
  STAGE="$(mktemp -d)"
  cp -R "$APP" "$STAGE/"
  ln -s /Applications "$STAGE/Uygulamalar"
  rm -f build/Sade.dmg
  hdiutil create -volname "Sade" -srcfolder "$STAGE" -ov -format UDZO build/Sade.dmg >/dev/null
  rm -rf "$STAGE"
  echo "✓ build/Sade.dmg ($(du -sh build/Sade.dmg | cut -f1))"
fi
