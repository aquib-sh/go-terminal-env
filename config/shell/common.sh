# go-terminal-env: settings shared by bash.sh and zsh.sh (interactive shells only).
# Written to run in both bash and zsh, so it sticks to syntax both understand.

# --- PATH: user-local tools first. install.sh puts Go (~/.local/go), Go tools
# (~/go/bin) and fallback binaries such as nvim or starship (~/.local/bin) here.
for _gte_d in "$HOME/.local/go/bin" "$HOME/go/bin" "$HOME/.local/bin"; do
    case ":$PATH:" in
        *":$_gte_d:"*) ;;
        *) [ -d "$_gte_d" ] && PATH="$_gte_d:$PATH" ;;
    esac
done
unset _gte_d
export PATH

export EDITOR=nvim VISUAL=nvim

# Ctrl-s is the tmux prefix. Outside tmux, terminals treat it as "pause output"
# (XON/XOFF), which looks like a frozen screen. Turn that off.
[ -t 0 ] && stty -ixon 2>/dev/null

# --- fzf: Ctrl-T files, Ctrl-R history, Alt-C cd (key bindings are set per shell)
if command -v fd >/dev/null 2>&1; then
    export FZF_DEFAULT_COMMAND='fd --type f --hidden --exclude .git'
    export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
    export FZF_ALT_C_COMMAND='fd --type d --hidden --exclude .git'
fi
export FZF_DEFAULT_OPTS='--height 40% --layout=reverse --border'

# --- Aliases
command -v batcat >/dev/null 2>&1 && ! command -v bat >/dev/null 2>&1 && alias bat='batcat'
if command -v eza >/dev/null 2>&1; then
    alias ll='eza -l --git --group-directories-first --icons=auto'
    alias la='eza -la --git --group-directories-first --icons=auto'
    alias lt='eza --tree --level=2 --git-ignore --icons=auto'
fi
alias lg='lazygit'
alias t='tmux-sessionizer'
alias gt='go test ./...'

# --- Go helpers

# Re-run tests with -race on every save:  gtw ./internal/...   (default ./...)
gtw() {
    [ $# -eq 0 ] && set -- ./...
    gotestsum --watch --format dots -- -race "$@"
}

# Coverage report in the browser:  gcov ./pkg/...
gcov() {
    [ $# -eq 0 ] && set -- ./...
    _gte_cov="${TMPDIR:-/tmp}/gte-cover.out"
    go test -coverprofile="$_gte_cov" "$@" && go tool cover -html="$_gte_cov"
}

# Prints the CPUs with the highest max frequency, e.g. "0-3" style list "0,1,2,3".
# On hybrid CPUs (Intel P/E cores, ARM big.LITTLE) those are the fast cores; on
# uniform CPUs it is every CPU, so pinning changes nothing. Linux only.
_gte_fast_cpus() {
    [ -r /sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_max_freq ] || return 0
    _gte_max=0
    for _gte_f in /sys/devices/system/cpu/cpu[0-9]*/cpufreq/cpuinfo_max_freq; do
        _gte_v=$(cat "$_gte_f")
        [ "$_gte_v" -gt "$_gte_max" ] && _gte_max=$_gte_v
    done
    _gte_list=""
    for _gte_f in /sys/devices/system/cpu/cpu[0-9]*/cpufreq/cpuinfo_max_freq; do
        if [ "$(cat "$_gte_f")" -eq "$_gte_max" ]; then
            _gte_c=${_gte_f#/sys/devices/system/cpu/cpu}
            _gte_list="${_gte_list:+$_gte_list,}${_gte_c%%/*}"
        fi
    done
    echo "$_gte_list"
}

# Returns success when a laptop is on battery (Linux only).
_gte_on_battery() {
    [ -d /sys/class/power_supply ] || return 1
    for _gte_p in /sys/class/power_supply/*; do
        [ "$(cat "$_gte_p/type" 2>/dev/null)" = "Mains" ] || continue
        [ "$(cat "$_gte_p/online" 2>/dev/null)" = "0" ] && return 0
    done
    return 1
}

# Benchmarks you can compare: pins to the fast cores, holds the performance
# power profile while running (Linux, when available), runs 10 times, saves output.
#   gobench ./internal/cache -bench BenchmarkGet
#   benchstat old.txt bench-<timestamp>.txt
# Override the CPU list with GOBENCH_CPUS=0-3.
gobench() {
    [ $# -eq 0 ] && set -- ./...
    _gte_on_battery && echo "warning: on battery; results will be noisy. Plug in for real numbers." >&2
    _gte_out="bench-$(date +%Y%m%d-%H%M%S).txt"
    _gte_cpus="${GOBENCH_CPUS:-$(_gte_fast_cpus)}"
    set -- go test -run '^$' -bench . -benchmem -count 10 "$@"
    if [ -n "$_gte_cpus" ] && command -v taskset >/dev/null 2>&1; then
        set -- taskset -c "$_gte_cpus" "$@"
    fi
    if command -v powerprofilesctl >/dev/null 2>&1 && powerprofilesctl list 2>/dev/null | grep -q performance; then
        set -- powerprofilesctl launch -p performance -r "go benchmark" -- "$@"
    fi
    "$@" | tee "$_gte_out"
    echo "saved $_gte_out  (compare: benchstat old.txt $_gte_out)"
}
