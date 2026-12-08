return {
  {
    "nvim-treesitter/nvim-treesitter",
    opts = {
      -- rust has no LazyVim lang extra here (rust.lua only wires rust-analyzer),
      -- so nothing pulls the parser in. Without it nvim falls back to legacy
      -- regex syntax, and nvim-diff-render's fallback path is what corrupts
      -- rust diffs in lazygit.
      ensure_installed = { "rust" },
    },
  },
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        rust_analyzer = {
          settings = {
            ["rust-analyzer"] = {
              completion = {
                -- Show the full function/method signature in completion docs
                -- instead of only the name.
                fullFunctionSignatures = { enable = true },
              },
            },
          },
        },
      },
    },
  },
}
