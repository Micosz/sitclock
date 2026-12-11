#!/bin/bash
# ปิดการเปิดอัตโนมัติ และลบ SitClock ออก
set -uo pipefail
LABEL="io.github.micosz.sitclock"

launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null
rm -f "$HOME/Library/LaunchAgents/$LABEL.plist"
pkill -x SitClock 2>/dev/null
rm -rf "/Applications/SitClock.app"
defaults delete io.github.micosz.SitClock 2>/dev/null   # ลบค่าตั้งค่าและสถิติ
echo "🗑  ถอนการติดตั้ง SitClock แล้ว"
