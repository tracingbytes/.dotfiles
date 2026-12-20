#!/usr/bin/env bash
# Fedora Mac boot theme: GRUB menu + Plymouth splash / disk-unlock prompt.
# Run as:  sudo bash scripts/install-boot-theme.sh [--dry-run] [--restore]
# Backs up /etc/default/grub, grub.cfg, grubenv and the Plymouth setting first.
# Leaves the stock bgrt/spinner themes installed so --restore can switch back.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$HERE/system/boot"
GRUB_DEST=/boot/grub2/themes/fedora-mac
PLY_DEST=/usr/share/plymouth/themes/fedora-mac
BK_ROOT=/var/backups/fedora-mac-boot
DRY=0; RESTORE=0
for a in "$@"; do case "$a" in
  --dry-run) DRY=1 ;; --restore) RESTORE=1 ;;
  -h|--help) sed -n '2,6p' "$0"; exit 0 ;; *) echo "unknown option: $a" >&2; exit 2 ;;
esac; done
[[ -f "$SRC/grub/fedora-mac/background.png" && -f "$SRC/plymouth/fedora-mac/entry.png" ]] || { echo "Images missing: first run  python3 $HERE/scripts/make-boot-assets.py  (as your user)" >&2; exit 1; }
[[ $EUID -eq 0 ]] || { echo "Run with sudo: sudo bash $0" >&2; exit 1; }
run() { echo "+ $*"; (( DRY )) || "$@"; }
say() { printf '\n==> %s\n' "$*"; }

regen_grub() {
  run grub2-mkconfig -o /boot/grub2/grub.cfg.new
  (( DRY )) || grub2-script-check /boot/grub2/grub.cfg.new
  run mv -f /boot/grub2/grub.cfg.new /boot/grub2/grub.cfg
}

if (( RESTORE )); then
  last=$(ls -1d "$BK_ROOT"/* 2>/dev/null | head -n1) || true  # oldest = the original setup
  [[ -n "${last:-}" ]] || { echo "No backup in $BK_ROOT" >&2; exit 1; }
  say "Restoring from $last"
  run install -m644 "$last/default-grub" /etc/default/grub
  [[ -f "$last/grubenv" ]] && run cp -a "$last/grubenv" /boot/grub2/grubenv
  regen_grub
  run rm -rf /usr/lib/dracut/modules.d/99fedora-mac-font /etc/dracut.conf.d/90-fedora-mac-font.conf
  run plymouth-set-default-theme -R "$(cat "$last/plymouth-theme")"
  say "Restored. Reboot to see the old boot screens."; exit 0
fi

ts=$(date +%Y%m%d-%H%M%S); BK="$BK_ROOT/$ts"
say "Backing up to $BK"
run install -d -m700 "$BK"
run cp -a /etc/default/grub "$BK/default-grub"
for f in /boot/grub2/grub.cfg /boot/grub2/grubenv /etc/plymouth/plymouthd.conf; do
  [[ -e $f ]] && run cp -a "$f" "$BK/"
done
(( DRY )) || plymouth-set-default-theme > "$BK/plymouth-theme"

say "GRUB theme -> $GRUB_DEST"
run install -d "$GRUB_DEST"
run install -m644 "$SRC"/grub/fedora-mac/*.png "$GRUB_DEST/"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
fontfile() { fc-match -f '%{file}\n' "$1" | head -n1; }
fontidx()  { fc-match -f '%{index}\n' "$1" | head -n1; }
pf2name()  { python3 -I -c 'import sys
d=open(sys.argv[1],"rb").read(); i=d.index(b"NAME"); n=int.from_bytes(d[i+4:i+8],"big")
print(d[i+8:i+8+n].rstrip(b"\0").decode())' "$1"; }
mk() { # out size pattern
  local f i; f=$(fontfile "$3"); i=$(fontidx "$3")
  echo "  $1: $f (size $2)"
  grub2-mkfont -i "${i:-0}" -s "$2" -o "$tmp/$1.pf2" "$f" 2>/dev/null
}
mk item 24 'Inter:style=Regular'; mk title 34 'Inter:style=Regular'
mk small 18 'Inter:style=Regular'; mk mono 18 'JetBrains Mono:style=Regular'
cp "$SRC/grub/fedora-mac/theme.txt" "$tmp/theme.txt"
for k in item title small mono; do
  n=$(pf2name "$tmp/$k.pf2"); K=${k^^}; echo "  font $K = $n"
  sed -i "s|@FONT_$K@|$n|g" "$tmp/theme.txt"
done
grep -v '^#' "$tmp/theme.txt" | grep -q '@FONT_' && { echo "font names not filled" >&2; exit 1; }
run install -m644 "$tmp"/*.pf2 "$tmp/theme.txt" "$GRUB_DEST/"

say "GRUB settings: graphical menu with the theme, shown for 3 s"
setkey() { # key value
  if grep -q "^$1=" /etc/default/grub; then run sed -i "s|^$1=.*|$1=\"$2\"|" /etc/default/grub
  else (( DRY )) && echo "+ append $1=\"$2\"" || echo "$1=\"$2\"" >> /etc/default/grub; fi
}
setkey GRUB_TERMINAL_OUTPUT gfxterm
setkey GRUB_THEME "$GRUB_DEST/theme.txt"
setkey GRUB_GFXMODE auto
setkey GRUB_TIMEOUT 3
setkey GRUB_TIMEOUT_STYLE menu
run grub2-editenv - unset menu_auto_hide
regen_grub

say "Plymouth theme -> $PLY_DEST"
run install -d "$PLY_DEST"
for f in /usr/share/plymouth/themes/spinner/{throbber-*,animation-*,capslock,keyboard,keymap-render}*.png; do
  [[ -e $f ]] && run install -m644 "$f" "$PLY_DEST/"
done
run install -m644 "$SRC"/plymouth/fedora-mac/*.png "$SRC"/plymouth/fedora-mac/fedora-mac.plymouth "$PLY_DEST/"
say "Using Inter for the boot splash text (small dracut module, runs after plymouth)"
inter=$(fc-match -f '%{file}' 'Inter:style=Regular')
MOD=/usr/lib/dracut/modules.d/99fedora-mac-font
if (( DRY )); then echo "+ write $MOD/module-setup.sh ($inter) and /etc/dracut.conf.d/90-fedora-mac-font.conf"
else
  install -d "$MOD"
  cat > "$MOD/module-setup.sh" <<MOD
#!/bin/bash
# Fedora Mac: plymouth's label plugin always draws with /usr/share/fonts/Plymouth.ttf
check() { return 0; }
depends() { echo plymouth; }
install() {
  rm -f "\$initdir/usr/share/fonts/Plymouth.ttf"
  inst "$inter" /usr/share/fonts/Plymouth.ttf
}
MOD
  chmod 755 "$MOD/module-setup.sh"
  echo 'add_dracutmodules+=" fedora-mac-font "' > /etc/dracut.conf.d/90-fedora-mac-font.conf
fi
say "Rebuilding the initramfs for the running kernel (takes a minute)"
run plymouth-set-default-theme -R fedora-mac
say "Done. Reboot to see it. Undo with: sudo bash $0 --restore"
