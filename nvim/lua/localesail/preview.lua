-- 行内预览：conceal 隐藏 key 原文 + overlay 中文（中文比 key 宽时覆盖后续字符，不影响编辑）
local config = require("localesail.config")
local locale = require("localesail.locale")
local scanner = require("localesail.scanner")

local M = {}

local ns = vim.api.nvim_create_namespace("localesail_preview")

-- nil = 跟随 config.preview；toggle 后为显式开关
local enabled = nil

-- win -> 原始 conceallevel/concealcursor
local saved_conceal = {}

function M.is_enabled()
  if enabled == nil then
    return config.preview
  end
  return enabled
end

function M.toggle()
  enabled = not M.is_enabled()
  return enabled
end

local MAX_PREVIEW_CHARS = 20

local function display_value(value)
  local text = value:gsub("[\r\n]+", " ")
  if vim.fn.strchars(text) > MAX_PREVIEW_CHARS then
    text = vim.fn.strcharpart(text, 0, MAX_PREVIEW_CHARS) .. "…"
  end
  return text
end

function M.attach_win(win)
  if saved_conceal[win] then
    return
  end
  saved_conceal[win] = { vim.wo[win].conceallevel, vim.wo[win].concealcursor }
  vim.wo[win].conceallevel = 2
  vim.wo[win].concealcursor = "nvic"
end

function M.detach_win(win)
  local saved = saved_conceal[win]
  if not saved then
    return
  end
  if vim.api.nvim_win_is_valid(win) then
    vim.wo[win].conceallevel = saved[1]
    vim.wo[win].concealcursor = saved[2]
  end
  saved_conceal[win] = nil
end

function M.forget_win(win)
  saved_conceal[win] = nil
end

function M.clear(win)
  win = win or vim.api.nvim_get_current_win()
  if not vim.api.nvim_win_is_valid(win) then
    return
  end
  vim.api.nvim_buf_clear_namespace(vim.api.nvim_win_get_buf(win), ns, 0, -1)
end

function M.render(win)
  win = win or vim.api.nvim_get_current_win()
  if not vim.api.nvim_win_is_valid(win) then
    return
  end
  local bufnr = vim.api.nvim_win_get_buf(win)
  vim.api.nvim_buf_clear_namespace(bufnr, ns, 0, -1)
  if not M.is_enabled() then
    return
  end

  local data = scanner.scan(bufnr)
  if #data.keys == 0 then
    return
  end
  local cursor = vim.api.nvim_win_get_cursor(win)
  local cursor_key = scanner.key_at(bufnr, cursor[1] - 1, cursor[2])

  for _, info in ipairs(data.keys) do
    -- 光标所在 key 还原原文，方便直接编辑
    local focused = cursor_key and cursor_key.row == info.row and cursor_key.col_start == info.col_start
    if not focused then
      local resolved = locale.resolve(bufnr, info, config.preview_locale)
      local text, hl
      if resolved then
        if resolved.value ~= "" then
          text, hl = display_value(resolved.value), "LocalesailPreview"
        end
      elseif info.scope then
        -- 无 scope 的裸 t(...) 可能不是 i18n 调用，解析失败时静默跳过
        text, hl = "未找到翻译", "LocalesailPreviewMissing"
      end
      if text then
        vim.api.nvim_buf_set_extmark(bufnr, ns, info.row, info.col_start, {
          end_row = info.row,
          end_col = info.col_end,
          conceal = "",
        })
        -- inline：把后续文本推开而不是覆盖，中文再长也不会盖掉 key 后面的代码
        vim.api.nvim_buf_set_extmark(bufnr, ns, info.row, info.col_start, {
          virt_text = { { text, hl } },
          virt_text_pos = "inline",
        })
      end
    end
  end
end

return M
