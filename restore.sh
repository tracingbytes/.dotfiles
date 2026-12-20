#!/usr/bin/env bash
# Undo an install: unlink the dotfiles and put back the configs saved by install.sh.
#   ./restore.sh              list backups
#   ./restore.sh <timestamp>  restore that backup
# Themes, fonts and packages stay installed; remove them by hand if you want
# (~/.local/share/{plasma,aurorae,icons,wallpapers,fonts}, ~/.config/Kvantum).
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# If a backups/ folder sits next to the repo, backups go to ../backups/dotfiles; otherwise to ~/.local/state.
if [[ -d "$REPO_DIR/../backups" ]]; then
    STATE_DIR="$(cd "$REPO_DIR/../backups" && pwd)/dotfiles"
else
    STATE_DIR="$HOME/.local/state/fedora-mac"
fi

if [[ $# -eq 0 ]]; then
    echo "Backups:"; find "$STATE_DIR" -maxdepth 1 -name "backup-*" -printf "  %f\n" 2>/dev/null | sed "s/backup-//" | sort; exit 0
fi
BACKUP="$STATE_DIR/backup-$1"
[[ -d "$BACKUP" ]] || { echo "No backup $BACKUP" >&2; exit 1; }

echo "Unlinking dotfiles"
for pkg in "$REPO_DIR"/home/*/; do
    stow -D -d "$REPO_DIR/home" -t "$HOME" "$(basename "$pkg")" || true
done

echo "Restoring files from $BACKUP"
[[ -d "$BACKUP/config" ]] && cp -a "$BACKUP/config/." "$HOME/.config/"
[[ -d "$BACKUP/home" ]] && cp -a "$BACKUP/home/." "$HOME/"

echo "Done. Log out and back in so Plasma reloads its panels and theme."
