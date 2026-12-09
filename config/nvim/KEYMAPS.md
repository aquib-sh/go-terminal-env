# Neovim keys (Go setup)

Leader is **Space**. Nothing pops up on its own: diagnostics, completion, inlay
hints and formatting all appear only when you ask. `Space sk` searches every key.

## Finding things
| Key | Action |
| --- | --- |
| Space Space / Space ff | Find files (hidden and git-ignored included; H / I toggle in the picker) |
| Space / / Space sg | Grep the project |
| Space sw | Grep word under cursor / selection |
| Space fr | Recent files in this project |
| Space fb | Open buffers |
| Space sr | Reopen the last search |
| Space e | File explorer (`l`/Enter open, `h` collapse, Backspace up) |
| Space a / Space h | Harpoon: add file / open menu |
| Space 1 … Space 9 | Jump to Harpoon file |
| Space ga | Switch between `foo.go` and `foo_test.go` |
| Space gs / Space gl | Git status / git log for this file |

## Code (gopls)
| Key | Action |
| --- | --- |
| gd / gr / gI / gy | Definition / references / implementations / type definition |
| K | Documentation |
| Ctrl-o / Ctrl-i | Back / forward after a jump |
| Space ss / Space sS | Symbols in file / workspace |
| Space ci / Space co | Incoming / outgoing calls |
| Space cr | Rename |
| Space ca | Code action (fill struct, extract, add tags, …) |
| Space cf | Organize imports + format (gofumpt) |
| Space uf | Toggle format on save (off by default) |
| Space uh | Toggle inlay hints |
| Ctrl-Space (insert) | Completion; Ctrl-n / Ctrl-p to move, Ctrl-y to accept |
| Ctrl-s Ctrl-s (insert) | Signature help (inside tmux, Ctrl-s is the prefix; pressing it twice passes it through) |

## Diagnostics (hidden by default)
| Key | Action |
| --- | --- |
| ]d / [d | Jump to next / previous and show it |
| Space ld | Show diagnostic at cursor |
| Space lv | Toggle inline diagnostics for the current line |
| Space sd / Space lq | All diagnostics in a picker / quickfix list |

## Tests (output in a bottom split, `q` closes it)
| Key | Action |
| --- | --- |
| Space tt | Test/Benchmark/Fuzz function the cursor is in (`-count=1 -v`) |
| Space tf | This package |
| Space ta | Whole module with `-race` |
| Space tl | Rerun last |

Testify suite methods (`func (s *Suite) TestX`) are not detected; use `Space tf`.
For watch mode, run `gtw ./...` in the tmux `term` window instead.

## Debugging (delve)
| Key | Action |
| --- | --- |
| Space db / Space dB | Toggle breakpoint / conditional breakpoint |
| Space dt | Debug the test under the cursor |
| Space dc | Start (pick: file, test, attach, …) / continue |
| Space dn / Space di / Space do | Step over / into / out |
| Space dC | Run to cursor |
| Space dh | Value under cursor |
| Space ds | Variables sidebar |
| Space dr | REPL (evaluate expressions) |
| Space dl / Space dq | Rerun last session / stop |

## Housekeeping
- `:Lazy` manages plugins (snacks, harpoon, treesitter, nvim-dap, nvim-dap-go).
- `:TSUpdate` updates parsers. `:checkhealth vim.lsp` if gopls misbehaves.
- gopls, dlv, gofumpt come from `~/go/bin`; `./install.sh --update` updates them.
