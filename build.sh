#!/bin/bash
# 编译并打包成 .app
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR"

APP_NAME="微博热搜"
EXEC_NAME="WeiboHot"
BUILD_DIR="$DIR/build"
DIST_DIR="$DIR/dist"
APP="$DIST_DIR/$APP_NAME.app"

echo "==> 编译 Swift 源码"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

swiftc -O \
  -swift-version 5 \
  -target "$(uname -m)-apple-macos13.0" \
  -o "$BUILD_DIR/$EXEC_NAME" \
  Sources/*.swift

echo "==> 打包 .app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BUILD_DIR/$EXEC_NAME" "$APP/Contents/MacOS/$EXEC_NAME"
cp "$DIR/Info.plist" "$APP/Contents/Info.plist"
if [ -f "$DIR/AppIcon.icns" ]; then
  cp "$DIR/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
fi
chmod +x "$APP/Contents/MacOS/$EXEC_NAME"

echo "==> ad-hoc 签名"
codesign --force --sign - "$APP" >/dev/null 2>&1 || echo "    (签名跳过，不影响本机运行)"

echo "==> 完成：$APP"
