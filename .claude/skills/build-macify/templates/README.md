# Launching {{APP_NAME}} from Raycast

This app runs as local servers (backend on `:{{BACKEND_PORT}}`, frontend on
`:{{FRONTEND_PORT}}`). The scripts here let you start the whole thing with a
single click from **Raycast** (or Spotlight).

## One-time setup

```bash
bash scripts/build-app.sh
```

This builds a native macOS application — **`{{APP_NAME}}.app`** — into
`/Applications` (Spotlight indexes it reliably there; `~/Applications` can
silently drop out of the index, which makes Raycast lose it). It's a thin
wrapper that runs `scripts/launch.sh`, and the script force-registers it with
Spotlight/LaunchServices so Raycast finds it immediately.

Re-run `build-app.sh` whenever you move the repo (the launcher path is baked in
at build time). **If Raycast ever stops finding it**, run `build-app.sh` again
(it re-indexes), or quit & reopen Raycast to force an app rescan.

## Daily use

Open Raycast, type **"{{APP_NAME}}"**, press Enter. The launcher will:

1. Start the backend if it isn't already running.
2. Start the frontend.
3. Wait until the app is ready, then open <{{OPEN_URL}}> in your browser.

It's **idempotent** — launching again when the servers are already up just
re-opens the app, it won't start duplicates.

## Menu bar

While the app is running, an icon sits in your macOS menu bar with:

- **Open {{APP_NAME}}** — re-open the app in your browser.
- **Restart servers** — stop and re-boot the backend + frontend.
- **Quit (stop everything)** — stop the backend, the frontend, and the menu-bar
  app itself. This is the clean way to fully shut the app down.

The menu bar is a tiny native Swift app (compiled by `build-app.sh`; it falls
back to a plain boot-and-open launcher if `swiftc` isn't installed).

## Files

| File | Purpose |
|------|---------|
| `launch.sh` | Idempotent boot script (the "behind the scenes" logic). |
| `build-app.sh` | Builds `{{APP_NAME}}.app` into `/Applications`. |
| `stop.sh` | Stops the backend + frontend. |
| `app/menubar.swift` | Native menu-bar launcher source. |
| `app/Info.plist` | App bundle metadata. |

Logs are written to `{{LOG_DIR}}/` (`backend.log`, `frontend.log`,
`launch-trace.log`).

## Custom icon (optional)

Drop an `AppIcon.icns` file into `scripts/app/` and re-run `build-app.sh` to
give the launcher a custom Dock/Finder icon.

## Stopping the servers

Use the menu-bar **Quit (stop everything)**, or from a terminal:

```bash
bash scripts/stop.sh
```
