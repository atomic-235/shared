-- Markdown Oxide: PKM-oriented markdown LSP (Obsidian-compatible). Provides
-- wiki-link completion/navigation, backlinks, diagnostics and daily notes.
--
-- Runs next to marksman; both attach to markdown buffers. The :Daily command
-- for natural-language daily notes lives in lua/config/autocmds.lua.
return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        markdown_oxide = {
          -- The server asks for dynamicRegistration so it is notified about
          -- files created/changed outside the editor.
          capabilities = {
            workspace = {
              didChangeWatchedFiles = { dynamicRegistration = true },
            },
          },
        },
      },
    },
  },
}
