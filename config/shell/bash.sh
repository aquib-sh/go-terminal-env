# go-terminal-env: bash setup. Sourced from ~/.bashrc by install.sh.
# shellcheck shell=bash source-path=SCRIPTDIR

[ -n "$BASH_VERSION" ] || return 0
case $- in *i*) ;; *) return 0 ;; esac

# shellcheck source=common.sh
. "${BASH_SOURCE[0]%/*}/common.sh"

# --- History: large, written after every command so tmux panes share it
HISTSIZE=100000
HISTFILESIZE=200000
HISTCONTROL=ignoreboth:erasedups
HISTTIMEFORMAT='%F %T  '
shopt -s histappend cmdhist
PROMPT_COMMAND="history -a${PROMPT_COMMAND:+; $PROMPT_COMMAND}"

# --- fzf key bindings: newer fzf has them built in; older distro packages ship a file.
if fzf --bash >/dev/null 2>&1; then
    eval "$(fzf --bash)"
else
    for _gte_f in /usr/share/doc/fzf/examples/key-bindings.bash \
                  /usr/share/fzf/shell/key-bindings.bash \
                  /usr/share/fzf/key-bindings.bash; do
        # shellcheck source=/dev/null
        [ -f "$_gte_f" ] && { . "$_gte_f"; break; }
    done
    unset _gte_f
fi

command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init bash)"     # z <dir>, zi
command -v starship >/dev/null 2>&1 && eval "$(starship init bash)" # prompt
# direnv last: it must wrap whatever else touched PROMPT_COMMAND.
command -v direnv >/dev/null 2>&1 && eval "$(direnv hook bash)"
