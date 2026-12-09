-- Neovim for Go: quiet by default, help on demand.
-- Built-in LSP (Neovim 0.11) with gopls, plus a few plugins. Key reference: KEYMAPS.md

vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Options ---------------------------------------------------------------------
local o = vim.opt
o.number = true
o.relativenumber = false
o.clipboard = "unnamedplus" -- yank/paste go through the Wayland clipboard (wl-copy)
o.mouse = "a"
o.ignorecase = true
o.smartcase = true
o.undofile = true
o.splitright = true
o.splitbelow = true
o.scrolloff = 5
o.updatetime = 300
o.signcolumn = "auto" -- only appears for breakpoints
o.termguicolors = true
o.completeopt = { "menuone", "noselect", "popup", "fuzzy" }

local function map(mode, lhs, rhs, desc, opts)
  vim.keymap.set(mode, lhs, rhs, vim.tbl_extend("force", { desc = desc }, opts or {}))
end

-- Plugins (lazy.nvim) ---------------------------------------------------------
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  -- Picker + file explorer. Hidden and git-ignored files included (H / I toggle them).
  {
    "folke/snacks.nvim",
    lazy = false,
    priority = 1000,
    opts = {
      picker = {
        enabled = true,
        sources = {
          files = { hidden = true, ignored = true },
          grep = { hidden = true, ignored = true },
          explorer = { hidden = true, ignored = true },
        },
      },
      explorer = { enabled = true },
    },
  },

  -- Pin a handful of files per project and jump to them by number.
  {
    "ThePrimeagen/harpoon",
    branch = "harpoon2",
    dependencies = { "nvim-lua/plenary.nvim" },
    config = function()
      local h = require("harpoon")
      h:setup({ settings = { save_on_toggle = true, key = function() return vim.fn.getcwd() end } })
      map("n", "<leader>a", function() h:list():add() end, "Harpoon: add file")
      map("n", "<leader>h", function() h.ui:toggle_quick_menu(h:list()) end, "Harpoon: menu")
      for i = 1, 9 do
        map("n", "<leader>" .. i, function() h:list():select(i) end, "Harpoon: file " .. i)
      end
    end,
  },

  -- Syntax highlighting from tree-sitter parsers. install.sh compiles them when the
  -- tree-sitter CLI is available; otherwise Vim's built-in Go syntax is used.
  { "nvim-treesitter/nvim-treesitter", lazy = false, build = ":TSUpdate" },

  -- Debugging with delve. Loads on first use of a <leader>d key.
  {
    "leoluz/nvim-dap-go",
    dependencies = { "mfussenegger/nvim-dap" },
    config = function() require("dap-go").setup() end,
    keys = (function()
      local dap = function() return require("dap") end
      local scopes
      return {
        { "<leader>db", function() dap().toggle_breakpoint() end, desc = "Debug: toggle breakpoint" },
        { "<leader>dB", function() dap().set_breakpoint(vim.fn.input("Condition: ")) end, desc = "Debug: conditional breakpoint" },
        { "<leader>dc", function() dap().continue() end, desc = "Debug: start / continue" },
        { "<leader>dn", function() dap().step_over() end, desc = "Debug: step over" },
        { "<leader>di", function() dap().step_into() end, desc = "Debug: step into" },
        { "<leader>do", function() dap().step_out() end, desc = "Debug: step out" },
        { "<leader>dC", function() dap().run_to_cursor() end, desc = "Debug: run to cursor" },
        { "<leader>dt", function() require("dap-go").debug_test() end, desc = "Debug: nearest test" },
        { "<leader>dl", function() dap().run_last() end, desc = "Debug: rerun last" },
        { "<leader>dr", function() dap().repl.toggle() end, desc = "Debug: REPL" },
        { "<leader>dh", function() require("dap.ui.widgets").hover() end, desc = "Debug: value under cursor" },
        { "<leader>ds", function()
            local w = require("dap.ui.widgets")
            scopes = scopes or w.sidebar(w.scopes, { width = 50 })
            scopes.toggle()
          end, desc = "Debug: variables sidebar" },
        { "<leader>dq", function() dap().terminate() end, desc = "Debug: stop" },
      }
    end)(),
  },
}, {
  install = { colorscheme = { "default" } },
  checker = { enabled = false },
  change_detection = { notify = false },
  rocks = { enabled = false },
})

