local count_ns = vim.api.nvim_create_namespace("find_count")

-- 等增量搜索定位后再计数，限制大文件的扫描时间。
local function show_count()
  local win = require("noice.ui.cmdline").win()
  if not win or vim.fn.getcmdtype() ~= "/" then
    return
  end
  local popup = vim.api.nvim_win_get_buf(win)
  local query = vim.fn.getcmdline()
  if #query <= 2 then
    vim.api.nvim_buf_clear_namespace(popup, count_ns, 0, -1)
    vim.api.nvim__redraw({ win = win, valid = false, flush = true })
    return
  end
  local ok, count = pcall(vim.fn.searchcount, {
    pattern = query,
    recompute = 1,
    timeout = 20,
    maxcount = 9999,
    -- 增量搜索时光标在匹配文本的末尾。
    pos = { vim.fn.line("."), math.max(vim.fn.col(".") - 1, 1), 0 },
  })
  local text = "…"
  if ok and count.incomplete == 2 then
    text = "9999+"
  elseif ok and count.incomplete == 0 then
    -- 行尾光标有时会停在最后一个字符上。
    local current = count.current + (count.exact_match == 0 and 1 or 0)
    text = ("%d / %d"):format(math.min(current, count.total), count.total)
  end
  vim.api.nvim_buf_set_extmark(popup, count_ns, 0, 0, {
    id = 1,
    virt_text = { { text, "DiagnosticInfo" } },
    virt_text_pos = "eol_right_align",
  })
  vim.api.nvim__redraw({ win = win, valid = false, flush = true })
end

-- Ctrl+F 使用原生增量搜索，Noice 隐藏按普通文本搜索的 \V 前缀。
local function find()
  local buf = vim.api.nvim_get_current_buf()
  local timer = assert(vim.uv.new_timer())
  local update = vim.schedule_wrap(function()
    if not timer:is_closing() then
      show_count()
    end
  end)
  local function refresh()
    timer:start(60, 0, update)
  end
  local changed = vim.api.nvim_create_autocmd("CmdlineChanged", { pattern = "/", callback = refresh })
  -- 上下跳转不触发 CmdlineChanged。
  local function navigate(key)
    return function()
      refresh()
      return key
    end
  end
  local keys = {
    ["<CR>"] = navigate("<C-g>"),
    ["<S-CR>"] = navigate("<C-t>"),
    ["<C-g>"] = navigate("<C-g>"),
    ["<C-t>"] = navigate("<C-t>"),
    ["/"] = [[\/]],
    ["\\"] = [[\\]],
    ["<Home>"] = "<Home><Right><Right>",
    ["<Left>"] = function()
      return vim.fn.getcmdpos() > 3 and "<Left>" or ""
    end,
    ["<C-u>"] = [[<C-u>\V]],
    ["<C-w>"] = function()
      local before = vim.fn.getcmdline():sub(3, vim.fn.getcmdpos() - 1)
      return vim.fn.match(before, [[^\k*\s*$]]) == 0 and [[<C-u>\V]] or "<C-w>"
    end,
    ["<BS>"] = function()
      return vim.fn.getcmdpos() > 3 and "<BS>" or ""
    end,
    ["<Esc>"] = function()
      local query = vim.fn.getcmdline()
      if #query <= 2 or vim.fn.search(query, "cnw", 0, 50) == 0 then
        return "<C-c>"
      end
      return "<CR>"
    end,
  }

  -- 只在本次查找中接管按键，保留 /、? 和 : 原有行为。
  local saved = {}
  for lhs, rhs in pairs(keys) do
    saved[lhs] = vim.fn.maparg(lhs, "c", false, true)
    vim.keymap.set("c", lhs, rhs, { buffer = buf, expr = type(rhs) == "function" })
  end
  vim.api.nvim_create_autocmd("CmdlineLeave", {
    once = true,
    callback = function()
      vim.api.nvim_del_autocmd(changed)
      timer:close()
      local win = require("noice.ui.cmdline").win()
      if win then
        vim.api.nvim_buf_clear_namespace(vim.api.nvim_win_get_buf(win), count_ns, 0, -1)
      end
      for lhs, map in pairs(saved) do
        if map.buffer == 1 then
          vim.fn.mapset("c", false, map)
        else
          vim.keymap.del("c", lhs, { buffer = buf })
        end
      end
    end,
  })

  local prefix = vim.fn.mode() == "i" and "<Esc>" or ""
  vim.api.nvim_feedkeys(vim.keycode(prefix .. [[/\V]]), "ni", false)
end

return {
  "folke/noice.nvim",
  keys = {
    { "<C-f>", find, mode = { "n", "i" }, desc = "Find in Current Buffer" },
  },
  opts = {
    cmdline = {
      format = {
        find = {
          pattern = [[^/\V]],
          kind = "search",
          icon = "",
          title = " Find ",
          opts = {
            position = { row = 1, col = -6 },
            size = { min_width = 36 },
          },
        },
      },
    },
  },
}
