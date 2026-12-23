#!/usr/bin/env bash
# 哨兵后台监控：仅在 Claude（及可选的指定浏览器）运行时，轮流查询多个公开出口检测网站。
# 单个网站报错时自动用其余网站交叉核对；全部失败、出口不在允许名单或中途 IP 变化时，自动关闭目标应用并发送系统通知。

set -u

ALLOWED_COUNTRIES="${CLAUDE_ALLOWED_COUNTRIES:-US}"
WATCH_BROWSERS="${CLAUDE_WATCH_BROWSERS:-}"
POLL_INTERVAL="${CLAUDE_POLL_INTERVAL:-5}"
IDLE_INTERVAL="${CLAUDE_IDLE_INTERVAL:-3}"
LOG_DIR="${HOME}/.local/log"
LOG_FILE="${LOG_DIR}/exit-watch.log"
MAX_LOG_LINES=500

mkdir -p "$LOG_DIR"

log() {
  local ts
  ts="$(date '+%Y-%m-%d %H:%M:%S')"
  printf '[%s] %s\n' "$ts" "$1" >> "$LOG_FILE"
  local lines
  lines="$(wc -l < "$LOG_FILE" 2>/dev/null || echo 0)"
  if [ "$lines" -gt "$MAX_LOG_LINES" ]; then
    tail -n 300 "$LOG_FILE" > "${LOG_FILE}.tmp" && mv "${LOG_FILE}.tmp" "$LOG_FILE"
  fi
}

query_endpoint() {
  local idx="$1"
  local body="" ip="" cc=""
  case "$idx" in
    0)
      body="$(curl -fsS --connect-timeout 4 --max-time 6 https://www.cloudflare.com/cdn-cgi/trace 2>/dev/null)" || return 1
      ip="$(printf '%s\n' "$body" | awk -F= '$1=="ip"{print $2; exit}')"
      cc="$(printf '%s\n' "$body" | awk -F= '$1=="loc"{print $2; exit}')"
      ;;
    1)
      body="$(curl -fsS --connect-timeout 4 --max-time 6 https://api.country.is/ 2>/dev/null | tr -d '\n')" || return 1
      ip="$(printf '%s' "$body" | sed -n 's/.*"ip"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
      cc="$(printf '%s' "$body" | sed -n 's/.*"country"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
      ;;
    2)
      body="$(curl -fsS --connect-timeout 4 --max-time 6 https://ifconfig.co/json 2>/dev/null | tr -d '\n')" || return 1
      ip="$(printf '%s' "$body" | sed -n 's/.*"ip"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
      cc="$(printf '%s' "$body" | sed -n 's/.*"country_iso"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
      ;;
    3)
      body="$(curl -fsS --connect-timeout 4 --max-time 6 https://ipinfo.io/json 2>/dev/null | tr -d '\n')" || return 1
      ip="$(printf '%s' "$body" | sed -n 's/.*"ip"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
      cc="$(printf '%s' "$body" | sed -n 's/.*"country"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
      ;;
    *)
      return 1
      ;;
  esac

  cc="$(printf '%s' "$cc" | tr '[:lower:]' '[:upper:]' | tr -d '[:space:]')"
  ip="$(printf '%s' "$ip" | tr -d '[:space:]')"
  [ -n "$ip" ] && [ -n "$cc" ] || return 1
  printf '%s %s\n' "$ip" "$cc"
}

endpoint_name() {
  case "$1" in
    0) echo "cloudflare" ;;
    1) echo "country.is" ;;
    2) echo "ifconfig.co" ;;
    3) echo "ipinfo.io" ;;
    *) echo "unknown" ;;
  esac
}

is_country_allowed() {
  local cc="$1"
  local allowed
  for allowed in $ALLOWED_COUNTRIES; do
    if [ "$cc" = "$(printf '%s' "$allowed" | tr '[:lower:]' '[:upper:]')" ]; then
      return 0
    fi
  done
  return 1
}

