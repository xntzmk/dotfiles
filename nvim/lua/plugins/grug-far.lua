local function open(current_file)
  local path = vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) or ""
  local function file_path()
    if vim.fn.filereadable(path) == 0 then
      vim.notify("请先打开已保存的文件", vim.log.levels.WARN)
      return
    end
    return vim.fn.escape(path, " ")
  end

  local paths = current_file and file_path()
  -- 空的 Paths 会扩大到整个工作目录。
  if current_file and not paths then
    return
  end
  local panel = require("grug-far").open({
    transient = true,
    prefills = current_file and { paths = paths } or {},
  })

  vim.keymap.set("n", "<localleader>F", function()
    local file = file_path()
    if file then
      panel:update_input_values({ paths = file }, false)
    end
  end, { buffer = panel:get_buf(), desc = "Set Paths to Original File" })
end

return {
  "MagicDuck/grug-far.nvim",
  -- stylua: ignore
  keys = {
    { "<leader>sr", function() open(true) end, mode = { "n", "x" }, desc = "Search and Replace (Current File)" },
    { "<leader>sR", function() open(false) end, mode = { "n", "x" }, desc = "Search and Replace (cwd)" },
  },
}
