-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

-- 复制默认写入系统剪贴板
vim.opt.clipboard = "unnamedplus"

-- J/K 半屏滚动时，上下至少保留 3 行
vim.opt.scrolloff = 3

-- 插件管理
vim.g.snacks_scroll = false

-- 仅当项目存在 prettier 配置文件时才用 prettier 格式化，否则回退 LSP 格式化
vim.g.lazyvim_prettier_needs_config = true

-- 隐藏行尾空格的显示标记
vim.opt.listchars:remove("trail")
