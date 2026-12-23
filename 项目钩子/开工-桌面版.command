#!/bin/bash
# 双击我开工（桌面版）：先让哨兵查出口，确认没问题才打开 Claude 桌面版。
# 原来的 开工.command 留着走终端版，两个入口互不影响。
cd "$(dirname "$0")" || exit 1
if ! bash .claude/hooks/sentry.sh launch; then
  echo "哨兵没放行，Claude 桌面版没有打开。"
  read -r -p "按回车关闭窗口..."
  exit 1
fi
if [ ! -d "/Applications/Claude.app" ]; then
  echo "没在 /Applications 里找到 Claude.app，请确认已经安装 Claude 桌面版。"
  read -r -p "按回车关闭窗口..."
  exit 1
fi
open -a "/Applications/Claude.app"
