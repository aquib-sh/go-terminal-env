#!/usr/bin/env bash
# check.sh: is everything installed and working? install.sh runs this at the end;
# run it yourself any time. Exits non-zero when something required is missing.
#   scripts/check.sh
set -uo pipefail

REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)
export PATH="$HOME/.local/go/bin:$HOME/go/bin:$HOME/.local/bin:$PATH"
if [ -t 1 ]; then G=$'\033[32m' Y=$'\033[33m' R=$'\033[31m' N=$'\033[0m'; else G="" Y="" R="" N=""; fi
FAILED=0

pass() { printf '  %s✓%s %-16s %s\n' "$G" "$N" "$1" "${2:-}"; }
soft() { printf '  %s-%s %-16s %s\n' "$Y" "$N" "$1" "${2:-}"; }
fail() { printf '  %s✗%s %-16s %s\n' "$R" "$N" "$1" "${2:-}"; FAILED=1; }
ver()  { "$@" 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1; }
ge()   { awk -v a="$1" -v b="$2" 'BEGIN{n=split(a,x,".");m=split(b,y,".");for(i=1;i<=(n>m?n:m);i++){if(x[i]+0>y[i]+0)exit 0;if(x[i]+0<y[i]+0)exit 1}exit 0}'; }

# tool  version-command  minimum ("" = any)  required(1)/optional(0)
check_tool() {
    local name=$1 cmd=$2 min=$3 req=$4 v
    if ! command -v "$name" >/dev/null 2>&1; then
        if [ "$req" = 1 ]; then fail "$name" "missing"; else soft "$name" "not installed (optional)"; fi
        return
    fi
    # shellcheck disable=SC2086
    v=$(ver $cmd)
    if [ -n "$min" ] && ! ge "${v:-0}" "$min"; then
        fail "$name" "$v is too old (need $min+)"
    else
        pass "$name" "$v"
    fi
}

echo "Tools"
check_tool git      "git --version"          ""      1
check_tool tmux     "tmux -V"                3.3     1
check_tool nvim     "nvim --version"         0.11.0  1
check_tool go       "go env GOVERSION"       1.24    1
check_tool fzf      "fzf --version"          ""      1
check_tool fd       "fd --version"           ""      1
check_tool rg       "rg --version"           ""      1
check_tool zoxide   "zoxide --version"       ""      1
check_tool direnv   "direnv version"         ""      1
check_tool starship "starship --version"     ""      1
check_tool lazygit  "lazygit --version"      ""      1
check_tool just     "just --version"         ""      1
check_tool delta    "delta --version"        ""      1
check_tool eza      "eza --version"          ""      0
check_tool bat      "bat --version"          ""      0
check_tool tree-sitter "tree-sitter --version" ""    0
check_tool ghostty  "ghostty --version"      ""      0

echo "Go tools"
for t in gopls dlv gofumpt goimports gotestsum air benchstat govulncheck golangci-lint; do
    case $t in
        gopls) check_tool gopls "gopls version" "" 1 ;;
        dlv) check_tool dlv "dlv version" "" 1 ;;
        air) check_tool air "air -v" "" 1 ;;
        golangci-lint) check_tool golangci-lint "golangci-lint version" 2.0 1 ;;
        benchstat|govulncheck|goimports) if command -v "$t" >/dev/null; then pass "$t"; else fail "$t" missing; fi ;;
        *) check_tool $t "$t --version" "" 1 ;;
    esac
done

echo "Configs"
for pair in "tmux/tmux.conf:config/tmux/tmux.conf" "ghostty/config:config/ghostty/config" "nvim:config/nvim"; do
    dst=${XDG_CONFIG_HOME:-$HOME/.config}/${pair%%:*}
    if [ "$(readlink "$dst" 2>/dev/null)" = "$REPO/${pair#*:}" ]; then pass "${pair%%:*}" "linked"
    else fail "${pair%%:*}" "$dst is not linked to the repo"; fi
done

# tmux: the config must load without errors.
if command -v tmux >/dev/null; then
    err=$(tmux -L gte-check -f "$REPO/config/tmux/tmux.conf" new-session -d 'sleep 2' 2>&1; tmux -L gte-check kill-server 2>/dev/null)
    if [ -z "$err" ]; then pass "tmux.conf" "loads cleanly"; else fail "tmux.conf" "$err"; fi
fi

# shell: the setup defines the helpers.
out=$(bash -ic 'type -t gtw gobench gcov >/dev/null && echo OK' 2>/dev/null)
if [ "$out" = OK ]; then pass "bash setup" "gtw, gcov, gobench loaded"; else fail "bash setup" "\$HOME/.bashrc doesn't load config/shell/bash.sh"; fi

# Neovim: start cleanly, attach gopls to a Go file, highlight with tree-sitter.
if command -v nvim >/dev/null && command -v gopls >/dev/null; then
    tmp=$(mktemp -d)
    printf 'module example.com/check\n\ngo 1.24\n' > "$tmp/go.mod"
    printf 'package main\n\nfunc main() {}\n' > "$tmp/main.go"
    # Cap the run at 90s where a timeout command exists (macOS has none by default).
    to=""; command -v timeout >/dev/null && to="timeout 90"; command -v gtimeout >/dev/null && to="gtimeout 90"
    # shellcheck disable=SC2086
    res=$(cd "$tmp" && $to nvim --headless main.go \
        -c 'lua vim.wait(30000, function() return #vim.lsp.get_clients({ bufnr = 0, name = "gopls" }) > 0 end, 200)' \
        -c 'lua io.stdout:write("lsp=" .. #vim.lsp.get_clients({ bufnr = 0, name = "gopls" }) .. " ts=" .. tostring(vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()] ~= nil) .. "\n")' \
        -c 'qa!' 2>&1)
    rm -rf "$tmp"
    case $res in *lsp=1*) pass "nvim + gopls" "gopls attaches to Go files" ;; *) fail "nvim + gopls" "gopls didn't attach: $res" ;; esac
    case $res in *ts=true*) pass "tree-sitter" "Go highlighting active" ;; *) soft "tree-sitter" "inactive; basic highlighting used" ;; esac
fi

echo
if [ "$FAILED" = 0 ]; then echo "${G}All required checks passed.${N}"; else echo "${R}Some required checks failed.${N}"; fi
exit "$FAILED"
