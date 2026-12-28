#!/usr/bin/env bash
# WhiteSur draws "moving something" as a box with a dot (all-scroll) or a four-way
# crosshair (fleur). Use its closed hand for both. Re-run after reinstalling the cursors.
set -euo pipefail
T="$HOME/.local/share/icons/WhiteSur-cursors"
[[ -e "$T/cursors/dnd-move" ]] || { echo "WhiteSur-cursors is not installed"; exit 1; }
for d in cursors cursors_scalable; do
    [[ -e "$T/$d/dnd-move" ]] || continue
    for name in all-scroll fleur; do
        rm -rf "${T:?}/$d/$name"
        ln -s dnd-move "$T/$d/$name"
    done
done
# the running session only reloads cursors when the theme changes
# (it only finds themes in ~/.local/share/icons when XCURSOR_PATH says so)
export XCURSOR_PATH="$HOME/.local/share/icons:/usr/share/icons"
if command -v plasma-apply-cursortheme >/dev/null; then
    plasma-apply-cursortheme breeze_cursors >/dev/null 2>&1 || true
    sleep 1
    plasma-apply-cursortheme WhiteSur-cursors >/dev/null
fi
