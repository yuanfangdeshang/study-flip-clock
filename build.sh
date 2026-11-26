#!/bin/bash
# 一键编译 + 打包成 macOS .app
set -e
cd "$(dirname "$0")"

APP="/Applications/学习倒计时.app"
EXT="StudyTimer"

if ! command -v swiftc >/dev/null 2>&1; then
  echo "✗ 没找到 swiftc。请先安装命令行工具：xcode-select --install"
  exit 1
fi

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

echo "→ 编译中…"
swiftc -O -framework AppKit -framework QuartzCore main.swift -o "$APP/Contents/MacOS/$EXT"

# 图标
if [ -f AppIcon.icns ]; then
  cp AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
fi

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>$EXT</string>
    <key>CFBundleDisplayName</key><string>学习倒计时</string>
    <key>CFBundleIdentifier</key><string>local.yuanfang.studytimer</string>
    <key>CFBundleExecutable</key><string>$EXT</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
    <key>LSMinimumSystemVersion</key><string>11.0</string>
</dict>
</plist>
PLIST

plutil -lint "$APP/Contents/Info.plist" >/dev/null
codesign --force --sign - "$APP" >/dev/null 2>&1 || true

echo "✓ 已生成 $APP"
echo "  运行：open \"$APP\""
  Launchpad 里叫「学习倒计时」"
