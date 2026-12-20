#!/usr/bin/env bash
# Fedora Mac dotfiles installer
# macOS-style KDE Plasma 6 on Fedora, keeping (our own take on) the Fedora logo.
#
#   ./install.sh                 interactive install, dark variant
#   ./install.sh --light         light variant
#   ./install.sh --dry-run       print what would happen, change nothing
#   ./install.sh --no-packages   skip dnf (no sudo needed at all)
#   ./install.sh --configs-only  only re-link dotfiles and re-apply Plasma settings
#   ./install.sh --yes           don't ask for confirmation
#
# Everything except `dnf install` is done as your user, inside $HOME.
# Before touching anything, existing KDE configs and any dotfile that would be
# replaced are copied to ../backups/dotfiles/backup-<timestamp>/ (or ~/.local/state/fedora-mac/
# when there is no ../backups folder). See restore.sh.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VARIANT=dark DRY=0 PACKAGES=1 CONFIGS_ONLY=0 ASSUME_YES=0

for arg in "$@"; do
    case "$arg" in
        --light) VARIANT=light ;;
        --dark) VARIANT=dark ;;
        --dry-run) DRY=1 ;;
        --no-packages) PACKAGES=0 ;;
        --configs-only) CONFIGS_ONLY=1; PACKAGES=0 ;;
        --yes|-y) ASSUME_YES=1 ;;
        -h|--help) sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Unknown option: $arg" >&2; exit 2 ;;
    esac
done

# ── Pinned third-party sources (bump deliberately, never "latest") ──────────
WHITESUR_KDE_COMMIT=cf4df59ce91004f7ea39358b1b8ff917d5c329f7
WHITESUR_ICONS_COMMIT=73d8040da51a9ed74e47c7366e7e9ff437601a5c
WHITESUR_CURSORS_COMMIT=e190baf618ed95ee217d2fd45589bd309b37672b
NERDFONT_VERSION=v3.5.1
NERDFONT_SHA256=04d5e8f903693f9dd13e16f867e994834e681eb3c72c0d337a770dcda09010cf
STARSHIP_VERSION=v1.28.1
STARSHIP_SHA256=e37c84a07c3ed34da273934c2474380ddac1f1c67a6593051e8a938b04e3e168

PACKAGES_DNF=(
    git stow kvantum qt6-qttools fastfetch
    rsms-inter-fonts jetbrains-mono-fonts-all
    wl-clipboard bat eza starship
)
STOW_PACKAGES=(fastfetch konsole starship shell)

STAMP="$(date +%Y%m%d-%H%M%S)"
# If a backups/ folder sits next to the repo, backups go to ../backups/dotfiles; otherwise to ~/.local/state.
if [[ -d "$REPO_DIR/../backups" ]]; then
    STATE_DIR="$(cd "$REPO_DIR/../backups" && pwd)/dotfiles"
else
    STATE_DIR="$HOME/.local/state/fedora-mac"
fi
BACKUP_DIR="$STATE_DIR/backup-$STAMP"
SHARE="$HOME/.local/share/fedora-mac"

