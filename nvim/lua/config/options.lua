-- 关闭 Snacks 平滑滚动
vim.g.snacks_scroll = false

-- 隐藏行尾空格的显示标记
vim.opt.listchars:remove("trail")

-- 替换时分屏预览当前窗口以外的匹配行。
vim.opt.inccommand = "split"

-- VS Code 的输出面板会显示搜索词和计数，其他消息仍交给扩展。
if vim.g.vscode then
  local ns = vim.api.nvim_create_namespace("vscode_quiet_search")
  vim.ui_attach(ns, { ext_messages = true, set_cmdheight = false }, function(event, kind)
    return event == "msg_show" and (kind == "search_cmd" or kind == "search_count")
  end)
end
