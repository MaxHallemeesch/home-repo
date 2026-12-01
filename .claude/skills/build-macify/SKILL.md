---
name: build-macify
description: Turn a local fullstack project into a native macOS app that launches end-to-end from Raycast/Spotlight with one click, plus an optional menu-bar status icon. Generates launch/stop/build scripts and a Swift menu-bar app, then builds and registers the .app. Use when the user says "macify", "build-macify", "make this a mac app", "launch from Raycast", or wants a menu-bar launcher for a local app.
---

# build-macify

Turn a fullstack project (the **target repo**) into a native
macOS `.app` that boots the whole stack (backend + frontend) and opens it in the
browser with a single click from **Raycast** or **Spotlight**. Optionally adds a
native **menu-bar status icon** with Open / Restart / Quit.

**Target repo:** when this runs from home-repo, the target is the project the user names
(see "Other Repos" in home-repo's CLAUDE.md, e.g. `../learn-geo`), never home-repo itself.
If the user doesn't name one, ask. When run from inside a project, the target is the
current working directory.

This works by generating a small `scripts/` toolkit in the target repo from the
bundled templates, then building and registering the `.app`. It is **100%
local** — nothing is uploaded anywhere.

## What gets created (in the target repo)

```
scripts/
  launch.sh        # idempotent boot: start servers (if down), wait, open browser
  stop.sh          # kill servers by port + recorded PID groups
  build-app.sh     # build "<App>.app" into /Applications + register w/ Spotlight
  README.md        # how to use it
  app/
    menubar.swift  # native menu-bar app (ONLY if the user opts into the menu bar)
    Info.plist     # bundle metadata
```

The `.app` itself is built into `/Applications/<App Name>.app`.

## How it works (the design — keep these invariants)

- **launch.sh is idempotent**: it checks each port with `curl` before starting,
  so re-launching just re-opens the browser. It rebuilds `PATH` because GUI
  launches (launchd) get a minimal environment where `uv`/`npm`/`node` aren't on
  PATH. All feedback goes to a log + macOS notifications (Raycast discards
  stdout).
- **The .app is installed to `/Applications` when writable, else `~/Applications`**
  — `/Applications` is preferred because `~/Applications` can silently fall out of
  the Spotlight index, which makes Raycast lose the app; but writing `/Applications`
  needs an admin account, so non-admins fall back to `~/Applications`. The build
  script ad-hoc code-signs (and clears xattrs) and runs `lsregister` + `mdimport`
  so Raycast finds it immediately — the signing is what makes the `~/Applications`
  fallback launch reliably.
- **Menu bar opt-in maps to the build fork**: if the user wants the menu-bar
  icon, generate `app/menubar.swift`; `build-app.sh` compiles it with `swiftc`.
  If they don't (or `swiftc` is absent), the build falls back to a plain shell
  stub that just boots + opens and exits (no persistent process, no Quit menu).
- **REPO_ROOT is baked in at build time** via the `REPO_ROOT_PLACEHOLDER` token
  in `menubar.swift` — so the user must re-run `build-app.sh` if they move the
  repo. (launch.sh/stop.sh resolve the repo from their own path, so only the
  Swift binary needs rebuilding.)

## Steps

### 1. Detect the stack

Inspect the target repo to propose sensible defaults before asking. Look for:

- **Backend**: `backend/`, `api/`, `server/`, a `pyproject.toml`/`uv.lock`
  (Python+uv → `uv run python -m uvicorn app.main:app --port <PORT>`),
  `requirements.txt`, `manage.py` (Django), `main.go`, etc. Find the port (grep
  for `--port`, `PORT`, `uvicorn`, `8000`) and a health endpoint (`/health`,
  `/healthz`, or `/`).
- **Frontend**: `frontend/`, `web/`, `client/`, a `package.json`. Detect the
  framework from `package.json` scripts/deps (Next.js, Vite, CRA…) and the dev
  port (`3000`, `5173`…).
- **The route to open**: a meaningful landing path (e.g. `/`, `/dashboard`).

If the project is **frontend-only** (no backend), plan to delete the backend
block from `launch.sh` and drop the backend port from `stop.sh`.

### 2. Confirm config with the user (use AskUserQuestion)

Ask in **one batched AskUserQuestion call** (present your detected values as the
recommended option). Collect:

1. **App name** — display name for the `.app` and menu bar (e.g. "Personal
   Finance"). Derive `EXEC_NAME` = name with spaces/punctuation stripped (e.g.
   `PersonalFinance`), and `BUNDLE_ID` = `com.<user>.<execname-lowercased>`.
2. **Menu-bar status icon? (the key optional feature)** — Yes (native Swift menu
   bar with Open/Restart/Quit) or No (plain one-shot launcher).
3. **Browser** — "Google Chrome" or the system default (`open` with no `-a`).
   If default, set BROWSER handling accordingly (see notes).
4. Confirm the **start commands, ports, health path, and open path** you
   detected (let them correct).

If the menu bar is Yes, also pick an **SF Symbol** name for the icon (e.g.
`eurosign.circle`, `chart.bar`, `bolt.circle`, `terminal`) and a 1-char
**fallback glyph**. Suggest one fitting the app; let the user override.

### 3. Generate the scripts from templates

The templates live in this skill's `templates/` directory
(`templates/` next to this SKILL.md, i.e. `.claude/skills/build-macify/templates/`
in home-repo). Copy them into the target repo's `scripts/` and substitute every
`{{PLACEHOLDER}}`:

| Placeholder | Meaning | Example |
|---|---|---|
| `{{APP_NAME}}` | Display name | `Personal Finance` |
| `{{EXEC_NAME}}` | Bundle executable name (no spaces) | `PersonalFinance` |
| `{{BUNDLE_ID}}` | Reverse-DNS id | `com.maxhallemeesch.personalfinance` |
| `{{LOG_DIR}}` | Log dir relative to repo root | `data/logs` (or `.macify/logs` if no `data/`) |
| `{{BACKEND_SUBDIR}}` | Backend dir relative to root | `backend` |
| `{{BACKEND_PORT}}` | Backend port | `8000` |
| `{{BACKEND_HEALTH_PATH}}` | Health path appended to host:port | `/health` |
| `{{BACKEND_START_CMD}}` | Command run inside backend dir | `uv run python -m uvicorn app.main:app --port 8000` |
| `{{FRONTEND_SUBDIR}}` | Frontend dir relative to root | `frontend` |
| `{{FRONTEND_PORT}}` | Frontend port | `3000` |
| `{{FRONTEND_START_CMD}}` | Command run inside frontend dir | see frontend note below |
| `{{OPEN_PATH}}` | Path appended to the frontend URL | `/dashboard` |
| `{{OPEN_URL}}` | Full URL (menubar.swift/README) | `http://localhost:3000/dashboard` |
| `{{BROWSER}}` | App name for `open -a` | `Google Chrome` |
| `{{SF_SYMBOL}}` | SF Symbol for the menu bar | `eurosign.circle` |
| `{{FALLBACK_GLYPH}}` | 1-char fallback if symbol missing | `€` |

**Frontend start command note**: for production-snappy startup with a Node
framework, prefer a build-once-then-start pattern instead of a bare dev server.
For Next.js, expand the frontend block of `launch.sh` to:

```bash
cd "$FRONTEND_DIR" || exit
if [ ! -d ".next" ]; then
  npm run build > "$LOG_DIR/frontend-build.log" 2>&1
fi
if [ -d ".next" ]; then
  nohup npm run start -- --port "$FRONTEND_PORT" > "$LOG_DIR/frontend.log" 2>&1 &
else
  nohup npm run dev -- --port "$FRONTEND_PORT" > "$LOG_DIR/frontend.log" 2>&1 &
fi
echo $! > "$LOG_DIR/frontend.pid"
```

For a simple dev-server stack (Vite/CRA), `npm run dev -- --port <PORT>` (or
`--host`) as a single `{{FRONTEND_START_CMD}}` is fine.

**Browser = default note**: if the user chose the system default browser,
replace the Chrome-specific `open -a "..."` / `activate` lines in `launch.sh`
with a plain `/usr/bin/open "$OPEN_URL"`, and in `menubar.swift` set `openApp`
to `runCommand("/usr/bin/open '{{OPEN_URL}}'")`.

**Frontend-only note**: delete the entire `--- backend ---` block from
`launch.sh`, remove `{{BACKEND_PORT}}` from the port loop in `stop.sh`, and the
`backend` entry from its pidfile loop.

**If menu bar = No**: do NOT create `app/menubar.swift` at all. Keep
`app/Info.plist` (the bundle still needs it). The build script auto-falls back
to the shell stub.

After writing, ensure no `{{...}}` tokens remain (grep the generated files) and
`chmod +x scripts/*.sh`.

### 4. Build and register the app

Run:

```bash
bash scripts/build-app.sh
```

Report the output. It installs `/Applications/<App Name>.app` and registers it
with Spotlight/LaunchServices. If `swiftc` is missing and the user wanted the
menu bar, tell them to install Xcode Command Line Tools (`xcode-select
--install`) and re-run — until then it falls back to the shell-stub launcher.

### 5. Verify and hand off

- Confirm `/Applications/<App Name>.app` exists.
- Optionally smoke-test by running `bash scripts/launch.sh` and checking the
  ports come up (then it opens the browser).
- Tell the user: open **Raycast**, type the app name, press Enter. If it doesn't
  appear yet, quit & reopen Raycast (or re-run `build-app.sh`).
- Point them at `scripts/README.md` for daily use, and note logs live in the log
  dir.

## Notes & gotchas

- **Re-run `build-app.sh` after moving the repo** (REPO_ROOT is compiled into the
  Swift binary).
- The menu-bar app uses `LSUIElement` (no Dock icon) and
  `setActivationPolicy(.accessory)`.
- `stop.sh` kills by port first, then by recorded process-group, so `npm`→`node`
  child trees are cleaned up.
- This skill targets **macOS only**. It uses `osascript`, `lsregister`,
  `mdimport`, `codesign`, and (for the menu bar) `swiftc`.
- Don't commit `data/logs/` — suggest adding the log dir to `.gitignore`.
