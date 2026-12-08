-- gd：光标在 i18n key 上时跳转中文语言包定义，否则交给原 gd 映射
local config = require("localesail.config")
local locale = require("localesail.locale")
local scanner = require("localesail.scanner")

local M = {}

-- 返回 true 表示光标在 i18n key 上（已处理或已提示）
function M.goto_key(bufnr)
  local info = scanner.key_at_cursor(bufnr)
  if not info then
    return false
  end
  local resolved = locale.resolve(bufnr, info, config.preview_locale)
  if resolved and resolved.file then
    vim.cmd("edit " .. vim.fn.fnameescape(resolved.file))
    vim.api.nvim_win_set_cursor(0, { resolved.lnum, resolved.col })
    return true
  end
  if not info.scope then
    -- 无 scope 且查不到：多半不是 i18n 调用，交给原 gd
    return false
  end
  vim.notify(
    "localesail: 未找到 " .. info.key .. " 的 " .. config.preview_locale .. " 定义",
    vim.log.levels.WARN
  )
  return true
end

return M
