-- 关闭 Snacks 平滑滚动
vim.g.snacks_scroll = false

-- 隐藏行尾空格的显示标记
vim.opt.listchars:remove("trail")

-- 替换时分屏预览当前窗口以外的匹配行。
vim.opt.inccommand = "split"
