#!/bin/bash
# 放在用户主目录、拖到程序坞用的桌面版入口。
# 先查全局门卫，再查项目里的哨兵，两道都放行才打开 Claude 桌面版。
# 把下面的 PROJECT 改成朋友自己的项目文件夹。
set -u

PROJECT="$HOME/PROJECT"
GUARD="$HOME/.claude/hooks/country_guard.sh"
SENTRY="$PROJECT/.claude/hooks/sentry.sh"

echo "正在检查网络出口..."

if [ -f "$GUARD" ]; then
  if ! bash "$GUARD"; then
    echo ""
    echo "出口检查没放行，Claude 桌面版没有启动。"
    read -r -p "按回车关闭窗口..."
    exit 1
  fi
fi

if [ -f "$SENTRY" ]; then
  if ! bash "$SENTRY" launch; then
    echo ""
    echo "哨兵没放行，Claude 桌面版没有启动。"
    read -r -p "按回车关闭窗口..."
    exit 1
  fi
else
  echo ""
  echo "没找到项目里的哨兵，Claude 桌面版没有启动。"
  read -r -p "按回车关闭窗口..."
  exit 1
fi

echo "出口检查通过，正在打开 Claude 桌面版..."
if [ "${1:-}" = "--dry-run" ]; then
  echo "(dry-run 模式，未实际启动)"
  exit 0
fi
open -a "/Applications/Claude.app"
