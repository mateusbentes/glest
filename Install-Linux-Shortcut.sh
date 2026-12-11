#!/usr/bin/env bash
# Installs the Glest desktop launchers (game + map editor) for the Linux build.
set -euo pipefail
APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_BIN="$APP_DIR/glest"
EDITOR_BIN="$APP_DIR/glest_editor"
APP_ICON_SRC="$APP_DIR/glest.png"

[[ -x "$APP_BIN" ]] || { echo "Missing executable: $APP_BIN (build: cd mk && cmake --preset linux && cmake --build --preset linux)" >&2; exit 1; }
[[ -x "$EDITOR_BIN" ]] || { echo "Missing editor executable: $EDITOR_BIN" >&2; exit 1; }
[[ -f "$APP_ICON_SRC" ]] || { echo "Missing icon: $APP_ICON_SRC" >&2; exit 1; }

DATA_BASE="${XDG_DATA_HOME:-$HOME/.local/share}"
ICON_THEME_DIR="$DATA_BASE/icons/hicolor"
ICON_DIR="$ICON_THEME_DIR/48x48/apps"
DESKTOP_DIR="$DATA_BASE/applications"
DESKTOP_FILE="$DESKTOP_DIR/glest-suite.desktop"

mkdir -p "$ICON_DIR" "$DESKTOP_DIR"

# Garante index.theme se a pasta hicolor do usuário ainda não tiver um
if [[ ! -f "$ICON_THEME_DIR/index.theme" && -f /usr/share/icons/hicolor/index.theme ]]; then
  cp /usr/share/icons/hicolor/index.theme "$ICON_THEME_DIR/index.theme"
fi

cp "$APP_ICON_SRC" "$ICON_DIR/glest.png"
chmod 644 "$ICON_DIR/glest.png"

gtk-update-icon-cache -f -t "$ICON_THEME_DIR" 2>/dev/null || true
update-desktop-database "$DESKTOP_DIR" 2>/dev/null || true
kbuildsycoca6 --noincremental 2>/dev/null || kbuildsycoca5 --noincremental 2>/dev/null || true

escape_desktop_exec() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/\$/\\$/g' -e 's/`/\\`/g'
}

quoted_exec="$(escape_desktop_exec "$APP_BIN")"
quoted_editor_exec="$(escape_desktop_exec "$EDITOR_BIN")"

{
  printf '[Desktop Entry]\nType=Application\nName=Glest\nComment=3D Real-Time Strategy Game and Map Editor\n'
  printf 'Exec="%s"\n' "$quoted_exec"
  printf 'Path=%s\n' "$APP_DIR"
  printf 'Icon=glest\n'
  printf 'Terminal=false\nCategories=Game;StrategyGame;\nStartupNotify=true\nStartupWMClass=Glest\n'
  printf 'Actions=Editor;\n\n'
  printf '[Desktop Action Editor]\nName=Glest Editor\n'
  printf 'Exec="%s"\n' "$quoted_editor_exec"
} > "$DESKTOP_FILE"

chmod 644 "$DESKTOP_FILE"
printf 'Installed desktop launcher: %s\n' "$DESKTOP_FILE"
