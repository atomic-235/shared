return {
  "saghen/blink.cmp",
  opts = function(_, opts)
    opts.keymap = opts.keymap or {}
    opts.keymap["<CR>"] = { "accept", "fallback" }
    opts.keymap["<Tab>"] = { "snippet_forward", "fallback" }

    opts.sources = opts.sources or {}
    -- opts_extend does not append across separate specs, so spell out
    -- LazyVim's default list.
    opts.sources.default = { "lsp", "path", "snippets", "buffer" }

    -- LSP signature help (parameter hints inside call parens). Pure LSP.
    opts.signature = opts.signature or {}
    opts.signature.enabled = true

    -- Inline completion is manual-only, so there is nothing to prefetch on
    -- InsertEnter.
    opts.completion = opts.completion or {}
    opts.completion.trigger = opts.completion.trigger or {}
    opts.completion.trigger.prefetch_on_insert = false
  end,
}
