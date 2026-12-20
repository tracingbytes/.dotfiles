#!/usr/bin/env bash
# Fedora Mac: shrink the initramfs (~170 MB -> roughly 60 MB) so GRUB loads it faster.
# Drops what this PC never uses at boot:
#  - nouveau: already blacklisted on the kernel command line (rd.driver.blacklist=nouveau),
#    the proprietary nvidia driver is used instead, yet nouveau and ~103 MB of NVIDIA GSP
#    firmware were still packed into the image. The unlock prompt uses simpledrm, not nouveau.
#  - the stratis dracut module: there are no Stratis pools on this PC.
# The rescue boot entry is untouched (it is built without hostonly and keeps everything).
# Run as:  sudo bash scripts/slim-initramfs.sh [--dry-run]     Undo: --restore
set -euo pipefail
DRY=0; RESTORE=0
for a in "$@"; do case "$a" in --dry-run) DRY=1 ;; --restore) RESTORE=1 ;; *) echo "unknown option: $a" >&2; exit 2 ;; esac; done
[[ $EUID -eq 0 ]] || { echo "Run with sudo: sudo bash $0" >&2; exit 1; }
run() { echo "+ $*"; (( DRY )) || "$@"; }
KVER=$(uname -r); IMG=/boot/initramfs-$KVER.img; CONF=/etc/dracut.conf.d/91-fedora-mac-slim.conf
BK=/var/backups/fedora-mac-boot/initramfs-$KVER.img.orig
if (( RESTORE )); then
  run rm -f "$CONF"
  if [[ -f $BK ]]; then run cp -a "$BK" "$IMG"; else run dracut -f --kver "$KVER"; fi
  echo "Restored. Reboot."; exit 0
fi
echo "Before: $(du -h "$IMG" | cut -f1)"
[[ -f $BK ]] || run cp -a "$IMG" "$BK"
if (( DRY )); then echo "+ write $CONF"; else
  printf '%s\n' '# Fedora Mac: nouveau is blacklisted (nvidia is used), no Stratis pools' \
    'omit_drivers+=" nouveau "' 'omit_dracutmodules+=" stratis "' > "$CONF"
fi
run dracut -f --kver "$KVER"
if (( ! DRY )); then
  echo "After:  $(du -h "$IMG" | cut -f1)"
  echo "nouveau/GSP files left in the image: $(lsinitrd "$IMG" | grep -cE 'nouveau|firmware/nvidia' || true)"
  echo "plymouth theme in the image: $(lsinitrd "$IMG" | grep -c 'plymouth/themes/fedora-mac' || true) files; Plymouth.ttf -> $(lsinitrd "$IMG" | grep 'fonts/Plymouth.ttf' | awk '{print $NF}')"
fi
echo "Done. Reboot to use it. Undo: sudo bash $0 --restore"
