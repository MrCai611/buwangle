#!/bin/bash
# 别忘了 - 从源码编译成 macOS 应用
# 用法: ./build.sh [输出目录]

set -e

APP_NAME="别忘了"
BUNDLE_ID="com.song.buwangle"
SRC_DIR="$(cd "$(dirname "$0")" && pwd)"
OUTPUT_DIR="${1:-$SRC_DIR}"

echo "==> 编译 main.swift ..."
swiftc -O "$SRC_DIR/main.swift" -o "$SRC_DIR/Buwangle"

echo "==> 组装应用包 ..."
APP="$OUTPUT_DIR/${APP_NAME}.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$SRC_DIR/Buwangle" "$APP/Contents/MacOS/Buwangle"

cat > "$APP/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleDisplayName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleExecutable</key>
    <string>Buwangle</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSUIElement</key>
    <true/>
    <key>LSMinimumSystemVersion</key>
    <string>12.0</string>
</dict>
</plist>
EOF

chmod +x "$APP/Contents/MacOS/Buwangle"
rm -f "$SRC_DIR/Buwangle"

echo "==> 完成: $APP"
echo "双击即可运行，或拖入「应用程序」文件夹。"
