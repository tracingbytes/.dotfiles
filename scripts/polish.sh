#!/usr/bin/env bash
# Fedora Mac polish: make GTK, libadwaita and Flatpak apps match the KDE theme,
# and make the desktop feel snappier. Safe to re-run; no sudo needed.
#   bash scripts/polish.sh [dark|light]
set -euo pipefail

VARIANT="${1:-dark}"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WHITESUR_GTK_COMMIT=d5782652d412137e26fb8ff55b55a5572e4c6995

if [[ "$VARIANT" == "light" ]]; then
    GTK_THEME_NAME="WhiteSur-Light"; ICONS="WhiteSur-light"; SCHEME="prefer-light"
else
    GTK_THEME_NAME="WhiteSur-Dark"; ICONS="WhiteSur-dark"; SCHEME="prefer-dark"
fi

if [[ -d "$REPO_DIR/../backups" ]]; then
    BACKUP_ROOT="$(cd "$REPO_DIR/../backups" && pwd)/dotfiles"
else
    BACKUP_ROOT="$HOME/.local/state/fedora-mac"
fi
BACKUP="$BACKUP_ROOT/polish-$(date +%Y%m%d-%H%M%S)"

say() { printf '\e[1;34m::\e[0m %s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }
kw() { kwriteconfig6 "$@"; }
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

# ── Backup ──────────────────────────────────────────────────────────────
say "Backing up GTK and KDE settings to $BACKUP"
mkdir -p "$BACKUP"
for p in .config/gtk-3.0 .config/gtk-4.0 .gtkrc-2.0 .config/kdeglobals .config/kwinrc \
         .config/klaunchrc .config/baloofilerc .local/share/flatpak/overrides/global; do
    if [[ -e "$HOME/$p" ]]; then
        mkdir -p "$BACKUP/$(dirname "$p")"
        cp -a "$HOME/$p" "$BACKUP/$p"
    fi
done
have gsettings && gsettings list-recursively org.gnome.desktop.interface > "$BACKUP/gsettings-interface.txt" 2>/dev/null || true

# ── 1. GTK theme (prebuilt release from a pinned commit; no sassc/sudo needed) ─
say "Installing WhiteSur GTK theme ($GTK_THEME_NAME) into ~/.themes"
git init -q "$TMP/gtk"
git -C "$TMP/gtk" fetch -q --depth 1 https://github.com/vinceliuice/WhiteSur-gtk-theme.git "$WHITESUR_GTK_COMMIT"
git -C "$TMP/gtk" -c advice.detachedHead=false checkout -q FETCH_HEAD
mkdir -p "$HOME/.themes"
for v in WhiteSur-Dark WhiteSur-Light; do
    rm -rf "${HOME:?}/.themes/$v"
    tar -xJf "$TMP/gtk/release/$v.tar.xz" -C "$HOME/.themes"
done

# ── 2. libadwaita apps (GNOME apps ignore themes unless ~/.config/gtk-4.0 has CSS) ─
say "Theming libadwaita / GTK4 apps"
G4="$HOME/.config/gtk-4.0"
RES="$HOME/.themes/$GTK_THEME_NAME/gtk-4.0/gtk.gresource"
# Unpack the theme's gresource into a temp dir first, so a failure leaves ~/.config/gtk-4.0 untouched.
# Uses the `gresource` tool if present (glib2-devel), otherwise Python's Gio (python3-gobject).
G4NEW="$TMP/gtk4"; mkdir -p "$G4NEW"
if have gresource; then
    while IFS= read -r r; do
        rel="${r#/org/gnome/theme/}"
        mkdir -p "$G4NEW/$(dirname "$rel")"
        gresource extract "$RES" "$r" > "$G4NEW/$rel"
    done < <(gresource list "$RES")
else
    /usr/bin/python3 -I - "$RES" "$G4NEW" <<'PY'
import os, sys
from gi.repository import Gio
res = Gio.Resource.load(sys.argv[1]); out = sys.argv[2]; base = "/org/gnome/theme/"
def walk(p):
    for c in res.enumerate_children(p, 0):
        yield from walk(p + c) if c.endswith("/") else [p + c]
for path in walk(base):
    dst = os.path.join(out, path[len(base):])
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    with open(dst, "wb") as f:
        f.write(res.lookup_data(path, 0).get_data())
PY
fi
if [[ -s "$G4NEW/gtk.css" ]]; then
    [[ "$VARIANT" == "dark" ]] && cp "$G4NEW/gtk.css" "$G4NEW/gtk-dark.css"
    mkdir -p "$G4"
    rm -rf "$G4/assets" "$G4/gtk.css" "$G4/gtk-dark.css"
    cp -r "$G4NEW"/. "$G4"/
else
    say "  could not unpack $RES; left ~/.config/gtk-4.0 as it was"
fi

# ── 3. GTK settings: theme, icons, cursor, fonts, buttons on the left ─────
say "GTK settings (theme, icons, cursor, Inter font, macOS button order)"
for ini in "$HOME/.config/gtk-3.0/settings.ini" "$HOME/.config/gtk-4.0/settings.ini"; do
    mkdir -p "$(dirname "$ini")"
    kw --file "$ini" --group Settings --key gtk-theme-name "$GTK_THEME_NAME"
    kw --file "$ini" --group Settings --key gtk-icon-theme-name "$ICONS"
    kw --file "$ini" --group Settings --key gtk-cursor-theme-name WhiteSur-cursors
    kw --file "$ini" --group Settings --key gtk-font-name "Inter 10"
    kw --file "$ini" --group Settings --key gtk-decoration-layout "close,minimize,maximize:"
    kw --file "$ini" --group Settings --key gtk-application-prefer-dark-theme "$([[ $VARIANT == dark ]] && echo true || echo false)"
done
if have gsettings; then
    gsettings set org.gnome.desktop.interface gtk-theme "$GTK_THEME_NAME" 2>/dev/null || true
    gsettings set org.gnome.desktop.interface color-scheme "$SCHEME" 2>/dev/null || true
    gsettings set org.gnome.desktop.interface icon-theme "$ICONS" 2>/dev/null || true
    gsettings set org.gnome.desktop.interface cursor-theme WhiteSur-cursors 2>/dev/null || true
    gsettings set org.gnome.desktop.interface font-name "Inter 10" 2>/dev/null || true
    gsettings set org.gnome.desktop.interface monospace-font-name "JetBrainsMono Nerd Font 10" 2>/dev/null || true
    gsettings set org.gnome.desktop.wm.preferences button-layout "close,minimize,maximize:" 2>/dev/null || true
fi
QDBUS="$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus || true)"
[[ -n "$QDBUS" ]] && "$QDBUS" org.kde.GtkConfig /GtkConfig org.kde.GtkConfig.setGtkTheme "$GTK_THEME_NAME" >/dev/null 2>&1 || true

# ── 4. Flatpak apps see the same theme, icons and cursor ──────────────────
if have flatpak; then
    say "Flatpak apps: read-only access to the theme, icons and GTK settings"
    flatpak override --user \
        --filesystem=~/.themes:ro --filesystem=~/.local/share/icons:ro \
        --filesystem=xdg-config/gtk-3.0:ro --filesystem=xdg-config/gtk-4.0:ro \
        --env=GTK_THEME="$GTK_THEME_NAME" --env=XCURSOR_THEME=WhiteSur-cursors
fi

# ── 5. Snappier desktop ───────────────────────────────────────────────────
say "Snappier animations (60% duration), macOS-style scale-in windows"
kw --file kdeglobals --group KDE --key AnimationDurationFactor 0.6
kw --file kwinrc --group Plugins --key scaleEnabled true
kw --file kwinrc --group Plugins --key fadeEnabled false
kw --file kwinrc --group Compositing --key AllowTearing true    # lower latency in fullscreen games

say "No bouncing launch cursor"
kw --file klaunchrc --group BusyCursorSettings --key Bouncing false
kw --file klaunchrc --group FeedbackStyle --key BusyCursor false

say "Crisper fonts: slight hinting, RGB subpixel"
kw --file kdeglobals --group General --key XftAntialias true
kw --file kdeglobals --group General --key XftHintStyle hintslight
kw --file kdeglobals --group General --key XftSubPixel rgb

say "File search indexes names only (no background content crawling)"
kw --file baloofilerc --group General --key "only basic indexing" true

[[ -n "$QDBUS" ]] && "$QDBUS" org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true

say "Done. Restart open GTK/Flatpak apps (or log out once) to see the new look. Backup: $BACKUP"
