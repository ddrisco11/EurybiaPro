#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
if [ -z "${DEVELOPER_DIR:-}" ] && ! xcrun swift --version >/dev/null 2>&1 && [ -d /Library/Developer/CommandLineTools ]; then
  export DEVELOPER_DIR=/Library/Developer/CommandLineTools
fi
swift build -c release --disable-sandbox
BIN="$(swift build -c release --show-bin-path --disable-sandbox)"
APP="$ROOT/dist/EurybiaPro.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN/EurybiaPro" "$APP/Contents/MacOS/EurybiaPro"
cp -R "$ROOT/backend" "$ROOT/assets" "$APP/Contents/Resources/"
find "$APP" -name '__pycache__' -type d -exec rm -rf {} +
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>EurybiaPro</string>
<key>CFBundleIdentifier</key><string>org.eurybiapro.workbench</string>
<key>CFBundleName</key><string>EurybiaPro</string>
<key>CFBundleShortVersionString</key><string>1.0.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/>
<key>NSPrincipalClass</key><string>NSApplication</string>
<key>NSHumanReadableCopyright</key><string>Copyright 2026 David Driscoll. AGPL-3.0-or-later.</string>
</dict></plist>
PLIST
codesign --force --deep --sign - "$APP"
printf '\nBuilt %s\n' "$APP"
