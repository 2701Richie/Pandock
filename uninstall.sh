#!/usr/bin/env bash
set -euo pipefail

DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DEST="$CONFIG_HOME/quickshell/pond-dock"
APP_DIR="$DATA_HOME/pond-dock"
LAUNCHER="$DATA_HOME/applications/pond-dock.desktop"

if [[ -L "$DEST" ]]; then
  # Only remove the link if it points to this standalone installation.
  TARGET="$(readlink -f "$DEST" || true)"
  if [[ "$TARGET" == "$APP_DIR" ]]; then rm -f "$DEST"; fi
elif [[ -d "$DEST" ]]; then
  echo "Found a real directory at $DEST; leaving it untouched." >&2
fi

rm -f "$LAUNCHER"
rm -rf "$APP_DIR"

if [[ "${1:-}" == "--purge" ]]; then
  rm -rf "$CONFIG_HOME/pond-dock"
  echo "Pond Dock, its launcher, and its settings were removed."
else
  echo "Pond Dock removed. Personal settings were kept in $CONFIG_HOME/pond-dock."
  echo "To remove those settings too, rerun with --purge."
fi