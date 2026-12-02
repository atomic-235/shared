-- Inline AI completion via any OpenAI-compatible chat endpoint.
--
-- The endpoint and key come from OPENAI_BASE_URL / OPENAI_API_KEY (see
-- config/minuet.lua): the shell exports the phantom values globally, portable
-- sets real ones in local.nix, and with either missing the plugin never loads.
--
-- The phantom is swapped for the real key by the nono proxy, which only
-- happens if the request goes through it. The proxy vars are deliberately not
-- exported into the whole shell (they would MITM every tool), so minuet's curl
-- is pointed at the proxy explicitly.
--
-- Venice has no FIM endpoint (/v1/completions and /v1/fim/completions both
-- 404), so this uses the chat provider with minuet's completion-tuned prompt.
-- The two Venice body parameters are load-bearing and only sent to Venice:
--   * reasoning.enabled = false -> deepseek defaults to effort "high", which
--     burns the whole max_tokens budget on thinking and returns empty content
--   * include_venice_system_prompt = false -> otherwise ~1700 prompt tokens
--     of Venice boilerplate ride along on every keystroke request
local minuet = require("config.minuet")

local optional = {
  max_tokens = 128,
  temperature = 0.2,
}
if minuet.is_venice then
  optional.reasoning = { enabled = false }
  optional.venice_parameters = { include_venice_system_prompt = false }
  -- Venice supports structured responses. The model puts the code it wants
  -- inserted into `completion`; anything else it wants to say has no field to
  -- go in, so "The cursor is inside ..." style prose cannot leak into the
  -- buffer. Requires stream = false: a JSON object cannot be parsed from
  -- partial deltas.
  optional.response_format = {
    type = "json_schema",
    json_schema = {
      name = "completion",
      strict = true,
      schema = {
        type = "object",
        properties = {
          kind = {
            type = "string",
            enum = { "code", "none" },
            description = "code when text should be inserted at <cursorPosition>, none when the code there is already complete or no insertion helps.",
          },
          completion = {
            type = "string",
            description = "Code inserted at <cursorPosition>. Must be empty when kind is none. Never explanations or comments that describe the code.",
          },
        },
        required = { "kind", "completion" },
        additionalProperties = false,
      },
    },
  }
end

-- nono's CA bundle only exists on machines that run the credential proxy.
local curl_extra_args = {}
if vim.uv.fs_stat("/var/lib/nono/bundle.crt") then
  curl_extra_args = { "--proxy", "http://127.0.0.1:20174", "--cacert", "/var/lib/nono/bundle.crt" }
end

return {
  "milanglacier/minuet-ai.nvim",
  event = "InsertEnter",
  enabled = minuet.enabled(),
  config = function()
    require("minuet").setup({
      provider = "openai_compatible",
      request_timeout = 3,
      -- one request per 700ms at most, fired 250ms after you stop typing
      throttle = 700,
      debounce = 250,
      n_completions = 1,
      context_window = 8000,
      curl_extra_args = curl_extra_args,
      provider_options = {
        openai_compatible = {
          -- name of the env var, not the key. Phantom under with-nono.
          api_key = minuet.key_env,
          end_point = minuet.end_point,
          model = minuet.model,
          name = minuet.is_venice and "Venice" or "OpenAI",
          stream = not minuet.is_venice,
          optional = optional,
        },
      },
      -- Menu mode: minuet items come through blink on <A-y>, never
      -- automatically. Ghost text (<A-]>) stays available for the other path.
      blink = { enable_auto_complete = false },

      -- Manual only: at ~0.9s per suggestion, auto-triggering ghosts text that
      -- is already stale by the time it renders. Add filetypes here to enable.
      virtualtext = {
        auto_trigger_ft = {},
        keymap = {
          accept = "<A-A>",
          accept_line = "<A-a>",
          accept_n_lines = "<A-z>",
          prev = "<A-[>",
          next = "<A-]>", -- also manually invokes completion
          dismiss = "<A-e>",
        },
      },
    })
    -- Venice answers through response_format/json_schema, so the text minuet
    -- would insert is the raw JSON object. Extract only its `completion`
    -- field; fall back to the raw text when the body is not the schema
    -- (other providers, or a model that ignored it).
    if minuet.is_venice then
      local base = require("minuet.backends.openai_base")
      base.openai_get_text_fn_no_stream = function(json)
        local text = json.choices[1].message.content
        if type(text) ~= "string" then
          return text
        end
        local ok, decoded = pcall(vim.json.decode, text)
        if ok and type(decoded) == "table" and type(decoded.completion) == "string" then
          if decoded.kind == "none" then
            return ""
          end
          return decoded.completion
        end
        return text
      end
    end
  end,
}
