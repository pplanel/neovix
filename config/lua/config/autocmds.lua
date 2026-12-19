local function augroup(name) return vim.api.nvim_create_augroup("neovix_" .. name, { clear = true }) end

-- Reload files changed outside of nvim
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter", "CursorHold", "CursorHoldI", "TermClose", "TermLeave" }, {
  group = augroup("checktime"),
  callback = function()
    if vim.o.buftype ~= "nofile" and vim.fn.mode() ~= "c" and vim.fn.getcmdwintype() == "" then vim.cmd("checktime") end
  end,
})

-- Follow the focused buffer: cd to its project root (git root first, so a
-- crate inside a workspace still means the repo), else its directory. Only
-- real files; terminals, trees, pickers and URI buffers keep the current cwd.
vim.api.nvim_create_autocmd("BufEnter", {
  group = augroup("follow_cwd"),
  callback = function(event)
    if vim.bo[event.buf].buftype ~= "" then return end
    local name = vim.api.nvim_buf_get_name(event.buf)
    if name == "" or name:match("^%w[%w+.-]*://") then return end
    local root = vim.fs.root(event.buf, {
      ".git",
      { "Cargo.toml", "go.mod", "package.json", "pyproject.toml", "flake.nix", "Package.swift", "Makefile" },
    }) or vim.fs.dirname(name)
    if vim.fn.isdirectory(root) == 1 and root ~= vim.fn.getcwd() then vim.fn.chdir(root) end
  end,
})

vim.api.nvim_create_autocmd("FileChangedShellPost", {
  group = augroup("checktime_notify"),
  callback = function() vim.notify("File changed on disk. Buffer reloaded!", vim.log.levels.WARN) end,
})

vim.api.nvim_create_autocmd("TextYankPost", {
  group = augroup("highlight_yank"),
  callback = function() vim.hl.on_yank() end,
})

vim.api.nvim_create_autocmd("VimResized", {
  group = augroup("resize_splits"),
  callback = function()
    local current_tab = vim.fn.tabpagenr()
    vim.cmd("tabdo wincmd =")
    vim.cmd("tabnext " .. current_tab)
  end,
})

-- Jump to the last cursor position when reopening a buffer
vim.api.nvim_create_autocmd("BufReadPost", {
  group = augroup("last_loc"),
  callback = function(event)
    local buf = event.buf
    if vim.bo[buf].filetype == "gitcommit" or vim.b[buf].neovix_last_loc then return end
    vim.b[buf].neovix_last_loc = true
    local mark = vim.api.nvim_buf_get_mark(buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(buf) then pcall(vim.api.nvim_win_set_cursor, 0, mark) end
  end,
})

-- Close throwaway windows with q
vim.api.nvim_create_autocmd("FileType", {
  group = augroup("close_with_q"),
  pattern = {
    "checkhealth",
    "dap-float",
    "dap-repl",
    "gitsigns-blame",
    "grug-far",
    "help",
    "lspinfo",
    "neotest-output",
    "neotest-output-panel",
    "neotest-summary",
    "notify",
    "qf",
    "startuptime",
  },
  callback = function(event)
    vim.bo[event.buf].buflisted = false
    vim.schedule(function()
      vim.keymap.set("n", "q", function()
        vim.cmd("close")
        pcall(vim.api.nvim_buf_delete, event.buf, { force = true })
      end, { buffer = event.buf, silent = true, desc = "Quit buffer" })
    end)
  end,
})

-- Prose-friendly defaults
vim.api.nvim_create_autocmd("FileType", {
  group = augroup("wrap_spell"),
  pattern = { "text", "plaintex", "typst", "gitcommit", "markdown" },
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.spell = true
  end,
})

-- JSON: don't hide quotes
vim.api.nvim_create_autocmd("FileType", {
  group = augroup("json_conceal"),
  pattern = { "json", "jsonc", "json5" },
  callback = function() vim.opt_local.conceallevel = 0 end,
})

-- Create missing parent directories on save
vim.api.nvim_create_autocmd("BufWritePre", {
  group = augroup("auto_create_dir"),
  callback = function(event)
    if event.match:match("^%w%w+:[\\/][\\/]") then return end
    local file = vim.uv.fs_realpath(event.match) or event.match
    vim.fn.mkdir(vim.fn.fnamemodify(file, ":p:h"), "p")
  end,
})

--  create a clean, distraction-free reading view whenever a man page opens:
vim.api.nvim_create_autocmd("FileType", {
  pattern = "man",
  callback = function()
    -- Hide line numbers and sign/fold columns
    vim.opt_local.number = false
    vim.opt_local.relativenumber = false
    vim.opt_local.signcolumn = "no"
    vim.opt_local.foldcolumn = "0"

    -- Hide cursor line highlight and wrap text cleanly
    vim.opt_local.cursorline = false
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true

    -- Hide the statusline and tabline when launched standalone via MANPAGER
    if vim.tbl_contains(vim.v.argv, "+Man!") then
      vim.opt.laststatus = 0
      vim.opt.showtabline = 0
      vim.opt.cmdheight = 0
    end

    -- Map gd to jump to the man page under the cursor
    vim.keymap.set(
      "n",
      "gd",
      "<C-]>",
      { buffer = true, remap = true, silent = true, desc = "Open man page under cursor" }
    )
  end,
})
