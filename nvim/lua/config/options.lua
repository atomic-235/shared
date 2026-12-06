-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here
vim.opt.relativenumber = true
vim.opt.exrc = true
vim.opt.synmaxcol = 500
vim.opt.showtabline = 0

-- Use basedpyright instead of pyright for Python LSP
vim.g.lazyvim_python_lsp = "basedpyright"

-- Enable inlay hints globally by default
vim.g.lazyvim_inlay_hints = true

-- netrw (used when opening directories like `nvim .`)
vim.g.netrw_banner = 0
vim.g.netrw_liststyle = 0    -- thin view (cleaner than netrw's tree)
vim.g.netrw_browse_split = 4 -- open files in previous window
vim.g.netrw_altv = 1         -- open splits to the right
vim.g.netrw_winsize = 25

-- Clipboard provider: detect environment (WSL, Wayland, tmux)
if vim.fn.executable("clip.exe") == 1 then
  vim.g.clipboard = {
    name = 'WSL',
    copy = { ['+'] = 'clip.exe', ['*'] = 'clip.exe' },
    paste = { ['+'] = 'powershell.exe -noprofile -command Get-Clipboard', ['*'] = 'powershell.exe -noprofile -command Get-Clipboard' },
    cache_enabled = 0,
  }
elseif vim.fn.executable("wl-copy") == 1 and vim.env.WAYLAND_DISPLAY then
  vim.g.clipboard = {
    name = 'wl-clipboard',
    copy = { ['+'] = 'wl-copy', ['*'] = 'wl-copy' },
    paste = { ['+'] = 'wl-paste --no-newline', ['*'] = 'wl-paste --no-newline' },
    cache_enabled = 0,
  }
elseif vim.env.TMUX then
  vim.g.clipboard = {
    name = 'tmux',
    copy = { ['+'] = 'tmux load-buffer -', ['*'] = 'tmux load-buffer -' },
    paste = { ['+'] = 'tmux save-buffer -', ['*'] = 'tmux save-buffer -' },
    cache_enabled = 0,
  }
end

-- Sync system clipboard
vim.opt.clipboard = "unnamedplus"

-- NixOS: point sqlite.lua to the system-profile libsqlite3.so
-- (nix doesn't put libs in /usr/lib, so the plugin can't find it via standard paths)
local sqlite_lib = vim.env.LIBSQLITE or "/run/current-system/sw/lib/libsqlite3.so"
if vim.uv.fs_stat(sqlite_lib) then
  vim.g.sqlite_clib_path = sqlite_lib
end

-- Nix dev shells (direnv `use flake` -> nix print-dev-env) set $SHELL to
-- nixpkgs' non-interactive bash: no readline, no programmable completion.
-- :terminal then dies with "shopt: progcomp: invalid shell option name",
-- "set: vi: invalid option name", "complete: command not found".
-- Point 'shell' at an interactive bash when $SHELL can't do progcomp.
local function has_progcomp(shell)
  return vim.fn.executable(shell) == 1 and vim.system({ shell, "-c", "shopt -s progcomp" }):wait().code == 0
end

if vim.env.SHELL and not has_progcomp(vim.env.SHELL) then
  for _, candidate in ipairs({ "/run/current-system/sw/bin/bash", "/bin/bash" }) do
    if has_progcomp(candidate) then
      vim.opt.shell = candidate
      break
    end
  end
end

-- tree-sitter compiles parsers with `cc` from PATH, but ~/.local/bin/cc is an
-- rclone crypt helper, not a compiler. Point the build at gcc unless CC is
-- already set, otherwise every parser install fails on that binary.
if vim.env.CC == nil and vim.fn.executable("gcc") == 1 then
  vim.env.CC = "gcc"
end


