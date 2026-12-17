-- 可视模式 Ctrl+C 复制到系统剪贴板
vim.keymap.set("x", "<C-c>", '"+y')

-- 半屏滚动和搜索后居中，保留 LazyVim 的 n 向下、N 向上搜索。
vim.keymap.set("n", "<Plug>(CenterLine)", "zz", { remap = true })
vim.keymap.set("n", "<C-d>", "<C-d><Plug>(CenterLine)", { desc = "Scroll down and center" })
vim.keymap.set("n", "<C-u>", "<C-u><Plug>(CenterLine)", { desc = "Scroll up and center" })
vim.keymap.set("n", "n", function()
  return (vim.v.searchforward == 1 and "n" or "N") .. "zv<Plug>(CenterLine)"
end, { expr = true, desc = "Next Search Result" })
vim.keymap.set("n", "N", function()
  return (vim.v.searchforward == 1 and "N" or "n") .. "zv<Plug>(CenterLine)"
end, { expr = true, desc = "Prev Search Result" })

-- 移除 LazyVim 默认的 Git 查看入口，部分键位仅在已安装 LazyGit 时存在。
for _, key in ipairs({ "gg", "gG", "gL", "gb", "gf", "gl", "gB", "gY" }) do
  pcall(vim.keymap.del, "n", "<leader>" .. key)
end
for _, key in ipairs({ "gB", "gY" }) do
  pcall(vim.keymap.del, "x", "<leader>" .. key)
end

if vim.g.vscode then
  require("config.vscode")
else
  vim.keymap.set("n", "<M-o>", "<leader>bo", { remap = true, desc = "Close Other Buffers" })
  vim.keymap.set("n", "<M-l>", "<leader>br", { remap = true, desc = "Close Buffers to the Right" })
  vim.keymap.set("n", "<M-z>", function()
    vim.wo.wrap = not vim.wo.wrap
  end, { desc = "Toggle Wrap" })
end
