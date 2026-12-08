-- 多语种浮窗：K 手动触发 + CursorHold 光标悬停自动触发
local locale = require("localesail.locale")

local M = {}

local last_sig = nil
local last_win = nil

local function one_line(value)
  return (value:gsub("[\r\n]+", " "))
end

function M.close()
  if last_win and vim.api.nvim_win_is_valid(last_win) then
    vim.api.nvim_win_close(last_win, true)
  end
  last_sig, last_win = nil, nil
end

function M.show(bufnr, info)
  local results = locale.resolve_all(bufnr, info)
  if #results == 0 then
    return false
  end

  -- 无 scope 且所有语种都查不到：多半不是 i18n 调用，不弹窗
  local any = false
  for _, item in ipairs(results) do
    if item.result then
      any = true
      break
    end
  end
  if not any and not info.scope then
    return false
  end

  -- CursorHold/鼠标移动与 K 可能先后触发，同一 key 只保留一个浮窗
  local sig = table.concat({ bufnr, info.row, info.col_start }, ":")
  if sig == last_sig and last_win and vim.api.nvim_win_is_valid(last_win) then
    return true
  end
  M.close()

  local full = info.key
  if info.scope and info.key:sub(1, #info.scope + 1) ~= info.scope .. "." then
    full = info.scope .. "." .. info.key
  end

  local lines = { "`" .. full .. "`", "" }
  for _, item in ipairs(results) do
    local display
    if item.result then
      display = item.result.value ~= "" and one_line(item.result.value) or "（空）"
    else
      display = "未翻译"
    end
    lines[#lines + 1] = "- `" .. item.locale .. "` " .. display
  end

  local ok, _, win = pcall(vim.lsp.util.open_floating_preview, lines, "markdown", {
    border = "rounded",
    focusable = false,
    close_events = { "CursorMoved", "CursorMovedI", "InsertEnter", "BufLeave", "BufHidden" },
    max_width = 100,
    wrap = true,
  })
  if ok then
    last_sig, last_win = sig, win
  end
  return ok
end

return M
