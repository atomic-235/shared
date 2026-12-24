local function patch_netrw_hijack()
  local netrw = require("neo-tree.setup.netrw")
  if netrw._portable_safe_hijack then
    return
  end
  netrw._portable_safe_hijack = true

  local uv = vim.uv or vim.loop
  local nt = require("neo-tree")
  local utils = require("neo-tree.utils")

  -- Upstream neo-tree's netrw hijack restores focus to a window that may have
  -- closed while the directory scan was in flight (for example lazy.nvim's
  -- startup progress window), which raises "Invalid window id" from a scheduled
  -- callback. Keep the upstream behaviour but verify the window first.
  netrw.hijack = function()
    local hijack_behavior = netrw.get_hijack_behavior()
    if hijack_behavior == "disabled" then
      return false
    end

    local dir_bufnr = vim.api.nvim_get_current_buf()
    local path_to_hijack = vim.api.nvim_buf_get_name(dir_bufnr)
    local stats = uv.fs_stat(path_to_hijack)
    if not stats or stats.type ~= "directory" then
      return false
    end

    local function get_position(source_name)
      return utils.get_value(nt.config, source_name .. ".window.position", "left", true)
    end

    local pos = get_position("filesystem")
    local should_open_current = hijack_behavior == "open_current" or pos == "current"
    local dir_window = vim.api.nvim_get_current_win()

    utils.debounce("hijack_netrw_" .. dir_window, function()
      local manager = require("neo-tree.sources.manager")
      local log = require("neo-tree.log")
      if not vim.api.nvim_win_is_valid(dir_window) then
        log.debug("hijack_netrw: dir_window", dir_window, "is no longer valid, skipping")
        return
      end

      local replacement_buffer = vim.fn.bufnr("#")
      local is_currently_neo_tree = false
      if replacement_buffer > 0 and vim.bo[replacement_buffer].filetype == "neo-tree" then
        local position = vim.b[replacement_buffer].neo_tree_position
        if position == "current" then
          replacement_buffer = -1
        else
          is_currently_neo_tree = true
        end
      end
      if not should_open_current and (replacement_buffer == dir_bufnr or replacement_buffer < 1) then
        replacement_buffer = vim.api.nvim_create_buf(true, false)
        log.trace("Created new buffer for netrw hijack", replacement_buffer)
      end
      if replacement_buffer > 0 then
        log.trace("Replacing buffer in netrw hijack", replacement_buffer)
        pcall(vim.api.nvim_win_set_buf, dir_window, replacement_buffer)
      end

      local current_window = vim.api.nvim_get_current_win()
      local should_restore_cursor = current_window ~= dir_window

      local cleanup = vim.schedule_wrap(function()
        log.trace("Deleting buffer in netrw hijack", dir_bufnr)
        pcall(vim.api.nvim_buf_delete, dir_bufnr, { force = true })
        if should_restore_cursor and vim.api.nvim_win_is_valid(current_window) then
          pcall(vim.api.nvim_set_current_win, current_window)
        end
      end)

      local state
      if should_open_current and not is_currently_neo_tree then
        log.debug("hijack_netrw: opening current")
        state = manager.get_state("filesystem", nil, dir_window)
        state.current_position = "current"
      elseif is_currently_neo_tree then
        log.debug("hijack_netrw: opening in existing Neo-tree")
        state = manager.get_state("filesystem")
      else
        log.debug("hijack_netrw: opening default")
        manager.close_all_except("filesystem")
        state = manager.get_state("filesystem")
      end

      require("neo-tree.sources.filesystem")._navigate_internal(state, path_to_hijack, nil, cleanup)
    end, 10, utils.debounce_strategy.CALL_LAST_ONLY)

    return true
  end
end

local function run_lazyvim_config(plugin, opts)
  local ok, spec = pcall(require, "lazyvim.plugins.extras.editor.neo-tree")
  if ok and type(spec) == "table" then
    for _, item in pairs(spec) do
      if type(item) == "table" and type(item.config) == "function" then
        return item.config(plugin, opts)
      end
    end
  end
  require("neo-tree").setup(opts)
end

return {
  "nvim-neo-tree/neo-tree.nvim",
  config = function(plugin, opts)
    patch_netrw_hijack()
    run_lazyvim_config(plugin, opts)
  end,
  opts = {
    filesystem = {
      hijack_netrw_behavior = "open_current", -- opens neo-tree when opening a directory
      use_libuv_file_watcher = true,
      filtered_items = {
        visible = false,
        hide_dotfiles = false,
        hide_gitignored = false,
        hide_by_name = {
          ".git",
          ".DS_Store",
          "__pycache__",
          "__pypackages__",
          ".ruff_cache",
          ".mypy_cache",
          ".pytest_cache",
          ".tox",
          ".venv",
          "venv",
          ".direnv",
          ".airflow",
          ".julia",
        },
        hide_by_pattern = {
          "*.egg-info",
          "*.eggs",
        },
      },
      commands = {
        smart_open = function(state)
          local node = state.tree:get_node()
          if node and node.type == "file" then
            local binary = require("utils.binary")
            if binary.is_binary(node.path) then
              for _, win in ipairs(vim.api.nvim_list_wins()) do
                local wb = vim.api.nvim_win_get_buf(win)
                if vim.bo[wb].filetype ~= "neo-tree" and vim.bo[wb].filetype ~= "neo-tree-popup" then
                  vim.api.nvim_set_current_win(win)
                  break
                end
              end
              vim.schedule(function()
                binary.open_binary(node.path)
              end)
              require("neo-tree.command").execute({ action = "close" })
              return
            end
          end
          state.commands["open"](state)
        end,
      },
    },
    default_component_configs = {
      indent = {
        with_expanders = true,
        expander_collapsed = "",
        expander_expanded = "",
        expander_highlight = "NeoTreeExpander",
      },
      icon = {
        folder_closed = "󰉍",
        folder_open = "󰝰",
        folder_empty = "󰉖",
        default = "",
      },
      git_status = {
        symbols = {
          added = "",
          modified = "",
          deleted = "",
          renamed = "➜",
          untracked = "★",
          ignored = "◌",
          unstaged = "✗",
          staged = "✓",
          conflict = "",
        },
      },
    },
    window = {
      position = "left",
      width = 35,
      mappings = {
        ["<space>"] = "none", -- disable space to avoid conflict with leader
        ["<cr>"] = "smart_open",
        ["gx"] = function(state)
          require("lazy.util").open(state.tree:get_node().path, { system = true })
        end,
      },
    },
    event_handlers = {
      {
        event = "file_opened",
        handler = function()
          require("neo-tree.command").execute({ action = "close" })
        end,
      },
      {
        event = "neo_tree_buffer_enter",
        handler = function()
          vim.opt_local.relativenumber = true
        end,
      },
    },
  },
}
