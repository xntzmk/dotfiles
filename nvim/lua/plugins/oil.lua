-- Windows 盘符根目录再往上会调用 wmic 枚举磁盘。
local function is_drive_root(bufnr)
  return vim.fn.has("win32") == 1 and vim.api.nvim_buf_get_name(bufnr):match("^oil:///%a/$") ~= nil
end

local parent = {
  mode = "n",
  desc = "Open parent directory",
  callback = function()
    if not is_drive_root(0) then
      require("oil").open()
    end
  end,
}

return {
  {
    "stevearc/oil.nvim",
    cmd = "Oil",
    opts = {
      delete_to_trash = true,
      watch_for_changes = true,
      view_options = {
        show_hidden = true,
        is_always_hidden = function(name, bufnr)
          return name == ".." and is_drive_root(bufnr)
        end,
      },
      keymaps = {
        ["-"] = parent,
        ["<BS>"] = parent,
        ["q"] = "actions.close",
        ["<C-h>"] = false,
        ["<C-l>"] = false,
      },
    },
    config = function(_, opts)
      local oil = require("oil")
      oil.setup(opts)
      local util = require("oil.util")
      -- 首次进入和重新打开目录都显示预览，后续光标移动由 Oil 自行处理。
      vim.api.nvim_create_autocmd("BufWinEnter", {
        group = vim.api.nvim_create_augroup("oil_auto_preview", { clear = true }),
        pattern = "oil://*",
        callback = function(event)
          util.run_after_load(event.buf, vim.schedule_wrap(function()
            if vim.api.nvim_get_current_buf() ~= event.buf or vim.wo.previewwindow then
              return
            end
            if oil.get_cursor_entry() and not util.get_preview_win({ include_not_owned = true }) then
              oil.open_preview({ vertical = true, split = "belowright" })
            end
          end))
        end,
      })
    end,
    keys = {
      {
        "-",
        function()
          require("oil").open()
        end,
        desc = "Open parent directory",
      },
    },
  },
}
