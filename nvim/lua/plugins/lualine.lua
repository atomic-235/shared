return {
  "nvim-lualine/lualine.nvim",
  opts = function(_, opts)
    opts.options = opts.options or {}
    opts.options.section_separators = { left = "", right = "" }
    opts.options.component_separators = { left = "", right = "" }

    -- Remove clock from statusline
    opts.sections = opts.sections or {}
    opts.sections.lualine_z = {}

    -- nvim-ai-complete spinner: "⠙ AI" while an inline completion request is in
    -- flight, nothing when idle. The client sets `busy` from request to done,
    -- so the indicator covers the whole wait, not just streamed partials.
    local uv = vim.uv or vim.loop
    local frames = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
    local function ai()
      local ok, mod = pcall(require, "nvim-ai-complete")
      if not ok or type(mod.busy) ~= "function" or not mod.busy() then
        return ""
      end
      return frames[math.floor(uv.now() / 100) % #frames + 1] .. " AI"
    end

    opts.sections.lualine_x = opts.sections.lualine_x or {}
    table.insert(opts.sections.lualine_x, 1, ai)

    -- Refresh on demand instead of lowering the global refresh interval: lualine
    -- re-evaluates every component (diagnostics, git, ...) on each tick, so the
    -- 100ms timer only runs while a request is actually in flight.
    local timer
    local group = vim.api.nvim_create_augroup("nvim_ai_complete_statusline", { clear = true })
    local function refresh()
      pcall(function()
        require("lualine").refresh({ force = true })
      end)
    end
    vim.api.nvim_create_autocmd("User", {
      group = group,
      pattern = "NvimAiCompleteBusy",
      callback = function()
        if not timer then
          timer = uv.new_timer()
        end
        timer:start(0, 100, vim.schedule_wrap(refresh))
      end,
    })
    vim.api.nvim_create_autocmd("User", {
      group = group,
      pattern = "NvimAiCompleteIdle",
      callback = function()
        if timer then
          timer:stop()
        end
        refresh()
      end,
    })
  end,
}
