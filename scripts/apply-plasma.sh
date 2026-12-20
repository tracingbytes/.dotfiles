#!/usr/bin/env bash
# Apply the Fedora Mac look to the running KDE Plasma 6 session.
# Safe to re-run. Called by install.sh, or on its own: scripts/apply-plasma.sh [dark|light]
set -euo pipefail

DOCK_ONLY=0
if [[ "${1:-}" == "--dock-only" ]]; then DOCK_ONLY=1; shift; fi
VARIANT="${1:-dark}"
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SHARE="$HOME/.local/share/fedora-mac"
LOGO="$SHARE/fedora-mac.svg"
WALL="$HOME/.local/share/wallpapers/FedoraMac/fedora-mac-${VARIANT}.png"

if [[ "$VARIANT" == "light" ]]; then
    LNF="com.github.vinceliuice.WhiteSur"
    COLORS="WhiteSur"; PLASMA_THEME="WhiteSur"; ICONS="WhiteSur-light"
    KVANTUM="WhiteSur"; AURORAE="WhiteSur"
else
    LNF="com.github.vinceliuice.WhiteSur-dark"
    COLORS="WhiteSurDark"; PLASMA_THEME="WhiteSur-dark"; ICONS="WhiteSur-dark"
    KVANTUM="WhiteSurDark"; AURORAE="WhiteSur-dark"
fi

kw() { kwriteconfig6 "$@"; }
have() { command -v "$1" >/dev/null 2>&1; }

say() { printf '\e[1;34m::\e[0m %s\n' "$*"; }

if (( ! DOCK_ONLY )); then
say "Global theme ($LNF)"
plasma-apply-lookandfeel --apply "$LNF" >/dev/null 2>&1 || say "  (look-and-feel not applied: is WhiteSur-kde installed?)"

say "Colors, Plasma style, icons, cursors"
plasma-apply-colorscheme "$COLORS" >/dev/null 2>&1 || true
plasma-apply-desktoptheme "$PLASMA_THEME" >/dev/null 2>&1 || true
kw --file kdeglobals --group Icons --key Theme "$ICONS"
plasma-apply-cursortheme WhiteSur-cursors >/dev/null 2>&1 || kw --file kcminputrc --group Mouse --key cursorTheme WhiteSur-cursors

say "Application style (Kvantum: $KVANTUM)"
if have kvantummanager; then
    kvantummanager --set "$KVANTUM" >/dev/null 2>&1 || true
    kw --file kdeglobals --group KDE --key widgetStyle kvantum
fi

say "Window buttons on the left, macOS order (close, minimise, zoom)"
kw --file kwinrc --group org.kde.kdecoration2 --key library org.kde.kwin.aurorae
kw --file kwinrc --group org.kde.kdecoration2 --key theme "__aurorae__svg__${AURORAE}"
kw --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnLeft XIA
kw --file kwinrc --group org.kde.kdecoration2 --key ButtonsOnRight ""
kw --file kwinrc --group org.kde.kdecoration2 --key BorderSize None

say "Effects: magic lamp minimise, blur, no wobbly windows"
kw --file kwinrc --group Plugins --key magiclampEnabled true
kw --file kwinrc --group Plugins --key squashEnabled false
kw --file kwinrc --group Plugins --key blurEnabled true
kw --file kwinrc --group Plugins --key wobblywindowsEnabled false
kw --file kwinrc --group Effect-blur --key BlurStrength 10

say "Fonts: Inter for the UI, JetBrains Mono Nerd Font for code"
UI_FONT="Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
kw --file kdeglobals --group General --key font "$UI_FONT"
kw --file kdeglobals --group General --key menuFont "$UI_FONT"
kw --file kdeglobals --group General --key toolBarFont "$UI_FONT"
kw --file kdeglobals --group General --key smallestReadableFont "Inter,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
kw --file kdeglobals --group General --key fixed "JetBrainsMono Nerd Font,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
kw --file kdeglobals --group WM --key activeFont "Inter,10,-1,5,600,0,0,0,0,0,0,0,0,0,0,1"

say "Spotlight: KRunner centred on Meta+Space"
kw --file krunnerrc --group General --key FreeFloating true
kw --file kglobalshortcutsrc --group services --group org.kde.krunner.desktop --key _launch "Meta+Space	Alt+Space	Alt+F2	Search"

say "Double-click to open files, like Finder"
kw --file kdeglobals --group KDE --key SingleClick false

