-- Rust debugging: LLDB's own DAP adapter. Mason is disabled in this config, so
-- the binary comes from pkgs.lldb (Nix) and is not on PATH until that package
-- is installed. Registering the adapter anyway makes nvim-dap die with ENOENT,
-- so resolve the executable first and warn when it is missing.
local ok, dap = pcall(require, "dap")
if not ok then
  return
end

local adapter = vim.fn.exepath("lldb-dap")
if adapter == "" then
  if not vim.g.rust_dap_lldb_missing then
    vim.g.rust_dap_lldb_missing = true
    vim.notify("lldb-dap is not on PATH — install pkgs.lldb to debug Rust", vim.log.levels.WARN)
  end
  return
end

dap.adapters.lldb = {
  type = "executable",
  command = adapter,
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
