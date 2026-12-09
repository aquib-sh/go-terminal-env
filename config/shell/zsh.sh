# go-terminal-env: zsh setup (the default shell on macOS). Sourced from ~/.zshrc.

[[ -o interactive ]] || return 0

source "${${(%):-%x}:A:h}/common.sh"

# --- History: large and shared between tmux panes
HISTFILE=${HISTFILE:-$HOME/.zsh_history}
HISTSIZE=100000
SAVEHIST=200000
setopt SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE EXTENDED_HISTORY

# Completion, unless a framework such as oh-my-zsh already set it up.
if ! (( $+functions[compdef] )); then
    autoload -Uz compinit && compinit
fi

# --- fzf key bindings: newer fzf has them built in; older packages ship a file.
if fzf --zsh >/dev/null 2>&1; then
    source <(fzf --zsh)
else
    for _gte_f in /usr/share/doc/fzf/examples/key-bindings.zsh \
                  /usr/share/fzf/shell/key-bindings.zsh \
                  /usr/share/fzf/key-bindings.zsh; do
        [[ -f $_gte_f ]] && { source "$_gte_f"; break; }
    done
    unset _gte_f
fi

(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"     # z <dir>, zi
(( $+commands[starship] )) && eval "$(starship init zsh)" # prompt
(( $+commands[direnv] )) && eval "$(direnv hook zsh)"     # per-project .envrc
