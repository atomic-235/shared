-- Use Nix-provided LSPs instead of Mason on NixOS
return {
  -- Disable Mason
  { "mason-org/mason.nvim", enabled = false },
  { "mason-org/mason-lspconfig.nvim", enabled = false },
  -- Disable mason-nvim-dap; debugpy is provided by Nix (pkgs.debugpy)
  { "jay-babu/mason-nvim-dap.nvim", enabled = false },

  -- Remove mason deps from nvim-lspconfig so it loads without them
  {
    "neovim/nvim-lspconfig",
    dependencies = {},
    opts = {
      servers = {
        basedpyright = {
          mason = false,
          cmd = { "basedpyright-langserver", "--stdio" },
        },
        lua_ls = {
          mason = false,
          cmd = { "lua-language-server" },
        },
        ruff = {
          mason = false,
          cmd = { "ruff", "server" },
        },
        nixd = {
          mason = false,
          cmd = { "nixd" },
          settings = {
            nixd = {
              nixpkgs = {
                expr = "import <nixpkgs> { }",
              },
              formatting = {
                command = { "nixfmt" },
              },
              options = {
                nixos = {
                  expr = "(builtins.getFlake (toString ./nix)).nixosConfigurations.default.options",
                },
                home_manager = {
                  expr = "(builtins.getFlake (toString ./nix)).nixosConfigurations.default.options.home-manager.users.type.getSubOptions []",
                },
              },
            },
          },
        },
        yamlls = {
          mason = false,
          cmd = { "yaml-language-server", "--stdio" },
        },
        gopls = {
          mason = false,
          cmd = { "gopls" },
        },
        cypher_ls = {
          mason = false,
          cmd = { "cypher-language-server", "--stdio" },
        },
        svelte = {
          mason = false,
          cmd = { "svelteserver", "--stdio" },
        },
        vtsls = {
          mason = false,
          cmd = { "vtsls", "--stdio" },
        },
        markdown_oxide = {
          mason = false,
          cmd = { "markdown-oxide" },
        },
      },
    },
  },

  -- Configure formatters to use system binaries
  {
    "stevearc/conform.nvim",
    opts = {
      formatters = {
        shfmt = {
          command = "shfmt",
        },
        stylua = {
          command = "stylua",
        },
        prettier = {
          command = "prettier",
          prepend_args = { "--ignore-path", "/dev/null" },
        },
        nixfmt = {
          command = "nixfmt",
        },
      },
      formatters_by_ft = {
        nix = { "nixfmt" },
        json = { "prettier" },
        jsonc = { "prettier" },
        javascript = { "prettier" },
        javascriptreact = { "prettier" },
        typescript = { "prettier" },
        typescriptreact = { "prettier" },
        markdown = { "prettier" },
        yaml = { "prettier" },
      },
    },
  },
}
