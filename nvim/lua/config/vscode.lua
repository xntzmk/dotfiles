local vscode = require("vscode")

-- 移动后 VS Code 的选区可能尚未同步，直接传入 Neovim 的目标行。
vim.keymap.set("n", "zz", function()
  vscode.action("revealLine", { args = { lineNumber = vim.fn.line(".") - 1, at = "center" } })
end, { desc = "Center current line" })

-- 按级别筛选当前文件的诊断，跳到末尾后循环。
local jump_diagnostic = [[
  const editor = vscode.window.activeTextEditor
  if (!editor) return
  const severity = vscode.DiagnosticSeverity[args.severity]
  const diagnostics = vscode.languages.getDiagnostics(editor.document.uri)
    .filter(d => d.severity === severity)
    .sort((a, b) => a.range.start.compareTo(b.range.start))
  if (!diagnostics.length) {
    const label = args.severity === "Warning" ? "警告" : "错误"
    vscode.window.setStatusBarMessage("当前文件没有" + label, 1500)
    return
  }
  if (!args.forward) diagnostics.reverse()
  const cursor = editor.selection.active
  const target = diagnostics.find(({ range }) => args.forward
    ? range.start.isAfter(cursor)
    : range.start.isBefore(cursor)) ?? diagnostics[0]
  const pos = target.range.start
  editor.selection = new vscode.Selection(pos, pos)
  editor.revealRange(editor.selection, vscode.TextEditorRevealType.InCenterIfOutsideViewport)
  vscode.window.setStatusBarMessage(target.message, 3000)
]]

local function map_diagnostic(key, severity, forward)
  vim.keymap.set("n", key, function()
    vscode.eval_async(jump_diagnostic, { args = { severity = severity, forward = forward } })
  end, { desc = (forward and "Next " or "Previous ") .. severity })
end

map_diagnostic("[d", "Warning", false)
map_diagnostic("]d", "Warning", true)
map_diagnostic("[e", "Error", false)
map_diagnostic("]e", "Error", true)

vim.keymap.set("n", "[q", function()
  vscode.action("search.action.focusPreviousSearchResult")
end, { desc = "Previous Search Result" })
vim.keymap.set("n", "]q", function()
  vscode.action("search.action.focusNextSearchResult")
end, { desc = "Next Search Result" })

-- 只记录搜索入口，搜索词和结果由 VS Code 保留。
local resume_search = "workbench.view.search"
vim.keymap.set("n", "<leader>fg", function()
  resume_search = "workbench.view.search"
  vscode.action("workbench.action.findInFiles", { args = { matchWholeWord = false } })
end, { desc = "Find in Files" })
vim.keymap.set("n", "<leader>fw", function()
  local word = vim.fn.expand("<cword>")
  if word == "" then
    return
  end
  resume_search = "workbench.view.search"
  vscode.action("workbench.action.findInFiles", {
    args = { query = word, matchWholeWord = true, isRegex = false, triggerSearch = true },
  })
end, { desc = "Find Word in Files" })
vim.keymap.set("n", "<leader>/", function()
  resume_search = "editor.actions.findWithArgs"
  vscode.action("actions.find")
end, { desc = "Find in Current File" })
vim.keymap.set({ "n", "x" }, "<leader>sr", function()
  resume_search = "editor.actions.findWithArgs"
  vscode.action("editor.action.startFindReplaceAction")
end, { desc = "Replace in Current File" })
vim.keymap.set({ "n", "x" }, "<leader>sR", function()
  resume_search = "workbench.view.search"
  vscode.action("workbench.action.replaceInFiles")
end, { desc = "Replace in Files" })
vim.keymap.set("n", "<leader>fl", function()
  vscode.action(resume_search)
end, { desc = "Resume Search" })

-- VS Code 内只屏蔽易误触的组合，保留双空格、/、ss、ft、fT 等桥接键。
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
