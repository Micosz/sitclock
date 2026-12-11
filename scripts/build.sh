#!/bin/bash
# คอมไพล์แล้วห่อเป็น build/SitClock.app
set -euo pipefail
cd "$(dirname "$0")/.."

APP="build/SitClock.app"
VERSION="1.0.0"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

# ต้องมี Xcode Command Line Tools: xcode-select --install
TARGET="$(uname -m)-apple-macos14.0"
LIB="build/lib"
mkdir -p "$LIB"

# 1) SitCore: กฎการนั่ง + สถิติ (ไม่แตะระบบ ทดสอบได้)
swiftc -O -parse-as-library -swift-version 5 -target "$TARGET" -module-name SitCore \
  -emit-library -static -emit-module -emit-module-path "$LIB/SitCore.swiftmodule" \
  Sources/SitCore/*.swift -o "$LIB/libSitCore.a"

# 2) ตัวแอป
swiftc -O -parse-as-library -swift-version 5 -target "$TARGET" \
  -I "$LIB" -L "$LIB" -lSitCore \
  Sources/SitClock/*.swift \
  -o "$APP/Contents/MacOS/SitClock"

[ -f Resources/AppIcon.icns ] || ./scripts/make_icon.sh
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>io.github.micosz.SitClock</string>
  <key>CFBundleName</key><string>SitClock</string>
  <key>CFBundleDisplayName</key><string>SitClock</string>
  <key>CFBundleExecutable</key><string>SitClock</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.healthcare-fitness</string>
  <key>NSHumanReadableCopyright</key><string>MIT License</string>
</dict>
</plist>
PLIST

# เซ็นแบบ ad-hoc (จำเป็นสำหรับ notification บน Apple Silicon)
codesign --force --sign - "$APP" >/dev/null
echo "✅ build เสร็จ: $APP"