is_target_running() {
  if pgrep -x "Claude" >/dev/null 2>&1 || pgrep -x "claude" >/dev/null 2>&1; then
    return 0
  fi
  local b
  for b in $WATCH_BROWSERS; do
    case "$b" in
      Firefox|firefox)
        pgrep -x "firefox" >/dev/null 2>&1 && return 0
        ;;
      Chrome|chrome)
        pgrep -x "Google Chrome" >/dev/null 2>&1 && return 0
        ;;
    esac
  done
  return 1
}

emergency_kill() {
  local reason="$1"
  log "触发保护：${reason}"

  osascript -e 'tell application "Claude" to quit' >/dev/null 2>&1 || true
  pkill -TERM -x "claude" >/dev/null 2>&1 || true

  local b
  for b in $WATCH_BROWSERS; do
    case "$b" in
      Firefox|firefox)
        osascript -e 'tell application "Firefox" to quit' >/dev/null 2>&1 || true
        ;;
      Chrome|chrome)
        osascript -e 'tell application "Google Chrome" to quit' >/dev/null 2>&1 || true
        ;;
    esac
  done

  sleep 1

  pkill -9 -x "Claude" >/dev/null 2>&1 || true
  pkill -9 -x "claude" >/dev/null 2>&1 || true
  for b in $WATCH_BROWSERS; do
    case "$b" in
      Firefox|firefox)
        pkill -9 -x "firefox" >/dev/null 2>&1 || true
        ;;
      Chrome|chrome)
        pkill -9 -x "Google Chrome" >/dev/null 2>&1 || true
        ;;
    esac
  done

  osascript -e 'display notification "检测到出口变动或中断，已自动关闭 Claude，请先确认出口是允许的国家后再重新打开。" with title "哨兵监控" sound name "Sosumi"' >/dev/null 2>&1 || true
}

if [ "${1:-}" = "--check-once" ]; then
  ok=0
  for i in 0 1 2 3; do
    name="$(endpoint_name "$i")"
    if res="$(query_endpoint "$i")"; then
      cc="$(printf '%s' "$res" | awk '{print $2}')"
      printf '[OK] %s -> country=%s\n' "$name" "$cc"
      ok=$((ok + 1))
    else
      printf '[FAIL] %s\n' "$name"
    fi
  done
  [ "$ok" -gt 0 ]
  exit $?
fi

log "哨兵后台监控已启动（允许国家：${ALLOWED_COUNTRIES}，附加浏览器：${WATCH_BROWSERS:-无}）"

BASELINE_IP=""
SITE_IDX=0

while true; do
  if ! is_target_running; then
    if [ -n "$BASELINE_IP" ]; then
      log "目标应用已全部退出，暂停监测并清空基准 IP"
      BASELINE_IP=""
    fi
    sleep "$IDLE_INTERVAL"
    continue
  fi

  RES=""
  USED=""
  for offset in 0 1 2 3; do
    try_idx=$(( (SITE_IDX + offset) % 4 ))
    if RES="$(query_endpoint "$try_idx")"; then
      USED="$(endpoint_name "$try_idx")"
      break
    fi
  done
  SITE_IDX=$(( (SITE_IDX + 1) % 4 ))

  if [ -z "$RES" ]; then
    emergency_kill "四个出口查询网站全部失败（可能已断网）"
    BASELINE_IP=""
    sleep "$POLL_INTERVAL"
    continue
  fi

  CUR_IP="$(printf '%s' "$RES" | awk '{print $1}')"
  CUR_CC="$(printf '%s' "$RES" | awk '{print $2}')"

  if ! is_country_allowed "$CUR_CC"; then
    emergency_kill "出口国家变为 ${CUR_CC}（来源：${USED}），不在允许名单内"
    BASELINE_IP=""
    sleep "$POLL_INTERVAL"
    continue
  fi

  if [ -z "$BASELINE_IP" ]; then
    BASELINE_IP="$CUR_IP"
    log "开始监测：出口国家=${CUR_CC}（来源：${USED}），已记录本次会话基准 IP"
  elif [ "$CUR_IP" != "$BASELINE_IP" ]; then
    emergency_kill "会话中途出口 IP 发生变化（来源：${USED}，国家：${CUR_CC}）"
    BASELINE_IP=""
    sleep "$POLL_INTERVAL"
    continue
  fi

  sleep "$POLL_INTERVAL"
done
