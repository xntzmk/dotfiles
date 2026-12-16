return {
  "zbirenbaum/copilot.lua",
  cmd = "Copilot",
  event = "InsertEnter",
  opts = function()
    -- 复用 LazyVim 的 Tab 映射，没有行内建议时继续执行默认缩进。
    LazyVim.cmp.actions.ai_accept = function()
      local suggestion = require("copilot.suggestion")
      if suggestion.is_visible() then
        LazyVim.create_undo()
        suggestion.accept()
        return true
      end
    end

    return {
      suggestion = { enabled = true, auto_trigger = true },
      panel = { enabled = false },
    }
  end,
}
