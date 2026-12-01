#!/usr/bin/env bash
# Build (or rebuild) the "{{APP_NAME}}" macOS .app launcher and install it
# into /Applications so Raycast and Spotlight index it as a single application.
# The app is a thin wrapper that boots scripts/launch.sh — either via a native
# Swift menu-bar app (if scripts/app/menubar.swift exists and swiftc is
# available) or, failing that, via a plain shell stub that boots + opens.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
LAUNCH="$SCRIPT_DIR/launch.sh"
MENUBAR_SRC="$SCRIPT_DIR/app/menubar.swift"
APP_NAME="{{APP_NAME}}"
EXEC_NAME="{{EXEC_NAME}}"   # must match CFBundleExecutable in Info.plist

# Prefer /Applications: Spotlight (and therefore Raycast) indexes it reliably.
# ~/Applications can silently drop out of the Spotlight index. /Applications is
# group-writable by admins, so no sudo is needed for a normal admin account.
if [ -w /Applications ]; then
  APPS_DIR="/Applications"
else
  APPS_DIR="$HOME/Applications"
  mkdir -p "$APPS_DIR"
fi
APP_DIR="$APPS_DIR/$APP_NAME.app"
# Remove any stale copy in BOTH locations so there's exactly one.
rm -rf "/Applications/$APP_NAME.app" "$HOME/Applications/$APP_NAME.app"

if [ ! -f "$LAUNCH" ]; then
  echo "error: launcher not found at $LAUNCH" >&2
  exit 1
fi
chmod +x "$LAUNCH" "$SCRIPT_DIR/stop.sh" 2>/dev/null || true

echo "Building $APP_DIR …"
rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"

cp "$SCRIPT_DIR/app/Info.plist" "$APP_DIR/Contents/Info.plist"

# The app executable: a native Swift menu-bar launcher (boots the servers,
# stays in the menu bar, Quit stops everything). Falls back to a plain shell
# stub that just boots+opens if swiftc isn't available or there's no menubar.
if command -v swiftc >/dev/null 2>&1 && [ -f "$MENUBAR_SRC" ]; then
  echo "Compiling menu-bar launcher…"
  TMP_SWIFT="$(mktemp "${TMPDIR:-/tmp}/macify-menubar.XXXXXX.swift")"
  sed "s|REPO_ROOT_PLACEHOLDER|$REPO_ROOT|g" "$MENUBAR_SRC" > "$TMP_SWIFT"
  swiftc -O -framework Cocoa -o "$APP_DIR/Contents/MacOS/$EXEC_NAME" "$TMP_SWIFT"
  rm -f "$TMP_SWIFT"
else
  echo "swiftc not found (or no menubar.swift) — using a plain shell launcher."
  cat > "$APP_DIR/Contents/MacOS/$EXEC_NAME" <<STUB
#!/usr/bin/env bash
exec "$LAUNCH"
STUB
fi
chmod +x "$APP_DIR/Contents/MacOS/$EXEC_NAME"

# Optional custom icon: drop an AppIcon.icns into scripts/app/ to use it.
if [ -f "$SCRIPT_DIR/app/AppIcon.icns" ]; then
  cp "$SCRIPT_DIR/app/AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"
  /usr/libexec/PlistBuddy -c "Add :CFBundleIconFile string AppIcon" \
    "$APP_DIR/Contents/Info.plist" 2>/dev/null || true
fi

# Clear inherited extended attributes and ad-hoc code-sign, so macOS doesn't
# treat the freshly-built bundle as an unsigned/quarantined app on GUI launch.
xattr -cr "$APP_DIR" 2>/dev/null || true
codesign --force --deep --sign - "$APP_DIR" 2>/dev/null || true

# Nudge Launch Services AND force a Spotlight import so Raycast finds it
# immediately (and so it doesn't silently fall out of the index later).
touch "$APP_DIR"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister \
  -f "$APP_DIR" 2>/dev/null || true
mdimport "$APP_DIR" 2>/dev/null || true

echo "Installed to: $APP_DIR"
echo "Done. Type \"$APP_NAME\" in Raycast (or Spotlight) to launch it."
echo "If Raycast doesn't show it yet, quit & reopen Raycast to rescan apps."
