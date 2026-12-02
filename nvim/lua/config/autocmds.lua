-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")

vim.api.nvim_create_autocmd("FileType", {
  pattern = "netrw",
  callback = function()
    vim.opt_local.number = false
    vim.opt_local.relativenumber = false
    vim.opt_local.signcolumn = "no"
    vim.opt_local.cursorline = false
    vim.opt_local.list = false
    vim.opt_local.wrap = false
  end,
})

-- Replace LazyVim's lazyvim_wrap_spell: keep spell checking for text filetypes
-- but drop the wrap=true part so manual wrap toggles survive `:e` (FileType
-- autocmds re-fire on `:e`, which was resetting wrap). Global nowrap default
-- from LazyVim applies; per-buffer toggles now persist.
vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("wrap_spell_noset", { clear = true }),
  pattern = { "text", "plaintex", "typst", "gitcommit", "markdown" },
  callback = function(args)
    -- floating docs (LSP hover rendered as markdown) are not prose
    if vim.bo[args.buf].buftype ~= "" then
      return
    end
    vim.opt_local.spell = true
  end,
})

-- Wrap prose in markdown; render-markdown.nvim's pipe_table.wrap keeps
-- tables aligned via virtual lines
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("markdown_wrap", { clear = true }),
  pattern = "markdown",
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
    vim.opt_local.breakindent = true
  end,
})

-- LSP hover/signature docs open in a noice float (filetype "noice",
-- buftype "nofile"). Noice only syntax-highlights the markdown, leaving markers
-- like "###" visible. Switch the buffer to the markdown filetype once noice has
-- filled it in so render-markdown.nvim renders it (headings, code blocks, ...).
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("noice_markdown_docs", { clear = true }),
  pattern = "noice",
  callback = function(args)
    if vim.bo[args.buf].buftype ~= "nofile" then
      return
    end
    vim.defer_fn(function()
      if vim.api.nvim_buf_is_valid(args.buf) and vim.bo[args.buf].filetype == "noice" then
        vim.bo[args.buf].filetype = "markdown"
      end
    end, 10)
  end,
})

-- Disable auto-pairs during macro recording
vim.api.nvim_create_autocmd("RecordingEnter", {
  callback = function()
    vim.b.minipairs_disable = true
  end,
})

vim.api.nvim_create_autocmd("RecordingLeave", {
  callback = function()
    vim.b.minipairs_disable = false
  end,
})

-- @comment.documentation is not linked by tokyonight; define it so %*!
-- docstring blocks read as documentation (muted, like Comment, but bold).
vim.api.nvim_set_hl(0, "@comment.documentation", { fg = "#636da6", italic = true, bold = true })

-- Force LSP document resync on :e reload for YAML files.-- yaml-language-server caches parsed documents by version (YamlDocuments
-- class in yaml-documents.ts). Version only bumps on textDocument/didChange.
-- On :e reload, TextChanged does not fire, so the server keeps stale symbols.
-- Firing TextChanged manually makes neovim's LSP client detect the content
-- change and send didChange, invalidating the server's cache.
vim.api.nvim_create_autocmd("BufReadPost", {
  group = vim.api.nvim_create_augroup("yaml_lsp_resync", { clear = true }),
  pattern = { "*.yaml", "*.yml" },
  callback = function()
    vim.schedule(function()
      if #vim.lsp.get_clients({ bufnr = 0 }) > 0 then
        vim.cmd("doautocmd TextChanged")
      end
    end)
  end,
})

-- vim.snippet keeps a session pointing at an extmark that another plugin, an
-- undo, or a buffer switch may have already cleared. Its CursorMovedI handler
-- then dies with `snippet.lua:get_range: attempt to index a nil value`
-- (neovim#27927, neovim#29525). Nothing in the config can patch that handler,
-- but ending the session where stale ones come from stops it from firing.
vim.api.nvim_create_autocmd({ "InsertLeave", "BufLeave" }, {
  group = vim.api.nvim_create_augroup("snippet_session_guard", { clear = true }),
  callback = function()
    pcall(vim.snippet.stop)
  end,
})

-- markdown-oxide: the server's `jump` command accepts natural-language dates
-- ("next monday", "+7", "two days ago", "prev"). lspconfig only exposes
-- :LspToday/:LspTomorrow/:LspYesterday, so add :Daily for the rest.
--
-- Declared here rather than in the plugin spec because lazy keeps only one
-- `init` per plugin and drops later specs' init for nvim-lspconfig.
vim.api.nvim_create_user_command("Daily", function(opts)
  local client = vim.lsp.get_clients({ bufnr = 0, name = "markdown_oxide" })[1]
  if not client then
    vim.notify("markdown_oxide is not attached to this buffer", vim.log.levels.WARN)
    return
  end
  local input = opts.args ~= "" and opts.args or "today"
  client:exec_cmd({ command = "jump", arguments = { input } }, { bufnr = 0 })
end, {
  desc = "Open daily note (natural language: next monday, +7, prev)",
  nargs = "*",
  complete = function()
    return { "today", "tomorrow", "yesterday", "prev", "next", "next monday", "+7", "-3" }
  end,
})

-- nvim-ai-complete: the plugin installs no keymaps; bind the same keys the
-- minuet setup used.
if pcall(require, "nvim-ai-complete") then
  require("nvim-ai-complete").setup({
    keymaps = {
      trigger = "<S-Tab>",
      accept = "<A-A>",
      next = "<A-]>",
      dismiss = "<A-e>",
    },
  })
end
