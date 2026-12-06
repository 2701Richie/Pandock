#!/usr/bin/env bash
set -euo pipefail

REPO="https://github.com/2701Richie/Pandock"
ARCHIVE="${REPO}/archive/refs/heads/main.tar.gz"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
APP_DIR="$DATA_HOME/pond-dock"
DEST="$CONFIG_HOME/quickshell/pond-dock"
APPS="$DATA_HOME/applications"
TMP_DIR=""

cleanup() {
  [[ -z "$TMP_DIR" ]] || rm -rf "$TMP_DIR"
}
trap cleanup EXIT

if ! command -v qs >/dev/null 2>&1; then
  echo "Pond Dock requires Quickshell. Install Quickshell first: https://quickshell.org/" >&2
  exit 1
fi
if ! command -v niri >/dev/null 2>&1; then
  echo "This release currently requires the Niri compositor." >&2
  exit 1
fi
if ! command -v curl >/dev/null 2>&1 || ! command -v tar >/dev/null 2>&1; then
  echo "Please install curl and tar, then run this installer again." >&2
  exit 1
fi

# When piped directly from GitHub, download the project archive. When run
# from a checkout, use that checkout as the source.
SOURCE_ROOT=""
SCRIPT_DIR=""
if [[ "$0" != "bash" && "$0" != "sh" ]]; then
  SCRIPT_DIR="$(cd -- "$(dirname -- "$0")" 2>/dev/null && pwd || true)"
fi
if [[ -n "$SCRIPT_DIR" && -f "$SCRIPT_DIR/shell.qml" ]]; then
  SOURCE_ROOT="$SCRIPT_DIR"
else
  TMP_DIR="$(mktemp -d)"
  echo "Downloading Pond Dock..."
  curl -fL --retry 3 "$ARCHIVE" -o "$TMP_DIR/pond-dock.tar.gz"
  tar -xzf "$TMP_DIR/pond-dock.tar.gz" -C "$TMP_DIR"
  SOURCE_ROOT="$TMP_DIR/Pandock-main"
fi

if [[ ! -f "$SOURCE_ROOT/shell.qml" || ! -d "$SOURCE_ROOT/dock" ]]; then
  echo "The downloaded project is incomplete; installation cancelled." >&2
  exit 1
fi

mkdir -p "$(dirname "$DEST")" "$APPS" "$CONFIG_HOME/pond-dock" "$DATA_HOME"
if [[ -e "$APP_DIR" ]]; then
  BACKUP="$APP_DIR.backup-$(date +%Y%m%d-%H%M%S)"
  mv "$APP_DIR" "$BACKUP"
  echo "Previous Pond Dock files backed up to: $BACKUP"
fi
mkdir -p "$APP_DIR"
cp -a "$SOURCE_ROOT/." "$APP_DIR/"

if [[ -L "$DEST" ]]; then
  EXISTING_TARGET="$(readlink -f "$DEST" || true)"
  if [[ "$EXISTING_TARGET" != "$APP_DIR" ]]; then
    BACKUP="$DEST.backup-$(date +%Y%m%d-%H%M%S)"
    mv "$DEST" "$BACKUP"
    echo "Existing Quickshell config link backed up to: $BACKUP"
  fi
elif [[ -e "$DEST" ]]; then
  BACKUP="$DEST.backup-$(date +%Y%m%d-%H%M%S)"
  mv "$DEST" "$BACKUP"
  echo "Existing Quickshell config backed up to: $BACKUP"
fi
ln -sfn "$APP_DIR" "$DEST"

cat > "$APPS/pond-dock.desktop" <<'DESKTOP'
[Desktop Entry]
Name=Pond Dock
Comment=Launch the Pond desktop dock
Exec=qs -c pond-dock
Icon=preferences-desktop
Terminal=false
Type=Application
Categories=Utility;
DESKTOP
chmod +x "$APP_DIR/shell.qml"

echo
echo "Pond Dock installed successfully."
echo "Launch it from your application menu or run: qs -c pond-dock"
echo "Settings: $CONFIG_HOME/pond-dock/dock.json"
echo "Uninstall: bash $APP_DIR/uninstall.sh"