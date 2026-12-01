#!/usr/bin/env bash
# Idempotent launcher for {{APP_NAME}}.
# Boots the backend ({{BACKEND_PORT}}) and the frontend ({{FRONTEND_PORT}}) if
# they are not already running, then opens the app in the browser.
# Safe to run repeatedly — it never double-starts a server that is already up.
#
# Designed to run under launchd (Raycast / Spotlight / Finder), which gives a
# minimal environment: PATH is rebuilt and all feedback goes to a log + a
# macOS notification (Raycast discards stdout, so we never rely on it).

# NOTE: deliberately NOT using `set -e` — a non-critical failure must never
# stop us from reaching the browser-open / notification at the end.
set -u

# --- resolve repo root from this script's own location --------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
LOG_DIR="$REPO_ROOT/{{LOG_DIR}}"
mkdir -p "$LOG_DIR"
TRACE="$LOG_DIR/launch-trace.log"

APP_NAME="{{APP_NAME}}"

# Timestamped trace so we can always see if/when the launcher was invoked.
log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$TRACE"; }
log "=== launch invoked (cwd=$PWD, user=$(id -un)) ==="

# macOS notification — guaranteed-visible feedback even if the browser is slow.
notify() {
  /usr/bin/osascript -e "display notification \"$1\" with title \"$APP_NAME\"" \
    >/dev/null 2>&1 || true
}

# --- make CLI toolchains visible under a GUI app's minimal PATH -----------
export PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/.local/bin:$HOME/.cargo/bin:$HOME/miniconda/bin:$PATH"
if [ -d "$HOME/.nvm/versions/node" ]; then
  for d in "$HOME"/.nvm/versions/node/*/bin; do
    [ -d "$d" ] && PATH="$d:$PATH"
  done
  export PATH
fi
log "PATH=$PATH"

# Returns success if an HTTP server answers at the given URL.
port_up() { curl -s -o /dev/null --max-time 1 "$1" 2>/dev/null; }

started_something=0

# --- backend --------------------------------------------------------------
# Remove this whole block for a frontend-only app.
BACKEND_DIR="$REPO_ROOT/{{BACKEND_SUBDIR}}"
BACKEND_PORT={{BACKEND_PORT}}
BACKEND_HEALTH="http://127.0.0.1:$BACKEND_PORT{{BACKEND_HEALTH_PATH}}"
if port_up "$BACKEND_HEALTH"; then
  log "backend already running"
else
  log "starting backend"
  started_something=1
  (
    cd "$BACKEND_DIR" || exit
    nohup {{BACKEND_START_CMD}} > "$LOG_DIR/backend.log" 2>&1 &
    echo $! > "$LOG_DIR/backend.pid"
  )
fi

# --- frontend -------------------------------------------------------------
FRONTEND_DIR="$REPO_ROOT/{{FRONTEND_SUBDIR}}"
FRONTEND_PORT={{FRONTEND_PORT}}
FRONTEND_URL="http://localhost:$FRONTEND_PORT"
if port_up "$FRONTEND_URL"; then
  log "frontend already running"
else
  log "starting frontend"
  started_something=1
  (
    cd "$FRONTEND_DIR" || exit
    nohup {{FRONTEND_START_CMD}} > "$LOG_DIR/frontend.log" 2>&1 &
    echo $! > "$LOG_DIR/frontend.pid"
  )
fi

[ "$started_something" = 1 ] && notify "Starting up…"

# --- wait for the frontend, then open the app -----------------------------
OPEN_URL="$FRONTEND_URL{{OPEN_PATH}}"
log "waiting for frontend"
ready=0
for _ in $(seq 1 90); do
  if port_up "$FRONTEND_URL"; then ready=1; break; fi
  sleep 1
done

if [ "$ready" = 1 ]; then
  log "frontend ready — opening browser"
  # Open in the preferred browser and bring it to the front; fall back to the
  # default browser if that one is not installed.
  if /usr/bin/open -a "{{BROWSER}}" "$OPEN_URL" 2>>"$TRACE"; then
    /usr/bin/osascript -e 'tell application "{{BROWSER}}" to activate' \
      >/dev/null 2>&1 || true
  else
    log "{{BROWSER}} not found — using default browser"
    /usr/bin/open "$OPEN_URL"
  fi
  notify "Ready — opening $APP_NAME."
else
  log "ERROR: frontend did not become ready in time"
  notify "App didn't start in time. See logs in $LOG_DIR"
fi
log "=== launch finished ==="
