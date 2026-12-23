#!/usr/bin/env bash
# Claude Code 出口地区门卫
# 每次开会话、每次发消息前，先查当前网络的出口国家。
# 不在允许名单里，或者查不到，就拦下（退出码 2），消息不会发出去。

# 允许的国家（两位国家代码，空格分开）。在哪个国家读书就填哪个：
# 美国 US、英国 GB、加拿大 CA、澳大利亚 AU、新西兰 NZ、日本 JP、新加坡 SG……
ALLOWED="${CLAUDE_ALLOWED_COUNTRIES:-US}"

lookup() {
  curl -fsS --max-time 4 "$1" 2>/dev/null | tr -d '[:space:]' | tr '[:lower:]' '[:upper:]'
}

COUNTRY="$(lookup https://ipapi.co/country/)"
[[ "$COUNTRY" =~ ^[A-Z]{2}$ ]] || COUNTRY="$(lookup https://ifconfig.co/country-iso)"
[[ "$COUNTRY" =~ ^[A-Z]{2}$ ]] || COUNTRY=""

for c in $ALLOWED; do
  [[ "$COUNTRY" == "$c" ]] && exit 0
done

echo "拦下了：现在出口是「${COUNTRY:-查不到}」，不在允许名单（${ALLOWED}）里。先确认出口是允许的国家，再发。" >&2
exit 2
