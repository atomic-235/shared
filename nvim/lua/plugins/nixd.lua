local function read_file(path)
  local fh = io.open(path, "r")
  if not fh then
    return nil
  end
  local contents = fh:read("*a")
  fh:close()
  return contents
end

-- nixd's workspace root is the flake directory (nearest flake.nix or .git).
-- Derive the flake reference from it so every project flake gets its own
-- nixpkgs, NixOS options, and home-manager options instead of dotfiles paths.
local function nixd_settings(root_dir)
  local settings = {
    formatting = { command = { "nixfmt" } },
  }
  local flake_nix = root_dir and (vim.fs.normalize(root_dir) .. "/flake.nix")
  local flake_src = flake_nix and read_file(flake_nix)
  if not flake_src then
    settings.nixpkgs = { expr = "import <nixpkgs> { }" }
    return { nixd = settings }
  end

  local flake_dir = vim.fs.normalize(root_dir)
  local git_root = vim.fs.root(flake_dir, ".git")
  local flake_ref
  if git_root then
    git_root = vim.fs.normalize(git_root)
    if git_root == flake_dir then
      flake_ref = "git+file://" .. git_root
    else
      local rel = flake_dir:sub(#git_root + 2)
      flake_ref = ("git+file://%s?dir=%s"):format(git_root, rel)
    end
  else
    flake_ref = "path:" .. flake_dir
  end

  local flake = ("(builtins.getFlake %s)"):format(string.format("%q", flake_ref))
  settings.nixpkgs = {
    expr = ("import (let f = %s; in f.inputs.nixpkgs or <nixpkgs>) { }"):format(flake),
  }

  local options = {}
  if flake_src:find("nixosConfigurations", 1, true) then
    options.nixos = {
      expr = ("let f = %s; c = f.nixosConfigurations or {}; in if c == {} then {} else (builtins.head (builtins.attrValues c)).options"):format(
        flake
      ),
    }
    if flake_src:find("home-manager", 1, true) or flake_src:find("homeConfigurations", 1, true) then
      options.home_manager = {
        expr = ("let f = %s; h = f.homeConfigurations or {}; n = f.nixosConfigurations or {}; in if h != {} then (builtins.head (builtins.attrValues h)).options else if n == {} then {} else let hm = (builtins.head (builtins.attrValues n)).options.home-manager or null; in if hm == null then {} else hm.users.type.getSubOptions []"):format(
          flake
        ),
      }
    end
  elseif flake_src:find("homeConfigurations", 1, true) then
    options.home_manager = {
      expr = ("let f = %s; h = f.homeConfigurations or {}; in if h == {} then {} else (builtins.head (builtins.attrValues h)).options"):format(
        flake
      ),
    }
  end
  if next(options) then
    settings.options = options
  end

  return { nixd = settings }
end

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        nixd = {
          mason = false,
          cmd = { "nixd" },
          settings = {},
          before_init = function(params, config)
            local root_dir = config.root_dir
            if not root_dir and type(params.rootUri) == "string" then
              root_dir = vim.uri_to_fname(params.rootUri)
            end
            config.settings.nixd = nixd_settings(root_dir).nixd
          end,
        },
        nil_ls = {
          mason = false,
          enabled = vim.fn.executable("nil") == 1,
          cmd = { "nil" },
          settings = {
            ["nil"] = { nix = { flake = { autoArchive = false, autoEvalInputs = false } } },
          },
          -- nixd owns diagnostics/completion; nil only fills hover gaps (locals/params/types).
          handlers = { ["textDocument/publishDiagnostics"] = function() end },
          on_init = function(client)
            local caps = client.server_capabilities
            client.server_capabilities = {
              hoverProvider = caps.hoverProvider,
              textDocumentSync = caps.textDocumentSync,
              positionEncoding = caps.positionEncoding,
            }
          end,
        },
      },
    },
  },
}
