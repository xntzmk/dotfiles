-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- 可视模式 Ctrl+C 复制到系统剪贴板
vim.keymap.set("x", "<C-c>", '"+y')

-- Ctrl+G 打开 lazygit（snacks 浮窗）
if vim.fn.executable("lazygit") == 1 then
  vim.keymap.set("n", "<C-g>", function()
    LazyVim.lazygit()
  end, { desc = "Lazygit" })
end
