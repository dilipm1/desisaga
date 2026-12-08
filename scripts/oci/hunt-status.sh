#!/usr/bin/env bash
# hunt-status.sh — single-line JSON status of the ARM hunt.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
LOG="${SCRIPT_DIR}/hunt.log"
PID_FILE="${SCRIPT_DIR}/hunt.pid"
IP_FILE="${SCRIPT_DIR}/arm-instance-ip.txt"

STATE="stopped"
PID=""
ROUNDS=0
DENIALS=0
THROTTLES=0
IP=""
SSH_OK=false
LAST_AGE=-1
ETA=-1

if [ -f "$LOG" ]; then
  R=$(grep -oE "Round [0-9]+" "$LOG" | tail -1 | awk '{print $2}')
  [ -n "${R:-}" ] && ROUNDS=$((10#$R))
  DENIALS=$(grep -c "no ARM capacity yet" "$LOG" || true)
  THROTTLES=$(grep -c "throttled by Oracle" "$LOG" || true)
  LAST_AGE=$(( $(date +%s) - $(stat -c %Y "$LOG") ))
  LAST_LINE=$(tail -n 1 "$LOG" 2>/dev/null || true)
  if [[ "$LAST_LINE" =~ Sleeping\ ([0-9]+)s ]]; then
    ETA=$(( 10#${BASH_REMATCH[1]} - LAST_AGE ))
    [ "$ETA" -lt 0 ] && ETA=0
  fi
fi

# Verify PID atomically and confirm it belongs to grab-arm.sh
if [ -r "$PID_FILE" ]; then
  RAW_PID=$(tr -dc '0-9' < "$PID_FILE" 2>/dev/null || true)
  if [ -n "$RAW_PID" ] && kill -0 "$RAW_PID" 2>/dev/null && grep -qa "grab-arm.sh" "/proc/${RAW_PID}/cmdline" 2>/dev/null; then
    STATE="hunting"
    PID="$RAW_PID"
  fi
fi

if [ -r "$IP_FILE" ]; then
  CANDIDATE=$(tr -dc '0-9a-fA-F.:' < "$IP_FILE" 2>/dev/null || true)
  if [ -n "$CANDIDATE" ]; then
    IP="$CANDIDATE"
    STATE="won"
    if [ -r "$LOG" ] && grep -q "SSH reachable" "$LOG" 2>/dev/null; then
      SSH_OK=true
    fi
  fi
fi

printf '{"state":"%s","pid":%s,"rounds":%d,"denials":%d,"throttles":%d,"last_age_sec":%d,"eta_sec":%d,"ip":"%s","ssh_ok":%s}\n' \
  "$STATE" "${PID:-null}" "$ROUNDS" "$DENIALS" "$THROTTLES" "$LAST_AGE" "$ETA" "$IP" "$SSH_OK"
