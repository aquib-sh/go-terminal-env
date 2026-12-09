# Keys

Everything you press, in one place. The design rule: **the things you do all day are a
single chord; rarer things take a prefix.** No Ctrl-a/Ctrl-b gymnastics on a laptop keyboard.

On macOS, "Alt" is the **Option** key (Ghostty's config turns that on).

- [tmux](#tmux): panes, windows, projects
- [Shell](#shell): finding files, jumping to folders, Go helpers
- [Neovim](#neovim): editing Go
- [Ghostty](#ghostty)

## tmux

### Every day: Alt + key, no prefix

| Keys | Action |
| --- | --- |
| `Alt+h/j/k/l` | Move to the pane left / down / up / right |
| `Alt+H/J/K/L` | Resize the pane (hold Shift) |
| `Alt+\` | Split side by side |
| `Alt+-` | Split top and bottom |
| `Alt+z` | Zoom the pane to full screen and back |
| `Alt+1` … `Alt+5` | Go to window 1 … 5 |
| `Alt+o` | Project picker: jump to (or create) a project's session |
| `Alt+g` | lazygit in a popup, in the current folder |
| `Alt+u` | Scroll back (copy mode). Then `Alt+u`/`Alt+d` page, `/` search, `q` leaves |

### Less often: prefix `Ctrl-s`, then a key

| Keys | Action |
| --- | --- |
| `Ctrl-s d` | Detach (sessions keep running; `tmux a` to come back) |
| `Ctrl-s c` | New window |
| `Ctrl-s S` | Pick a session or window from a tree |
| `Ctrl-s ,` | Rename the window |
| `Ctrl-s [` | Copy mode (same as `Alt+u`) |
| `Ctrl-s !` | Break the pane out into its own window |
| `Ctrl-s m` | Mark the pane (for `join-pane`, below) |
| `Ctrl-s :` | tmux command prompt |
| `Ctrl-s r` | Reload the tmux config |
| `Ctrl-s Ctrl-s` | Send a real Ctrl-s to the program (Neovim's signature help) |
| `Ctrl-s f` / `Ctrl-s g` | Project picker / lazygit (same as `Alt+o` / `Alt+g`) |
| `Ctrl-s \|` / `Ctrl-s -` | Split (same as `Alt+\` / `Alt+-`) |

### Copy mode (vi keys)

| Keys | Action |
| --- | --- |
| `v` then move | Select |
| `y` | Copy to the system clipboard and leave |
| `/` / `?` | Search down / up, then `n` / `N` |
| `q` | Leave |

Selecting with the mouse copies too. Copying works over SSH (OSC 52) and locally via
`clip`, which picks `wl-copy`, `xclip` or `pbcopy`.

### Moving panes between windows

- Pane → own window: `Ctrl-s !`
- Window 3 → pane here: `Ctrl-s :` then `join-pane -h -s :3` (`-v` to stack it below)
- Or mark a pane with `Ctrl-s m`, go to the target window, `Ctrl-s :` then `join-pane -h`

### Sessions from the shell

| Command | Action |
| --- | --- |
| `t` | Project picker (outside tmux it attaches) |
| `tmux ls` | List sessions |
| `tmux a` | Attach to the last session |
| `tmux kill-session -t name` | Close a session (or `exit` in each of its panes) |

## Shell

| Keys / command | Action |
| --- | --- |
| `Ctrl-r` | Fuzzy search command history (shared across all panes) |
| `Ctrl-t` | Fuzzy pick a file and paste its path |
| `Alt-c` | Fuzzy pick a folder and cd into it |
| `z foo` | Jump to the most used folder matching "foo" (`zi` to pick) |
| `ll` / `la` / `lt` | List / list all / tree (eza) |
| `lg` | lazygit |
| `t` | Project picker |
| `gt` | `go test ./...` |
| `gtw [pkgs]` | Re-run tests with `-race` on every save |
| `gcov [pkgs]` | Coverage report in the browser |
| `gobench [pkgs] [flags]` | Benchmarks you can compare (see [workflow](workflow.md#5-measure)) |

`direnv` loads a project's `.envrc` when you cd into it and unloads it when you leave.
Run `direnv allow` once per project to trust it.

## Neovim

Leader is **Space**. The full list lives next to the config, in
[`config/nvim/KEYMAPS.md`](../config/nvim/KEYMAPS.md); inside Neovim, `Space sk` searches
every key. The ones to learn first:

| Keys | Action |
| --- | --- |
| `Space Space` | Find a file |
| `Space /` | Grep the project |
| `Space e` | File explorer (`Ctrl-w p` jumps between it and the editor) |
| `gd` / `gr` | Go to definition / find references (`Ctrl-o` comes back) |
| `K` | Documentation |
| `Space ca` / `Space cr` | Code action / rename |
| `Space tt` / `Space tf` | Run the test under the cursor / the package's tests |
| `Space db` / `Space dt` | Breakpoint / debug the test under the cursor |
| `]d` / `Space sd` | Next diagnostic / all diagnostics (hidden until you ask) |
| `Ctrl-Space` (insert) | Completion |

## Ghostty

The first window opens straight into tmux (session `main`); later windows and tabs are
plain shells. Ghostty's own tab shortcuts on `Alt+1..9` are turned off so tmux gets them.

| Keys | Action |
| --- | --- |
| `Ctrl+Shift+c` / `Ctrl+Shift+v` | Copy / paste (`Cmd+c` / `Cmd+v` on macOS) |
| `Ctrl+=` / `Ctrl+-` | Font size |
| `Ctrl+Shift+,` | Reload the Ghostty config |
