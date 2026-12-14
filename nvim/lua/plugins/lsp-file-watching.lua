-- Neovim advertises `workspace.didChangeWatchedFiles.dynamicRegistration` only
-- on macOS and Windows; on Linux and BSD `vim.lsp.protocol.make_client_capabilities()`
-- leaves it false ("do not advertise didChangeWatchedFiles on Linux or BSD since
-- all the current backends are too limited").
--
-- With the capability off, `vim.lsp._watchfiles` drops every
-- `client/registerCapability` for `workspace/didChangeWatchedFiles` and servers
-- that check the client capability never register at all. Nothing is ever sent
-- for a file that changes on disk outside the editor -- a git checkout, a
-- formatter, a build step, another process -- so the server keeps answering
-- from its cached copy and shows stale data.
--
-- Opting in globally lets every server that wants file watching register it;
-- nvim then watches the workspace and forwards the changes.
return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        ["*"] = {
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
