-- yaml-language-server does not hot-reload YAML schema files (upstream
-- vscode-yaml#639: JSON schemas reload, YAML schemas do not). Saving the
-- schema therefore leaves validation and hover serving the old contract.
--
-- Workaround: restart the client after a schema write. `:lsp restart` reattaches
-- to all previously attached buffers, so open data buffers pick up the new
-- schema immediately. Debounced, because saving several files at once would
-- otherwise queue several restarts.
--
-- A restart only covers writes made from inside the editor. For changes that
-- happen on disk elsewhere -- a git checkout, a build step, another process --
-- the client has to be told, and yaml-language-server never asks to be told: it
-- installs a `workspace/didChangeWatchedFiles` handler
-- (languageHandlers.watchedFilesHandler) but never sends the matching
-- `client/registerCapability`, so neovim starts no watcher for it. Register one
-- on the server's behalf; the handler resets the schema cache for each changed
-- URI and re-validates every open document.
return {
  {
    "neovim/nvim-lspconfig",
    init = function()
      local pending = false

      vim.api.nvim_create_autocmd("BufWritePost", {
        pattern = { "schema.yaml", "schema.yml", "schema.json" },
        callback = function()
          if pending then
            return
          end
          if #vim.lsp.get_clients({ name = "yamlls" }) == 0 then
            return
          end

          pending = true
          vim.defer_fn(function()
            pending = false
            if #vim.lsp.get_clients({ name = "yamlls" }) > 0 then
              vim.cmd("silent! lsp restart yamlls")
            end
          end, 300)
        end,
      })

      -- Client ids are unique per client instance, so a restart needs a fresh
      -- registration; drop ids of clients that are already gone to keep the
      -- table from growing across a long session.
      local watched = {}

      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(args)
          local client = vim.lsp.get_client_by_id(args.data.client_id)
          if not client or client.name ~= "yamlls" then
            return
          end

          for id in pairs(watched) do
            if not vim.lsp.get_client_by_id(id) then
              watched[id] = nil
            end
          end
          if watched[client.id] then
            return
          end
          watched[client.id] = true

          -- Private module; skip rather than error if a future neovim moves it.
          local watchfiles = vim.lsp._watchfiles
          if not watchfiles then
            return
          end

          watchfiles.register({
            id = "yaml-schema-watch",
            method = "workspace/didChangeWatchedFiles",
            registerOptions = {
              watchers = {
                { globPattern = "**/*.json" },
                { globPattern = "**/*.yaml" },
                { globPattern = "**/*.yml" },
              },
            },
          }, client.id)
        end,
      })
    end,
  },
}
