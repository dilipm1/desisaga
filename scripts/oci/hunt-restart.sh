#!/usr/bin/env bash
# hunt-restart.sh — safe restart of the ARM hunt (PID-verified, no pkill-grep footguns).
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
LOG="${SCRIPT_DIR}/hunt.log"

if [ -s "${SCRIPT_DIR}/arm-instance-ip.txt" ]; then
  echo "Instance already won: $(cat "${SCRIPT_DIR}/arm-instance-ip.txt") — no restart needed."
  exit 0
fi

if systemctl --user list-unit-files desisaga-hunt.service 2>/dev/null | grep -q desisaga-hunt; then
  systemctl --user restart desisaga-hunt.service
  echo "Restarted via systemd."
else
  if [ -r "${SCRIPT_DIR}/hunt.pid" ]; then
    OLD=$(tr -dc '0-9' < "${SCRIPT_DIR}/hunt.pid" 2>/dev/null || true)
    if [ -n "$OLD" ] && kill -0 "$OLD" 2>/dev/null && grep -qa "grab-arm.sh" "/proc/${OLD}/cmdline" 2>/dev/null; then
      kill "$OLD" 2>/dev/null || true
      for _ in 1 2 3 4 5; do
        kill -0 "$OLD" 2>/dev/null || break
        sleep 1
      done
    fi
  fi
  export PATH="$HOME/.local/bin:$PATH"
  (setsid nohup "${SCRIPT_DIR}/grab-arm.sh" >> "$LOG" 2>&1 &)
  echo "Restarted via nohup (systemd unit not found)."
fi

sleep 3
exec "${SCRIPT_DIR}/hunt-status.sh"
