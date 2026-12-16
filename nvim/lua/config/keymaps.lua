-- 可视模式 Ctrl+C 复制到系统剪贴板
vim.keymap.set("x", "<C-c>", '"+y')

-- 半屏滚动和搜索后居中，保留 LazyVim 的 n 向下、N 向上搜索。
if not vim.g.vscode then
  vim.keymap.set("n", "<C-d>", "<C-d>zz", { desc = "Scroll down and center" })
  vim.keymap.set("n", "<C-u>", "<C-u>zz", { desc = "Scroll up and center" })
  vim.keymap.set("n", "n", "'Nn'[v:searchforward] . 'zvzz'", { expr = true, desc = "Next Search Result" })
  vim.keymap.set("n", "N", "'nN'[v:searchforward] . 'zvzz'", { expr = true, desc = "Prev Search Result" })
end

-- 移除 LazyVim 默认的 Git 查看入口，部分键位仅在已安装 LazyGit 时存在。
for _, key in ipairs({ "gg", "gG", "gL", "gb", "gf", "gl", "gB", "gY" }) do
  pcall(vim.keymap.del, "n", "<leader>" .. key)
end
for _, key in ipairs({ "gB", "gY" }) do
  pcall(vim.keymap.del, "x", "<leader>" .. key)
end

-- VS Code 内只屏蔽易误触的组合，保留双空格、/、ss、ft、fT 等桥接键。
if vim.g.vscode then
  local disabled = [[
    e E fe fE fn cf cd K l L n S . xl xq dps dpp dph
    qq - | wd wm ` bb bd bo bi bD bj bp bl br bP
    ui uI ur uZ uz uf uF us uw uL ud ul uc uA uT ub uD ua ug uS uh up un
    <tab>l <tab>o <tab>f <tab><tab> <tab>] <tab>d <tab>[
  ]]
  local function disable(lhs)
    vim.keymap.set({ "n", "x" }, lhs, "<Nop>", { desc = "disabled in vscode" })
  end
  for key in disabled:gmatch("%S+") do
    disable("<leader>" .. key)
  end
  disable("<localleader>r")
  -- Lua 文件中的 Run Lua 是局部映射，优先级高于全局保护。
  Snacks.keymap.set({ "n", "x" }, "<localleader>r", "<Nop>", { ft = "lua", desc = "disabled in vscode" })
end
