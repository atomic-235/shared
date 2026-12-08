-- mini.pairs auto-closes "'", which fights Rust lifetimes ('a). Insert a plain
-- quote in rust buffers; buffer-local, so other filetypes keep the pair.
vim.keymap.set("i", "'", "'", { buffer = true })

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

-- A cargo workspace builds into the workspace target dir, not a per-crate one,
-- so ask cargo where artifacts go instead of assuming <cwd>/target.
local function target_debug_dir()
  local cwd = vim.fn.getcwd()
  local ok, obj = pcall(function()
    return vim.system({ "cargo", "metadata", "--no-deps", "--format-version", "1" }, { cwd = cwd, text = true }):wait()
  end)
  if ok and obj.code == 0 and obj.stdout ~= nil then
    local decoded_ok, metadata = pcall(vim.json.decode, obj.stdout)
    if decoded_ok and type(metadata) == "table" and metadata.target_directory then
      return metadata.target_directory .. "/debug/"
    end
  end
  return cwd .. "/target/debug/"
end

local function prompt_program()
  return vim.fn.input("Path to executable: ", target_debug_dir(), "file")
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
