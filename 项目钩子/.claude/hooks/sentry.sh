#!/bin/bash
# 哨兵：站在门口查出口的。
# 查这台电脑现在的公网出口在哪个国家。
# 出口在中国（含港澳）、或者查不到：拦下来。其他国家：放行，不出声。
# 用法：sentry.sh [SessionStart|UserPromptSubmit|PreToolUse|launch]
# 只问"我从哪里出去"，不带任何账号或项目信息。

event="${1:-launch}"

ask() { /usr/bin/env curl -fsS --connect-timeout 3 --max-time 4 "$1" 2>/dev/null; }

lookup() {
  local c
  c=$(ask https://www.cloudflare.com/cdn-cgi/trace | sed -n 's/^loc=//p' | tr -d '[:space:]')
  [[ "$c" =~ ^[A-Z]{2}$ && "$c" != "XX" ]] && { echo "$c"; return; }
  c=$(ask https://ipinfo.io/country | tr -d '[:space:]')
  [[ "$c" =~ ^[A-Z]{2}$ && "$c" != "XX" ]] && echo "$c"
}

country=$(lookup)

case "$country" in
  CN|HK|MO) msg="哨兵：站住！出口在 $country，不是允许的国家。先确认出口是允许的国家，再进来。" ;;
  "")       msg="哨兵：站住！我查不到你从哪个国家出去，先不放行。先确认出口是允许的国家、确认能上网，再来敲门。" ;;
  *)        exit 0 ;;
esac

if [ "$event" = "PreToolUse" ]; then
  # 拒掉这一步，并让 Claude 整个停下来，不再继续联网。
  printf '{"continue":false,"stopReason":"%s","hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' "$msg" "$msg"
  exit 0
fi

echo "$msg" >&2
exit 2
