#!/bin/bash
# 安装到 /Applications 并启动
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="微博热搜"
SRC="$DIR/dist/$APP_NAME.app"
DST="/Applications/$APP_NAME.app"

if [ ! -d "$SRC" ]; then
  echo "未找到 $SRC，请先运行 ./build.sh"
  exit 1
fi

# 先退出正在运行的实例，否则替换后旧进程仍占着图标
pkill -f "$APP_NAME.app/Contents/MacOS/WeiboHot" 2>/dev/null || true
sleep 1

rm -rf "$DST"
cp -R "$SRC" "$DST"
xattr -dr com.apple.quarantine "$DST" 2>/dev/null || true

echo "已安装到 $DST"
open "$DST"
echo "已启动，请看屏幕右上角菜单栏"
