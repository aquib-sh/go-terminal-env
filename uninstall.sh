#!/usr/bin/env bash
# uninstall.sh: undo what install.sh changed in your home folder.
#   - removes the config links that point into this repo
#   - puts back the files install.sh moved aside (<file>.bak-<timestamp>)
#   - removes the go-terminal-env block from ~/.bashrc and ~/.zshrc
# Installed packages, Go, the Go tools, fonts and git settings are left in place
# (other things may use them). The README lists how to remove them by hand.
set -euo pipefail

REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}
BACKUPS=${XDG_STATE_HOME:-$HOME/.local/state}/go-terminal-env/backups

for dst in "$CONFIG/tmux/tmux.conf" "$CONFIG/ghostty/config" "$CONFIG/nvim" \
           "$HOME/.local/bin/tmux-sessionizer" "$HOME/.local/bin/clip"; do
    if [ -L "$dst" ] && case $(readlink "$dst") in "$REPO"/*) true ;; *) false ;; esac; then
        rm "$dst"
        echo "removed link $dst"
        # Restore the newest backup of this path, if install.sh made one.
        bak=$(grep -F "$dst.bak-" "$BACKUPS" 2>/dev/null | tail -1 || true)
        if [ -n "$bak" ] && [ -e "$bak" ]; then
            mv "$bak" "$dst"
            echo "restored $dst from $bak"
        fi
    fi
done

bak=$(grep -F "$HOME/.tmux.conf.bak-" "$BACKUPS" 2>/dev/null | tail -1 || true)
if [ -n "$bak" ] && [ -e "$bak" ] && [ ! -e "$HOME/.tmux.conf" ]; then
    mv "$bak" "$HOME/.tmux.conf"
    echo "restored ~/.tmux.conf"
fi

for rc in "$HOME/.bashrc" "${ZDOTDIR:-$HOME}/.zshrc"; do
    if [ ! -f "$rc" ] || ! grep -q '^# >>> go-terminal-env >>>$' "$rc"; then continue; fi
    tmp=$(mktemp)
    awk '/^# >>> go-terminal-env >>>$/ {skip=1} !skip {print} /^# <<< go-terminal-env <<<$/ {skip=0}' "$rc" > "$tmp"
    cat "$tmp" > "$rc"
    rm -f "$tmp"
    echo "removed the go-terminal-env block from $rc"
done

echo "Done. Open a new terminal to get your previous shell setup back."
