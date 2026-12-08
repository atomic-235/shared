-- Rust debugging: LLDB's own DAP adapter. Mason is disabled in this config, so
-- the `lldb-dap` binary comes from pkgs.lldb (Nix). LazyVim's dap core extra
-- already provides the <leader>db / <leader>dc keys.
local ok, dap = pcall(require, "dap")
if not ok then
  return
end

dap.adapters.lldb = {
  type = "executable",
  command = "lldb-dap",
  name = "lldb",
}

local function prompt_program()
  return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/target/debug/", "file")
end

dap.configurations.rust = {
  {
    name = "Launch executable",
    type = "lldb",
    request = "launch",
    program = prompt_program,
    cwd = "${workspaceFolder}",
    stopOnEntry = false,
  },
  {
    name = "Launch executable with arguments",
    type = "lldb",
    request = "launch",
    program = prompt_program,
    args = function()
      return vim.split(vim.fn.input("Arguments: "), " ", { trimempty = true })
    end,
    cwd = "${workspaceFolder}",
    stopOnEntry = false,
  },
}

if vim.fn.executable("lldb-dap") == 0 and not vim.g.rust_dap_lldb_missing then
  vim.g.rust_dap_lldb_missing = true
  vim.notify("lldb-dap is not on PATH — install pkgs.lldb to debug Rust", vim.log.levels.WARN)
end
