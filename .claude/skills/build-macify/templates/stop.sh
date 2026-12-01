#!/usr/bin/env bash
# Stop everything related to {{APP_NAME}}: the backend ({{BACKEND_PORT}}) and
# the frontend ({{FRONTEND_PORT}}). Used by the menu-bar "Quit".
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
LOG_DIR="$REPO_ROOT/{{LOG_DIR}}"

# 1) Kill whatever is listening on the app's ports (the actual servers).
for port in {{BACKEND_PORT}} {{FRONTEND_PORT}}; do
  pids="$(lsof -ti tcp:"$port" 2>/dev/null || true)"
  [ -n "$pids" ] && kill $pids 2>/dev/null || true
done

# 2) Kill the recorded launcher process groups (covers npm -> node children).
for name in backend frontend; do
  pidfile="$LOG_DIR/$name.pid"
  if [ -f "$pidfile" ]; then
    pid="$(cat "$pidfile" 2>/dev/null)"
    if [ -n "$pid" ]; then
      pgid="$(ps -o pgid= "$pid" 2>/dev/null | tr -d ' ')"
      [ -n "$pgid" ] && kill -TERM "-$pgid" 2>/dev/null || kill "$pid" 2>/dev/null || true
    fi
    rm -f "$pidfile"
  fi
done

echo "{{APP_NAME}} stopped."
