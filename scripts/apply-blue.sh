#!/usr/bin/env bash
# Put the navy/Fedora-blue variant of Fedora Mac on the running Plasma session and its apps.
# Run it after install.sh and polish.sh. Safe to re-run, no sudo.
# Back to grey WhiteSur: scripts/apply-plasma.sh dark && scripts/polish.sh dark
set -euo pipefail
REPO="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
QDBUS="$(command -v qdbus6 || command -v qdbus-qt6)"
say() { printf '\e[1;34m::\e[0m %s\n' "$*"; }
kw() { kwriteconfig6 "$@"; }

say "Building the navy themes from WhiteSur"
python3 "$REPO/scripts/build-blue-theme.py"

say "Plasma: colours, panel style, window borders"
# plasma-apply-* skip a theme that is already set, even when its files changed
plasma-apply-colorscheme BreezeDark >/dev/null
plasma-apply-colorscheme FedoraMac >/dev/null
rm -f "$HOME"/.cache/plasma_theme_FedoraMac-dark*.kcache "$HOME"/.cache/ksvg-elements*
plasma-apply-desktoptheme FedoraMac-dark >/dev/null
kw --file kwinrc --group org.kde.kdecoration2 --key theme __aurorae__svg__FedoraMac-dark
"$QDBUS" org.kde.KWin /KWin reconfigure >/dev/null

say "Closed hand instead of the box/crosshair cursor while moving things"
bash "$REPO/scripts/fix-move-cursor.sh"

say "Qt and GTK apps"
kw --file "$HOME/.config/Kvantum/kvantum.kvconfig" --group General --key theme FedoraMac
cp -r "$HOME/.themes/FedoraMac-Dark/libadwaita/." "$HOME/.config/gtk-4.0/"
for v in 3.0 4.0; do kw --file "$HOME/.config/gtk-$v/settings.ini" --group Settings --key gtk-theme-name FedoraMac-Dark; done
gsettings set org.gnome.desktop.interface gtk-theme FedoraMac-Dark
gsettings set org.gnome.desktop.interface accent-color blue
"$QDBUS" org.kde.GtkConfig /GtkConfig org.kde.GtkConfig.setGtkTheme FedoraMac-Dark >/dev/null 2>&1 || true
command -v flatpak >/dev/null && flatpak override --user --env=GTK_THEME=FedoraMac-Dark

say "kitty, cava, mpv, btop"
for pkg in kitty cava mpv; do
    dst="$HOME/.config/$pkg"
    if [[ -e "$dst" && ! -L "$dst" ]]; then echo "   $dst is a real folder, left alone"; continue; fi
    ln -sfn "$REPO/home/$pkg/.config/$pkg" "$dst"
done
mkdir -p "$HOME/.config/btop/themes"
ln -sfn "$REPO/home/btop/.config/btop/themes/fedora-mac.theme" "$HOME/.config/btop/themes/fedora-mac.theme"
if [[ -f "$HOME/.config/btop/btop.conf" ]]; then
    sed -i 's/^color_theme = .*/color_theme = "fedora-mac"/' "$HOME/.config/btop/btop.conf"
else
    echo 'color_theme = "fedora-mac"' > "$HOME/.config/btop/btop.conf"
fi

if command -v code >/dev/null; then
    say "VS Code"
    bash "$REPO/apps/vscode/build-vsix.sh" >/dev/null
    code --install-extension "$REPO/apps/vscode/fedora-mac-theme.vsix" --force >/dev/null
    vs="$HOME/.config/Code/User/settings.json"
    if grep -q '"workbench.colorTheme"' "$vs" 2>/dev/null; then
        sed -i -E 's/("workbench.colorTheme": *)"[^"]*"/\1"Fedora Mac"/' "$vs"
    else
        echo "   pick it with Ctrl+K Ctrl+T: Fedora Mac"
    fi
fi

# if the companion sway setup is checked out next to this repo, flip its shared links to blue
[[ -x "$REPO/../hanami/config/hanami/hanami-switch" ]] && "$REPO/../hanami/config/hanami/hanami-switch" off
say "Done. Restart open apps to see them in blue."
