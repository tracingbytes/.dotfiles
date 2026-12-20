#!/usr/bin/env bash
# Fedora Mac: login screen wallpaper (main config), faster boot, smoother GRUB.
# Run as:  sudo bash scripts/fix-boot-speed.sh [--dry-run]
# Backups go to /var/backups/fedora-mac-boot/speed-<ts>; undo steps are printed at the end.
set -euo pipefail
DRY=0; [[ "${1:-}" == --dry-run ]] && DRY=1
[[ $EUID -eq 0 ]] || { echo "Run with sudo: sudo bash $0" >&2; exit 1; }
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BG="$HERE/system/boot/grub/fedora-mac/background-3440x1440.png"
TH=/boot/grub2/themes/fedora-mac
run() { echo "+ $*"; (( DRY )) || "$@"; }
say() { printf '\n==> %s\n' "$*"; }
[[ -f $BG ]] || { echo "Missing $BG: run python3 scripts/make-grub-bg-3440.py first" >&2; exit 1; }
BK=/var/backups/fedora-mac-boot/speed-$(date +%Y%m%d-%H%M%S)
say "Backing up to $BK"
run install -d -m700 "$BK"
run cp -a /etc/plasmalogin.conf /etc/default/grub "$TH/theme.txt" "$BK/"

say "Login screen wallpaper, set in the main config file (the drop-in was overridden)"
W=file:///usr/share/wallpapers/FedoraMac/fedora-mac-dark.png
run kwriteconfig6 --file /etc/plasmalogin.conf --group Greeter --key WallpaperPlugin org.kde.image
for k in Image PreviewImage; do
  run kwriteconfig6 --file /etc/plasmalogin.conf --group Greeter --group Wallpaper --group org.kde.image --group General --key "$k" "$W"
done

say "Boot: stop waiting ~7 s for the network before the login screen (no iSCSI disks here)"
# iscsi.service is "indirect" (enabled via iscsi-starter), so disable the starters and sockets
# and mask iscsi.service itself so nothing can queue it behind network-online.target.
run systemctl disable iscsi-starter.service iscsi-onboot.service iscsid.socket iscsiuio.socket
run systemctl mask iscsi.service

say "GRUB: full-size background (no scaling on every redraw), menu shown 2 s"
run install -m644 "$BG" "$TH/background-3440x1440.png"
run sed -i 's|^desktop-image: .*|desktop-image: "background-3440x1440.png"|' "$TH/theme.txt"
run sed -i 's|^GRUB_TIMEOUT=.*|GRUB_TIMEOUT="2"|' /etc/default/grub
run grub2-mkconfig -o /boot/grub2/grub.cfg.new
(( DRY )) || grub2-script-check /boot/grub2/grub.cfg.new
run mv -f /boot/grub2/grub.cfg.new /boot/grub2/grub.cfg

say "Initramfs size report (read-only, for the next step)"
lsinitrd "/boot/initramfs-$(uname -r).img" 2>/dev/null | sort -k5 -n | tail -25 || true
lsinitrd -m "/boot/initramfs-$(uname -r).img" 2>/dev/null | tail -60 || true

say "Done. Reboot to see it.
Undo: cp $BK/plasmalogin.conf /etc/; cp $BK/grub /etc/default/grub; cp $BK/theme.txt $TH/;
      systemctl unmask iscsi.service; systemctl enable iscsi-starter.service iscsi-onboot.service iscsid.socket iscsiuio.socket;
      grub2-mkconfig -o /boot/grub2/grub.cfg"
