local function open_directory(selected, new_tab)
  local dir = selected[1] and selected[1]:match("[^\t]+$")
  if not dir or vim.fn.isdirectory(dir) == 0 then
    vim.notify("目录不存在或无法访问", vim.log.levels.WARN)
    return
  end
  if new_tab then
    vim.cmd.tabnew()
  end
  vim.cmd("tcd " .. vim.fn.fnameescape(dir))
  require("oil").open(dir)
end

return {
  "ibhagwan/fzf-lua",
  keys = {
    { "<leader>sg", false },
    { "<leader>sR", false },
    { "<leader>sw", false },
    { "<leader>sW", false },
    { "<leader>fg", "<cmd>FzfLua live_grep<cr>", desc = "Live Grep" },
    { "<leader>/", "<cmd>FzfLua lgrep_curbuf<cr>", desc = "Grep Current File" },
    { "<leader>fl", "<cmd>FzfLua resume<cr>", desc = "Resume Search" },
    { "<leader>fw", "<cmd>FzfLua grep_cword<cr>", desc = "Grep Word" },
    { "<leader>fW", "<cmd>FzfLua grep_cWORD<cr>", desc = "Grep WORD" },
    {
      "<leader>fz",
      function()
        require("fzf-lua").zoxide({
          formatter = false,
          preview = vim.fn.has("win32") == 1 and "dir /b {2}" or nil,
          actions = {
            enter = function(selected)
              open_directory(selected, false)
            end,
            ["ctrl-t"] = function(selected)
              open_directory(selected, true)
            end,
          },
        })
      end,
      desc = "Open Zoxide directory in Oil",
    },
  },
}
