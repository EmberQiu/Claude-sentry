#!/bin/bash
# 双击我开工：先让哨兵查出口，没问题才在这个文件夹里打开 Claude Code。
cd "$(dirname "$0")" || exit 1
if ! bash .claude/hooks/sentry.sh launch; then
  echo "哨兵没放行，Claude Code 没有打开。"
  exit 1
fi
if ! command -v claude >/dev/null 2>&1; then
  export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"
fi
exec claude --permission-mode default
