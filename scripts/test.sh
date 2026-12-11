#!/bin/bash
# รันเทสต์ของ SitCore (ใช้แค่ Command Line Tools)
set -euo pipefail
cd "$(dirname "$0")/.."
OUT="build/test"
mkdir -p "$OUT"
TARGET="$(uname -m)-apple-macos14.0"

swiftc -parse-as-library -swift-version 5 -target "$TARGET" -module-name SitCore \
  -emit-library -static -emit-module -emit-module-path "$OUT/SitCore.swiftmodule" \
  Sources/SitCore/*.swift -o "$OUT/libSitCore.a"
swiftc -swift-version 5 -target "$TARGET" -I "$OUT" -L "$OUT" -lSitCore \
  Tests/SitCoreChecks/*.swift -o "$OUT/SitCoreChecks"
"$OUT/SitCoreChecks"