say "Konsole default profile"
kw --file konsolerc --group "Desktop Entry" --key DefaultProfile FedoraMac.profile
kw --file konsolerc --group KonsoleWindow --key RememberWindowSize false

say "Screen lock after 3 hours idle; screens never dim or turn off and the PC never sleeps on its own (on AC)"
# The Samsung LC34G55T monitors don't wake reliably from DPMS off over DisplayPort, and DDC/CI dimming
# fails on one of them, so PowerDevil's dim / screen-off / auto-sleep are all disabled.
kw --file kscreenlockerrc --group Daemon --key Autolock true
kw --file kscreenlockerrc --group Daemon --key Timeout 180
kw --file kscreenlockerrc --group Daemon --key LockGrace 30
kw --file powerdevilrc --group AC --group Display --key DimDisplayWhenIdle false
kw --file powerdevilrc --group AC --group Display --key DimDisplayIdleTimeoutSec 9000
kw --file powerdevilrc --group AC --group Display --key TurnOffDisplayWhenIdle false
kw --file powerdevilrc --group AC --group Display --key TurnOffDisplayIdleTimeoutSec 10500
kw --file powerdevilrc --group AC --group Display --key TurnOffDisplayIdleTimeoutWhenLockedSec 10500
kw --file powerdevilrc --group AC --group Display --key LockBeforeTurnOffDisplay false
kw --file powerdevilrc --group AC --group SuspendAndShutdown --key AutoSuspendAction 0
kw --file powerdevilrc --group AC --group SuspendAndShutdown --key AutoSuspendIdleTimeoutSec 14400
have gsettings && gsettings set org.gnome.desktop.session idle-delay 10800 2>/dev/null || true

say "Wallpaper and lock screen"
if [[ -f "$WALL" ]]; then
    plasma-apply-wallpaperimage "$WALL" >/dev/null 2>&1 || true
    kw --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key Image "file://$WALL"
fi

fi

say "Menu bar and dock"
QDBUS="$(command -v qdbus6 || command -v qdbus-qt6 || command -v qdbus || true)"
if [[ -z "$QDBUS" ]]; then
    say "  qdbus not found (install qt6-qttools); skipping panel layout"
else
    # Build the dock's launcher list from apps that are actually installed.
    launchers=()
    add_launcher() {
        local id
        for id in "$@"; do
            if [[ -f "/usr/share/applications/$id" || -f "$HOME/.local/share/applications/$id" \
               || -f "/var/lib/flatpak/exports/share/applications/$id" \
               || -f "$HOME/.local/share/flatpak/exports/share/applications/$id" ]]; then
                launchers+=("\"applications:$id\""); return
            fi
        done
    }
    add_launcher org.kde.dolphin.desktop
    add_launcher brave-browser.desktop com.brave.Browser.desktop
    add_launcher org.kde.konsole.desktop
    add_launcher code.desktop com.microsoft.VSCode.desktop com.visualstudio.code.desktop
    add_launcher steam.desktop com.valvesoftware.Steam.desktop
    add_launcher org.kde.discover.desktop
    add_launcher systemsettings.desktop
    joined="$(IFS=,; echo "${launchers[*]}")"

    screen="${FEDORA_MAC_SCREEN:-0}"
    [[ "$screen" =~ ^[0-9]+$ ]] || screen=0
    LAYOUT="$REPO_DIR/scripts/plasma-layout.js"
    (( DOCK_ONLY )) && LAYOUT="$REPO_DIR/scripts/dock-only.js"
    script="$(sed -e "s|@LOGO@|$LOGO|" -e "s|@LAUNCHERS@|$joined|" -e "s|@SCREEN@|$screen|" "$LAYOUT")"
    "$QDBUS" org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$script" >/dev/null
fi

if (( DOCK_ONLY )); then say "Done (dock only)."; exit 0; fi

say "Reloading KWin, screen locker and power settings"
"${QDBUS:-qdbus}" org.kde.KWin /KWin reconfigure >/dev/null 2>&1 || true
"${QDBUS:-qdbus}" org.kde.Solid.PowerManagement /org/kde/Solid/PowerManagement reparseConfiguration >/dev/null 2>&1 || true
systemctl --user try-restart plasma-powerdevil.service >/dev/null 2>&1 || true   # reparse alone can leave a dimmed screen stuck

say "Done. Log out and back in once so every app picks up the new fonts and style."
