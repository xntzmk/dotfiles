-- Match the space outside the terminal grid to the active colorscheme.
if vim.fn.has("win32") == 1 and vim.api.nvim_ui_send then
  local group = vim.api.nvim_create_augroup("terminal_background", { clear = true })
  local background_changed = false

  local function reset_terminal_background()
    if background_changed then
      vim.api.nvim_ui_send("\027]111\027\\")
      background_changed = false
    end
  end

  local function sync_terminal_background()
    local bg = vim.api.nvim_get_hl(0, { name = "Normal", link = false }).bg
    if bg then
      vim.api.nvim_ui_send(("\027]11;#%06x\027\\"):format(bg))
      background_changed = true
    else
      reset_terminal_background()
    end
  end

  vim.api.nvim_create_autocmd({ "UIEnter", "ColorScheme" }, {
    group = group,
    callback = sync_terminal_background,
  })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = reset_terminal_background,
  })
  sync_terminal_background()
end

-- / 和 ? 确认搜索后再居中，避免接管命令行的回车键。
if not vim.g.vscode then
  vim.api.nvim_create_autocmd("CmdlineLeave", {
    group = vim.api.nvim_create_augroup("center_search", { clear = true }),
    callback = function()
      local cmd = vim.v.event.cmdtype
      if vim.v.event.abort or (cmd ~= "/" and cmd ~= "?") then
        return
      end
      local win = vim.api.nvim_get_current_win()
      vim.schedule(function()
        if vim.api.nvim_get_current_win() == win and vim.fn.mode() == "n" and vim.v.hlsearch == 1 then
          vim.cmd("normal! zvzz")
        end
      end)
    end,
  })
end
