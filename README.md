# Fedora Mac dotfiles

macOS-style KDE Plasma 6 for Fedora, with its own Fedora-blue logo instead of an Apple.

![logo and wallpapers](assets/preview.png)

## What you get

| Area | macOS feel | How |
|---|---|---|
| Global theme | Big Sur / Sonoma look, dark or light | [WhiteSur KDE](https://github.com/vinceliuice/WhiteSur-kde), icons and cursors, pinned to exact commits |
| Logo | Fedora Mac mark in a macOS squircle (`assets/logo/`) | Replaces the Apple "start-here" icons and is the menu-bar button |
| Top bar | Logo menu, global app menu, tray, `Fri 19 Dec 18:51` clock | `scripts/plasma-layout.js` |
| Dock | Floating, centred, dodges windows; Launchpad, apps, Trash | Same script; launchers are only added for apps you have installed (Dolphin, Brave, Konsole, VS Code, Steam, Discover, Settings) |
| Windows | Close / minimise / zoom on the **left**, magic-lamp minimise, blur | `scripts/apply-plasma.sh` (kwriteconfig6) |
| Spotlight | KRunner centred on **Meta+Space** | same |
| Fonts | Inter for the UI, JetBrains Mono Nerd Font for code | dnf + pinned Nerd Font release (sha256 checked) |
| Terminal | Konsole profile "FedoraMac": translucent, blurred, traffic-light palette | `home/konsole/` |
| Prompt | Starship, two-line, Fedora blue | `home/starship/` |
| fastfetch | Custom layout with the logo drawn in truecolor half-blocks | `home/fastfetch/` |
| Wallpapers | Dark and light 4K waves in Fedora blues | `assets/wallpapers/` |

## Install

```bash
git clone https://github.com/tracingbytes/.dotfiles.git ~/.dotfiles
cd ~/.dotfiles
bash install.sh --dry-run              # shows every step, changes nothing
bash install.sh                        # asks before doing anything
```

Options: `--light`, `--no-packages` (no sudo at all), `--configs-only` (re-link and re-apply only), `--yes`.

Log out and back in once afterwards. Installed Brave / VS Code / Steam later? Run
`bash scripts/apply-plasma.sh` again and they'll appear in the dock.

## Navy variant

`bash scripts/apply-blue.sh` swaps WhiteSur's neutral greys for the navy of the wallpaper and Konsole
profile, with Fedora blue as the accent. Run it after `install.sh` and `scripts/polish.sh`.

- `scripts/build-blue-theme.py` recolours a copy of the installed WhiteSur themes: colour scheme, Plasma
  style, window borders, Kvantum, GTK 2/3/4. The originals stay as they are.
- kitty, cava, mpv and btop get matching configs from `home/`, VS Code a theme from `apps/vscode/`.
- Brave: `brave://extensions` > Developer mode > Load unpacked > `apps/brave-theme`.
- YouTube, YouTube Music and Canva: import `apps/web/fedora-mac-stylus.json` in the Stylus extension.
- Back to grey: `bash scripts/apply-plasma.sh dark && bash scripts/polish.sh dark`.

## Undo

```bash
bash restore.sh               # lists backups
bash restore.sh 20261219-185851
```

That unlinks the dotfiles and puts back your previous KDE config files. Themes and fonts stay in
`~/.local/share` until you delete them.

## Security and privacy

- **Only `dnf install` uses sudo.** Everything else is written inside your home folder; the script refuses to run as root.
- **No `curl | sh`.** Third-party themes are fetched at a pinned git commit; the two downloaded
  binaries (Nerd Font, Starship fallback) are pinned to a version and rejected unless their SHA-256 matches.
  Bump the pins at the top of `install.sh` on purpose, after reading the upstream changes.
- **Backups first.** Your current KDE configs and any dotfile that would be replaced are copied to
  `~/.local/state/fedora-mac/backup-<timestamp>/` (or `../backups/dotfiles/` if a `backups` folder sits next to
  the repo) before anything changes.
- **No secrets in this repo.** Nothing here holds keys, tokens, hostnames or IPs; `.gitignore` blocks
  the usual secret files. Keep passwords in your vault, not in dotfiles.
- **No telemetry.** Nothing phones home, and the fastfetch layout leaves out your local IP so screenshots
  don't leak your network.

## Layout

```
install.sh / restore.sh
scripts/apply-plasma.sh     KDE settings via kwriteconfig6 + panel layout via D-Bus
scripts/plasma-layout.js    top bar + dock definition
scripts/make-ansi-logo.py   regenerates the fastfetch logo from a PNG
home/<package>/...          GNU Stow packages, mirrored into $HOME as symlinks
assets/logo, assets/wallpapers
```

KDE's own config files (`kdeglobals`, `kwinrc`, …) are **set** by `apply-plasma.sh` rather than
symlinked, because Plasma rewrites them constantly and would break the links.

## Tweaks

- Real image logo in fastfetch: in `home/fastfetch/.config/fastfetch/config.jsonc` set
  `"type": "kitty-direct"` and `"source": "~/.config/fastfetch/logo.png"`.
- Monochrome menu-bar logo (more like macOS): change `@LOGO@` handling in `apply-plasma.sh` to
  `fedora-mac-symbolic.svg`.
- New logo? Edit `assets/logo/fedora-mac.svg`, then
  `rsvg-convert -w 512 assets/logo/fedora-mac.svg -o assets/logo/fedora-mac-512.png &&
  python3 scripts/make-ansi-logo.py assets/logo/fedora-mac-512.png home/fastfetch/.config/fastfetch/logo.ansi 32`.

## Not covered (yet)

- Login screen (SDDM / Plasma Login) theming: needs root, left out on purpose.
- GTK apps keep KDE's Breeze GTK, which already follows the colour scheme.
