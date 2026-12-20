#!/usr/bin/env bash
# Fedora Mac: native-resolution unlock prompt + themed, non-flickering login screen.
# Run as:  sudo bash scripts/fix-boot-login.sh [--dry-run]
#  - GRUB asks the firmware for 3440x1440 and hands that mode to the kernel, so the
#    disk-unlock prompt (drawn before the NVIDIA driver loads) is sharp and full width.
#  - The Plasma Login greeter gets our wallpaper, dark colours, Inter, and your
#    monitor layout (top screen rotated, VRR off, which stops the flicker).
# Backups go to /var/backups/fedora-mac-boot/login-<ts>.
set -euo pipefail
DRY=0; [[ "${1:-}" == --dry-run ]] && DRY=1
[[ $EUID -eq 0 ]] || { echo "Run with sudo: sudo bash $0" >&2; exit 1; }
U=${SUDO_USER:?run via sudo from your own account}; UH=$(getent passwd "$U" | cut -d: -f6)
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
run() { echo "+ $*"; (( DRY )) || "$@"; }
say() { printf '\n==> %s\n' "$*"; }
BK=/var/backups/fedora-mac-boot/login-$(date +%Y%m%d-%H%M%S)
GH=$(getent passwd plasmalogin | cut -d: -f6); GH=${GH:-/var/lib/plasmalogin}
say "Backing up to $BK"
run install -d -m700 "$BK"
run cp -a /etc/default/grub "$BK/default-grub"
[[ -d $GH/.config ]] && run cp -a "$GH/.config" "$BK/plasmalogin-config"

say "GRUB: native 3440x1440 for the boot menu and the unlock prompt"
setkey() { if grep -q "^$1=" /etc/default/grub; then run sed -i "s|^$1=.*|$1=\"$2\"|" /etc/default/grub
  elif (( DRY )); then echo "+ append $1=\"$2\""; else echo "$1=\"$2\"" >> /etc/default/grub; fi; }
setkey GRUB_GFXMODE "3440x1440x32,3440x1440,2560x1080,1920x1080,auto"
setkey GRUB_GFXPAYLOAD_LINUX keep
run grub2-mkconfig -o /boot/grub2/grub.cfg.new
(( DRY )) || grub2-script-check /boot/grub2/grub.cfg.new
run mv -f /boot/grub2/grub.cfg.new /boot/grub2/grub.cfg

say "Login screen: wallpaper"
WP=$(ls "$UH"/.local/share/wallpapers/FedoraMac/fedora-mac-dark.png 2>/dev/null || ls "$HERE"/assets/wallpapers/fedora-mac-dark.png)
run install -D -m644 "$WP" /usr/share/wallpapers/FedoraMac/fedora-mac-dark.png
CONF=/etc/plasmalogin.conf.d/50-fedora-mac.conf
if (( DRY )); then echo "+ write $CONF"; else install -d /etc/plasmalogin.conf.d; cat > "$CONF" <<'C'
[Greeter]
WallpaperPlugin=org.kde.image

[Greeter][Wallpaper][org.kde.image][General]
Image=file:///usr/share/wallpapers/FedoraMac/fedora-mac-dark.png
PreviewImage=file:///usr/share/wallpapers/FedoraMac/fedora-mac-dark.png
C
fi

say "Login screen: dark colours, Inter, and your monitor layout (VRR off)"
run install -d -o plasmalogin -g plasmalogin -m750 "$GH/.config"
if [[ -f $UH/.config/kwinoutputconfig.json ]]; then
  run install -o plasmalogin -g plasmalogin -m644 "$UH/.config/kwinoutputconfig.json" "$GH/.config/kwinoutputconfig.json"
fi
kg() { run kwriteconfig6 --file "$GH/.config/kdeglobals" "$@"; }
kg --group KDE --key LookAndFeelPackage org.kde.breezedark.desktop
kg --group General --key ColorScheme BreezeDark
kg --group General --key font "Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
kg --group Icons --key Theme breeze-dark
run chown plasmalogin:plasmalogin "$GH/.config/kdeglobals"
say "Done. Reboot to see both. Undo: restore files from $BK"
