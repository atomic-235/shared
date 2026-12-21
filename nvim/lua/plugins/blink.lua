-- <CR> accepts a pending inline suggestion; returning false lets blink's own
-- <CR> commands (menu accept, then fallback) run as before.
local function ai_accept()
  local ai = require("nvim-ai-complete")
  if not ai.visible() then
    return false
  end
  -- blink's keymap callbacks run inside an <expr> mapping, where a direct
  -- buffer edit raises E565, so accept on the next tick.
  vim.schedule(ai.accept)
  return true
end

return {
  "saghen/blink.cmp",
  opts = function(_, opts)
    opts.keymap = opts.keymap or {}
    opts.keymap["<CR>"] = { ai_accept, "accept", "fallback" }
    opts.keymap["<Tab>"] = { "snippet_forward", "fallback" }

    opts.sources = opts.sources or {}
    -- opts_extend does not append across separate specs, so spell out
    -- LazyVim's default list.
    opts.sources.default = { "lsp", "path", "snippets", "buffer" }

    -- Use custom lowercase SQL snippets (nvim/snippets/sql.json); skip
    -- friendly-snippets' uppercase SQL file.
    opts.sources.providers = opts.sources.providers or {}
    opts.sources.providers.snippets = opts.sources.providers.snippets or {}
    opts.sources.providers.snippets.opts = opts.sources.providers.snippets.opts or {}
    opts.sources.providers.snippets.opts.filter_snippets = function(ft, file)
      if ft == "sql" and string.match(file, "friendly.snippets") then
        return false
      end
      return true
    end

    -- blink's sources are a fallback chain, not a union: lsp/path fall back to
    -- buffer, so whenever rust-analyzer returns anything, words already in the
    -- buffer are never queried. Drop those fallbacks; buffer is already a
    -- top-level default source, so both are offered together.
    opts.sources.providers = opts.sources.providers or {}
    opts.sources.providers.lsp = { fallbacks = {} }
    opts.sources.providers.path = { fallbacks = {} }

    -- LSP signature help is rendered by noice (see noice.lua), which opens it
    -- above the cursor. blink's own window would be a second popup on top of
    -- the completion menu.
    opts.signature = opts.signature or {}
    opts.signature.enabled = false

    -- Inline completion is manual-only, so there is nothing to prefetch on
    -- InsertEnter.
    opts.completion = opts.completion or {}
    opts.completion.trigger = opts.completion.trigger or {}
    opts.completion.trigger.prefetch_on_insert = false
  end,
}
