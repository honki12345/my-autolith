#!/bin/sh
set -eu
root=$(CDPATH= cd "$(dirname "$0")/.." && pwd -P)
bin=${BIN_DIR:-"$HOME/.local/bin"}
mkdir -p "$bin"
link() {
    if [ -L "$2" ] && [ "$(readlink "$2")" = "$1" ]; then return; fi
    if [ -e "$2" ] || [ -L "$2" ]; then
        printf 'Already exists: %s\n' "$2" >&2
        exit 1
    fi
    ln -s "$1" "$2"
}
link "$root/emacs/autolith.el/al-chat" "$bin/al-chat"
if [ -n "${WORKSPACE:-}" ]; then
    mkdir -p "$WORKSPACE/.autolith/skills"
    for skill in "$root"/skills/loop*; do
        link "$skill" "$WORKSPACE/.autolith/skills/${skill##*/}"
    done
fi
printf 'Emacs config: (load "%s/emacs/al.el")\n' "$root"
