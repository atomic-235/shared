local M = {}

local function read_json(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  if not ok or not lines then
    return nil
  end
  local ok2, data = pcall(vim.json.decode, table.concat(lines, "\n"))
  if not ok2 or type(data) ~= "table" then
    return nil
  end
  return data
end

local function snippet_files(ft)
  local files, seen = {}, {}
  local function add(path)
    path = vim.fs.normalize(path)
    local real = vim.uv.fs_realpath(path) or path
    if not seen[real] and vim.uv.fs_stat(real) then
      seen[real] = true
      table.insert(files, real)
    end
  end
  local config_dir = vim.fn.stdpath("config") .. "/snippets"
  add(config_dir .. "/" .. ft .. ".json")
  for _, path in ipairs(vim.api.nvim_get_runtime_file("snippets/" .. ft .. ".json", true)) do
    if not (ft == "sql" and path:match("friendly.snippets")) then
      add(path)
    end
  end
  for _, path in ipairs(vim.api.nvim_get_runtime_file("snippets/" .. ft .. "/*.json", true)) do
    if not (ft == "sql" and path:match("friendly.snippets")) then
      add(path)
    end
  end
  add(config_dir .. "/all.json")
  return files
end

local function body_text(body)
  if type(body) == "string" then
    return body
  elseif type(body) == "table" then
    return table.concat(body, "\n")
  end
  return ""
end

function M.load_items(ft)
  local items = {}
  for _, file in ipairs(snippet_files(ft)) do
    local data = read_json(file)
    if data then
      for key, snip in pairs(data) do
        if type(snip) == "table" and snip.body ~= nil then
          local prefixes = {}
          if type(snip.prefix) == "table" then
            prefixes = snip.prefix
          elseif snip.prefix ~= nil then
            prefixes = { snip.prefix }
          end
          local body = body_text(snip.body)
          local desc = snip.description or key
          for _, prefix in ipairs(prefixes) do
            local flat_body = body:gsub("\n", " "):gsub("%s+", " ")
            table.insert(items, {
              text = prefix .. " " .. desc .. " " .. flat_body,
              prefix = prefix,
              desc = desc,
              body = body,
              ft = ft,
              preview = { text = body, ft = ft },
            })
          end
        end
      end
    end
  end
  table.sort(items, function(a, b)
    return a.prefix < b.prefix
  end)
  return items
end

function M.open()
  local ft = vim.bo.filetype
  if ft == "" then
    vim.notify("No filetype for snippet picker", vim.log.levels.WARN)
    return
  end
  local items = M.load_items(ft)
  if #items == 0 then
    vim.notify("No snippets for filetype: " .. ft, vim.log.levels.WARN)
    return
  end
  Snacks.picker({
    title = "Snippets (" .. ft .. ")",
    items = items,
    format = function(item)
      return {
        { item.prefix, "Special" },
        { "  " .. item.desc, "Comment" },
      }
    end,
    preview = "preview",
    confirm = function(picker, item)
      picker:close()
      if item then
        vim.schedule(function()
          vim.snippet.expand(item.body)
        end)
      end
    end,
  })
end

return M
