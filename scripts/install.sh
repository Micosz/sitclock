#!/bin/bash
# ติดตั้ง SitClock ไปที่ /Applications และตั้งให้เปิดเองตอน login (LaunchAgent)
set -euo pipefail
cd "$(dirname "$0")/.."

LABEL="io.github.micosz.sitclock"
DEST="/Applications/SitClock.app"
AGENT="$HOME/Library/LaunchAgents/$LABEL.plist"

./scripts/build.sh

# ปิดตัวเก่า (ถ้ามี) แล้วคัดลอกตัวใหม่
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
pkill -x SitClock 2>/dev/null || true
rm -rf "$DEST"
cp -R build/SitClock.app "$DEST"
mkdir -p "$HOME/Library/LaunchAgents"

# LaunchAgent: เปิดตอน login, เปิดใหม่ถ้าแครช แต่ไม่เปิดใหม่ถ้ากดออกเอง
cat > "$AGENT" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key>
  <array><string>$DEST/Contents/MacOS/SitClock</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key>
  <dict><key>SuccessfulExit</key><false/></dict>
  <key>ProcessType</key><string>Interactive</string>
</dict>
</plist>
PLIST

launchctl bootstrap "gui/$(id -u)" "$AGENT"
echo "✅ ติดตั้งแล้วที่ $DEST (เปิดเองทุกครั้งที่ login)"
