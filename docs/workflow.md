# The workflow

How the pieces fit into one Go development loop. Each section is a stage you go through
many times a day. Keys are listed in full in [keys.md](keys.md).

**The idea in one paragraph.** A *tmux session* per project keeps everything for that
project (editor, server, tests, logs) running and arranged, even when you close the
terminal. You switch projects with a fuzzy picker instead of cd-ing around. Neovim talks
to `gopls`, Go's language server, for navigation and refactoring, and to `delve` for
debugging. Tests, the server and git each live one keystroke away, in panes or popups,
so you never leave the keyboard or lose your place.

1. [Open a project](#1-open-a-project)
2. [Find your way around the code](#2-find-your-way-around-the-code)
3. [Test](#3-test)
4. [Debug](#4-debug)
5. [Measure](#5-measure)
6. [Run the service](#6-run-the-service)
7. [Lint, check, commit](#7-lint-check-commit)
8. [Per-project setup that makes this smooth](#8-per-project-setup)

## 1. Open a project

Type `t` in any shell (or `Alt+o` inside tmux). A fuzzy list of every git repo under
`~/Projects` (and `~/code`, `~/src`, `~/work`) appears; type a few letters, press Enter.

- If the project has no session yet, one is created with two windows:
  **1 edit**, Neovim already open, and **2 term**, a shell in the project folder.
- If it has one, you land back exactly where you left it.

`Alt+1` / `Alt+2` flip between the two windows. Split the term window as you like
(`Alt+\`, `Alt+-`): a typical layout is the server on the left and tests on the right.
`Ctrl-s d` detaches; everything keeps running. `t` brings you back.

Other folders: `export TMUX_SESSIONIZER_DIRS="$HOME/work:$HOME/oss"` in your shell rc.

## 2. Find your way around the code

| You want to | Press |
| --- | --- |
| Open a file by name | `Space Space`, type part of the path |
| Find text anywhere | `Space /` (or `Space sw` on the word under the cursor) |
| Browse the tree | `Space e` (`Ctrl-w p` to hop back to the code) |
| Jump to a definition | `gd`, then `Ctrl-o` to come back |
| See who calls this | `gr` (references), `Space ci` (incoming calls) |
| Find implementations of an interface | `gI` |
| Jump to a symbol | `Space ss` (this file), `Space sS` (whole project) |
| Keep 3–4 files you live in close | `Space a` pins a file; `Space 1`…`Space 4` jump to them |
| Switch between code and its test | `Space ga` |

Nothing pops up while you type. Ask for help when you want it: `Ctrl-Space` completes,
`K` shows docs, `Space ca` offers code actions (fill a struct, add JSON tags, extract a
function), `Space cr` renames everywhere, `Space cf` organises imports and formats with
gofumpt. Errors stay hidden until you press `]d` (next problem) or `Space sd` (all of
them): you see them when you're ready, not while you're mid-thought.

## 3. Test

Two ways, used for different moments.

**In Neovim, on demand.** Put the cursor inside a test and press `Space tt`: it runs just
that test (`-count=1 -v`) in a split at the bottom; `q` closes it. `Space tf` runs the
package, `Space ta` the whole module with `-race`, `Space tl` repeats the last run.
Works for benchmarks and fuzz tests too.

**In a pane, continuously.** In the term window run:

```sh
gtw ./...            # or ./internal/service/...
```

It re-runs the tests with the race detector every time you save, so you see red/green
without asking. Good while doing TDD; stop it with `Ctrl-c` when you're done.

Coverage: `gcov ./...` opens the HTML report in the browser.

## 4. Debug

When a test fails and you don't see why:

1. Move to the suspicious line and press `Space db` to set a breakpoint.
2. With the cursor inside the test, press `Space dt`: delve starts and stops there.
3. Step with `Space dn` (over), `Space di` (into), `Space do` (out).
4. `Space dh` shows the value under the cursor; `Space ds` opens all local variables;
   `Space dr` is a REPL for evaluating expressions.
5. `Space dq` stops.

`Space dc` starts other kinds of sessions (debug the main package, attach to a process).

## 5. Measure

Benchmarks are only useful if you can compare runs. `gobench` takes care of the noise:

```sh
gobench ./internal/cache -bench BenchmarkGet    # saves bench-<timestamp>.txt
# change the code
gobench ./internal/cache -bench BenchmarkGet
benchstat bench-<old>.txt bench-<new>.txt       # shows the change and whether it's real
```

What it does for you:

- runs each benchmark 10 times (`-count 10`) with `-benchmem`, so `benchstat` can tell
  a real change from noise;
- on CPUs with fast and slow cores (Intel 12th gen+, Apple-style designs on Linux), pins
  the run to the fast cores, so results don't depend on where the scheduler put it;
  override with `GOBENCH_CPUS=0-3`;
- on Linux with power profiles, holds the "performance" profile while it runs;
- warns if a laptop is on battery, where clock speeds jump around.

Profiling: `go test -bench . -cpuprofile cpu.out` then `go tool pprof -http=: cpu.out`.

## 6. Run the service

In a term pane, `air` rebuilds and restarts the service on every save (configure it
with an `.air.toml` in the project). Watch its log in that pane while you work in the
editor, and `curl` or `httpie` from another.

## 7. Lint, check, commit

```sh
golangci-lint run ./...   # v2; reads the project's .golangci.yml
govulncheck ./...         # known vulnerabilities in code paths you actually call
```

Then `Alt+g` opens lazygit in a popup over everything: `space` stages a file (or `Enter`
to stage single lines), `c` commits, `P` pushes, `q` closes and you are back where you were.
Plain `git diff` and `git log -p` use delta: syntax highlighting, line numbers, and `n`/`N`
to jump between files.

## 8. Per-project setup

A few files in a project make every step above one short command. A good starting set:

- **`.envrc`** (direnv) loads the project's environment when you cd in:
  ```sh
  dotenv_if_exists .env      # DATABASE_URL and friends, kept out of git
  ```
  Run `direnv allow` once.
- **`justfile`** names the commands you'd otherwise retype:
  ```just
  set dotenv-load
  test:
      go test -race ./...
  lint:
      golangci-lint run ./...
  dev:
      air
  ```
  `just` lists them, `just test` runs one.
- **`.air.toml`** for `air` (see [air's docs](https://github.com/air-verse/air)).
- **`go.mod` `tool` lines** pin the tools a project needs, at the project's chosen
  versions: `go get -tool github.com/pressly/goose/v3/cmd/goose`, then `go tool goose`.
  Everyone on the team gets the same version without installing anything.