-- Picker/explorer paths default to NonText (#4f5258), which is unreadable on the
-- selected line's background (#2c2e33). Comment grey (#9b9ea4) stays readable.
-- Re-applied on every colorscheme change, since a colorscheme resets highlights.
local function picker_colors()
  for _, group in ipairs({ "SnacksPickerDir", "SnacksPickerPathHidden", "SnacksPickerPathIgnored" }) do
    vim.api.nvim_set_hl(0, group, { link = "Comment" })
  end
end
picker_colors()
vim.api.nvim_create_autocmd("ColorScheme", { callback = picker_colors })

vim.api.nvim_create_autocmd("FileType", {
  pattern = { "go", "gomod", "gosum", "gowork", "lua", "bash", "yaml", "json", "markdown" },
  callback = function(ev) pcall(vim.treesitter.start, ev.buf) end,
})

-- Finding things ----------------------------------------------------------------
local P = function(name, opts) return function() Snacks.picker[name](opts) end end
map("n", "<leader><space>", P("files"), "Find files")
map("n", "<leader>ff", P("files"), "Find files")
map("n", "<leader>fr", P("recent", { filter = { cwd = true } }), "Recent files (this project)")
map("n", "<leader>fb", P("buffers"), "Open buffers")
map("n", "<leader>/", P("grep"), "Grep project")
map("n", "<leader>sg", P("grep"), "Grep project")
map({ "n", "x" }, "<leader>sw", P("grep_word"), "Grep word / selection")
map("n", "<leader>sr", P("resume"), "Resume last search")
map("n", "<leader>sk", P("keymaps"), "Search keymaps")
map("n", "<leader>sd", P("diagnostics"), "All diagnostics")
map("n", "<leader>gs", P("git_status"), "Git status")
map("n", "<leader>gl", P("git_log_file"), "Git log for this file")
map("n", "<leader>e", function() Snacks.explorer() end, "File explorer")

-- Diagnostics: hidden until you ask ---------------------------------------------
vim.diagnostic.config({
  virtual_text = false,
  virtual_lines = false,
  signs = false,
  underline = false,
  update_in_insert = false,
  severity_sort = true,
  float = { border = "rounded", source = true },
  jump = { float = true }, -- ]d / [d jump to the next one and show it
})
map("n", "<leader>ld", vim.diagnostic.open_float, "Diagnostic at cursor")
map("n", "<leader>lq", function() vim.diagnostic.setqflist() end, "Diagnostics → quickfix")
map("n", "<leader>lv", function()
  local on = vim.diagnostic.config().virtual_lines
  vim.diagnostic.config({ virtual_lines = not on and { current_line = true } or false })
end, "Toggle inline diagnostics")

-- LSP: gopls ---------------------------------------------------------------------
vim.lsp.config("gopls", {
  cmd = { "gopls" },
  filetypes = { "go", "gomod", "gowork", "gotmpl" },
  root_markers = { "go.work", "go.mod", ".git" },
  settings = {
    gopls = {
      gofumpt = true,
      staticcheck = false,
      analyses = { unusedparams = false, unusedwrite = false },
      completeUnimported = true,
      usePlaceholders = false,
      hints = { -- shown only after <leader>uh
        assignVariableTypes = true,
        compositeLiteralFields = true,
        constantValues = true,
        parameterNames = true,
        rangeVariableTypes = true,
      },
    },
  },
})
vim.lsp.enable("gopls")

-- Neovim 0.11 maps grn/grr/gri/gra; drop them so `gr` works without a delay.
for _, lhs in ipairs({ "grn", "grr", "gri", "gra", "grt" }) do
  pcall(vim.keymap.del, "n", lhs)
end
pcall(vim.keymap.del, "x", "gra")

-- Organize imports, then format (gofumpt via gopls).
local function format_go(buf)
  buf = (buf == nil or buf == 0) and vim.api.nvim_get_current_buf() or buf
  local client = vim.lsp.get_clients({ bufnr = buf, name = "gopls" })[1]
  if client then
    local params = vim.lsp.util.make_range_params(0, client.offset_encoding)
    params.context = { only = { "source.organizeImports" }, diagnostics = {} }
    local res = client:request_sync("textDocument/codeAction", params, 2000, buf)
    for _, action in ipairs((res and res.result) or {}) do
      if action.edit then vim.lsp.util.apply_workspace_edit(action.edit, client.offset_encoding) end
    end
  end
  vim.lsp.buf.format({ bufnr = buf, async = false })
end

-- Format on save is off by default; <leader>uf turns it on for the session.
vim.g.go_format_on_save = false
vim.api.nvim_create_autocmd("BufWritePre", {
  pattern = "*.go",
  callback = function(ev) if vim.g.go_format_on_save then format_go(ev.buf) end end,
})
map("n", "<leader>uf", function()
  vim.g.go_format_on_save = not vim.g.go_format_on_save
  vim.notify("Format on save: " .. (vim.g.go_format_on_save and "on" or "off"))
end, "Toggle format on save")

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(ev)
    local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))
    local function bmap(mode, lhs, rhs, desc) map(mode, lhs, rhs, desc, { buffer = ev.buf }) end

    -- Completion only when asked: Ctrl-Space in insert mode.
    if client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = false })
      bmap("i", "<C-Space>", vim.lsp.completion.get, "Complete")
    end

    bmap("n", "gd", P("lsp_definitions"), "Go to definition")
    bmap("n", "gr", P("lsp_references"), "References")
    bmap("n", "gI", P("lsp_implementations"), "Implementations")
    bmap("n", "gy", P("lsp_type_definitions"), "Type definition")
    bmap("n", "<leader>ss", P("lsp_symbols"), "Symbols in file")
    bmap("n", "<leader>sS", P("lsp_workspace_symbols"), "Symbols in workspace")
    bmap("n", "<leader>ci", vim.lsp.buf.incoming_calls, "Incoming calls")
    bmap("n", "<leader>co", vim.lsp.buf.outgoing_calls, "Outgoing calls")
    bmap("n", "<leader>cr", vim.lsp.buf.rename, "Rename")
    bmap({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, "Code action")
    bmap("n", "<leader>cf", function() format_go(ev.buf) end, "Organize imports + format")
    bmap("n", "<leader>uh", function()
      vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = ev.buf }), { bufnr = ev.buf })
    end, "Toggle inlay hints")
  end,
})