c_blue=$'\e[1;34m' c_yellow=$'\e[1;33m' c_red=$'\e[1;31m' c_off=$'\e[0m'
say()  { printf '%s==>%s %s\n' "$c_blue" "$c_off" "$*"; }
warn() { printf '%s!!%s  %s\n' "$c_yellow" "$c_off" "$*" >&2; }
die()  { printf '%sxx%s  %s\n' "$c_red" "$c_off" "$*" >&2; exit 1; }
run()  { if (( DRY )); then printf '   [dry-run] %s\n' "$*"; else "$@"; fi; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# ── Pre-flight ────────────────────────────────────────────────────────────
(( EUID != 0 )) || die "Run this as your normal user, not root. It asks for sudo only for dnf."
# Read ID in a subshell: sourcing os-release here would clobber our VARIANT variable.
OS_ID="$( [[ -r /etc/os-release ]] && . /etc/os-release; echo "${ID:-unknown}")"
[[ "$OS_ID" == "fedora" ]] || warn "This doesn't look like Fedora (ID=$OS_ID). Continuing anyway."
[[ "${XDG_CURRENT_DESKTOP:-}" == *KDE* ]] || warn "You're not in a KDE Plasma session; Plasma settings will apply on next login only if run from Plasma."

cat <<MSG

  Fedora Mac dotfiles  ($VARIANT variant)

  This will:
$( (( PACKAGES )) && echo "   - sudo dnf install: ${PACKAGES_DNF[*]}" )
$( (( CONFIGS_ONLY )) || echo "   - install WhiteSur KDE theme, icons and cursors (pinned commits) into ~/.local/share" )
$( (( CONFIGS_ONLY )) || echo "   - install JetBrainsMono Nerd Font $NERDFONT_VERSION into ~/.local/share/fonts (sha256 checked)" )
   - back up your current KDE config to $BACKUP_DIR
   - symlink dotfiles with GNU Stow: ${STOW_PACKAGES[*]}
   - re-arrange your panels into a top menu bar + bottom dock and apply the theme

MSG
if (( ! ASSUME_YES && ! DRY )); then
    read -r -p "Continue? [y/N] " ans
    [[ "$ans" =~ ^[Yy]$ ]] || { echo "Nothing changed."; exit 0; }
fi

# ── 1. Packages ───────────────────────────────────────────────────────────
if (( PACKAGES )); then
    say "Installing packages with dnf (unavailable ones are skipped)"
    run sudo dnf install -y --skip-unavailable "${PACKAGES_DNF[@]}"
fi
command -v stow >/dev/null || (( DRY )) || die "GNU Stow is missing: sudo dnf install stow"

# Fetch one exact commit of a git repo into $TMP/<name>
fetch_pinned() {
    local dir="$TMP/$1" url="$2" commit="$3"
    run git init -q "$dir"
    run git -C "$dir" fetch -q --depth 1 "$url" "$commit"
    run git -C "$dir" -c advice.detachedHead=false checkout -q FETCH_HEAD
}

# Download a file and refuse it unless the sha256 matches
fetch_verified() {
    local url="$1" sha="$2" out="$3"
    run curl -fsSL --proto '=https' --tlsv1.2 -o "$out" "$url"
    if (( ! DRY )); then
        echo "$sha  $out" | sha256sum -c --quiet - || die "Checksum mismatch for $url, refusing to install it."
    fi
}

if (( ! CONFIGS_ONLY )); then
    # ── 2. Themes ─────────────────────────────────────────────────────────
    say "Installing WhiteSur KDE theme, icons and cursors (user-local)"
    fetch_pinned WhiteSur-kde https://github.com/vinceliuice/WhiteSur-kde.git "$WHITESUR_KDE_COMMIT"
    fetch_pinned WhiteSur-icon-theme https://github.com/vinceliuice/WhiteSur-icon-theme.git "$WHITESUR_ICONS_COMMIT"
    fetch_pinned WhiteSur-cursors https://github.com/vinceliuice/WhiteSur-cursors.git "$WHITESUR_CURSORS_COMMIT"
    run bash -c "cd '$TMP/WhiteSur-kde' && ./install.sh"
    run bash -c "cd '$TMP/WhiteSur-icon-theme' && ./install.sh -t default"
    run bash -c "cd '$TMP/WhiteSur-cursors' && ./install.sh"

    # ── 3. Fonts and prompt ───────────────────────────────────────────────
    if ! grep -q "JetBrainsMono Nerd Font" <<<"$(fc-list 2>/dev/null)"; then
        say "Installing JetBrainsMono Nerd Font $NERDFONT_VERSION"
        fetch_verified "https://github.com/ryanoasis/nerd-fonts/releases/download/$NERDFONT_VERSION/JetBrainsMono.tar.xz" \
            "$NERDFONT_SHA256" "$TMP/JetBrainsMono.tar.xz"
        run mkdir -p "$HOME/.local/share/fonts/JetBrainsMonoNerd"
        run tar -xJf "$TMP/JetBrainsMono.tar.xz" -C "$HOME/.local/share/fonts/JetBrainsMonoNerd" --wildcards '*.ttf'
        run fc-cache -f "$HOME/.local/share/fonts"
    fi
    if ! command -v starship >/dev/null && [[ "$(uname -m)" == "x86_64" ]]; then
        say "starship isn't in your repos; installing pinned $STARSHIP_VERSION to ~/.local/bin"
        fetch_verified "https://github.com/starship/starship/releases/download/$STARSHIP_VERSION/starship-x86_64-unknown-linux-musl.tar.gz" \
            "$STARSHIP_SHA256" "$TMP/starship.tar.gz"
        run mkdir -p "$HOME/.local/bin"
        run tar -xzf "$TMP/starship.tar.gz" -C "$HOME/.local/bin" starship
    fi
fi

# ── 4. Logo and wallpapers ───────────────────────────────────────────────
say "Installing the Fedora Mac logo and wallpapers"
run mkdir -p "$SHARE" "$HOME/.local/share/wallpapers/FedoraMac" "$HOME/.local/share/icons/hicolor/scalable/apps"
run cp "$REPO_DIR/assets/logo/fedora-mac.svg" "$REPO_DIR/assets/logo/fedora-mac-symbolic.svg" "$SHARE/"
run cp "$REPO_DIR/assets/logo/fedora-mac.svg" "$HOME/.local/share/icons/hicolor/scalable/apps/fedora-mac.svg"
run cp "$REPO_DIR"/assets/wallpapers/fedora-mac-*.png "$HOME/.local/share/wallpapers/FedoraMac/"

# Swap WhiteSur's Apple "start-here" icons for our logo, so menus and the
# lock/logout screens show Fedora Mac instead of an Apple.
for theme in "$HOME"/.local/share/icons/WhiteSur*; do
    [[ -d "$theme" && "$theme" != *cursors* ]] || continue
    while IFS= read -r -d '' icon; do
        if [[ "$icon" == *symbolic* ]]; then src="$SHARE/fedora-mac-symbolic.svg"; else src="$SHARE/fedora-mac.svg"; fi
        run rm -f "$icon"; run cp "$src" "$icon"
    done < <(find "$theme" -name 'start-here*.svg' ! -name '*manjaro*' ! -name '*pop-os*' ! -name '*xfce*' -print0)
done

# Swap WhiteSur's Apple splash screen (shown right after login) for the
# Fedora Mac logo on our own wallpaper.
for lnf in "$HOME"/.local/share/plasma/look-and-feel/com.github.vinceliuice.WhiteSur*; do
    img="$lnf/contents/splash/images"
    [[ -d "$img" ]] || continue
    if [[ "$lnf" == *dark* ]]; then wall=dark; else wall=light; fi
    (( DRY )) || sed -e 's/width="512" height="512"/width="160" height="160"/' \
        "$REPO_DIR/assets/logo/fedora-mac.svg" > "$img/logo.svg"
    run cp "$REPO_DIR/assets/wallpapers/fedora-mac-$wall.png" "$img/background.png"
done

# ── 5. Backup ─────────────────────────────────────────────────────────────
say "Backing up current KDE settings to $BACKUP_DIR"
run mkdir -p "$BACKUP_DIR/config"
for f in kdeglobals kwinrc krunnerrc kglobalshortcutsrc konsolerc kcminputrc kscreenlockerrc \
         plasmarc plasmashellrc plasma-org.kde.plasma.desktop-appletsrc ksplashrc Kvantum/kvantum.kvconfig; do
    if [[ -e "$HOME/.config/$f" ]]; then
        run mkdir -p "$BACKUP_DIR/config/$(dirname "$f")"
        run cp -a "$HOME/.config/$f" "$BACKUP_DIR/config/$f"
    fi
done

# ── 6. Link dotfiles with Stow ────────────────────────────────────────────
say "Linking dotfiles with GNU Stow"
for pkg in "${STOW_PACKAGES[@]}"; do
    # Move any real file that would block the symlink into the backup first.
    while IFS= read -r -d '' rel; do
        rel="${rel#./}"
        target="$HOME/$rel"
        if [[ -L "$target" && "$(readlink -f "$target")" == "$REPO_DIR"/* ]]; then
            continue    # already ours
        fi
        if [[ -e "$target" || -L "$target" ]]; then
            warn "Backing up existing ~/$rel"
            run mkdir -p "$BACKUP_DIR/home/$(dirname "$rel")"
            run mv "$target" "$BACKUP_DIR/home/$rel"
        fi
    done < <(cd "$REPO_DIR/home/$pkg" && find . -type f -print0)
    run stow --no-folding --restow -d "$REPO_DIR/home" -t "$HOME" "$pkg"
done

# ── 7. Plasma ─────────────────────────────────────────────────────────────
if [[ "${XDG_CURRENT_DESKTOP:-}" == *KDE* ]]; then
    say "Applying Plasma settings"
    run bash "$REPO_DIR/scripts/apply-plasma.sh" "$VARIANT"
else
    warn "Not in Plasma: run scripts/apply-plasma.sh $VARIANT from a Plasma session later."
fi

(( DRY )) || { mkdir -p "$STATE_DIR"; echo "$STAMP $VARIANT" >> "$STATE_DIR/installs.log"; }
say "All done. Log out and back in once. Undo with: ./restore.sh $STAMP"