-- Go tests: run in a bottom split (q closes it) -------------------------------------
local last_test

local function run_in_split(cmd, cwd)
  last_test = { cmd = cmd, cwd = cwd }
  vim.cmd("botright 15new")
  vim.fn.jobstart(cmd, { term = true, cwd = cwd })
  vim.keymap.set("n", "q", "<cmd>bwipeout!<cr>", { buffer = true, desc = "Close test output" })
  vim.cmd("normal! G")
end

local function test_nearest()
  for l = vim.fn.line("."), 1, -1 do
    local name = vim.fn.getline(l):match("^func%s+([%w_]+)%s*[%[(]")
    if name then
      local dir = vim.fn.expand("%:p:h")
      if name:match("^Benchmark") then
        return run_in_split({ "go", "test", "-run", "^$", "-bench", "^" .. name .. "$", "-benchmem", "." }, dir)
      elseif name:match("^Test") or name:match("^Fuzz") or name:match("^Example") then
        return run_in_split({ "go", "test", "-count=1", "-v", "-run", "^" .. name .. "$", "." }, dir)
      end
      break -- cursor is inside a non-test function
    end
  end
  vim.notify("Cursor is not inside a Test/Benchmark/Fuzz/Example function", vim.log.levels.WARN)
end

map("n", "<leader>tt", test_nearest, "Test: nearest")
map("n", "<leader>tf", function() run_in_split({ "go", "test", "-count=1", "." }, vim.fn.expand("%:p:h")) end, "Test: this package")
map("n", "<leader>ta", function()
  run_in_split({ "go", "test", "-race", "./..." }, vim.fs.root(0, "go.mod") or vim.fn.getcwd())
end, "Test: whole module (-race)")
map("n", "<leader>tl", function()
  if last_test then run_in_split(last_test.cmd, last_test.cwd) else vim.notify("No test run yet") end
end, "Test: rerun last")

-- foo.go <-> foo_test.go
map("n", "<leader>ga", function()
  local f = vim.fn.expand("%:p")
  local alt = f:match("_test%.go$") and (f:gsub("_test%.go$", ".go")) or (f:gsub("%.go$", "_test.go"))
  vim.cmd.edit(vim.fn.fnameescape(alt))
end, "Switch file <-> test")
