-- LocaleSail for Vue i18n 的 nvim 移植：行内中文预览、K 多语种浮窗、gd 跳语言包
local config = require("localesail.config")
local keymaps = require("localesail.keymaps")
local locale = require("localesail.locale")
local preview = require("localesail.preview")
local scanner = require("localesail.scanner")
local hover = require("localesail.hover")

local M = {}

local uv = vim.uv
local timer = uv.new_timer()
local mouse_timer = uv.new_timer()
local last_cursor = nil

local function is_active(bufnr)
  return vim.tbl_contains(config.filetypes, vim.bo[bufnr].filetype) and locale.available(bufnr)
end

local function render_current()
  local win = vim.api.nvim_get_current_win()
  if not vim.api.nvim_win_is_valid(win) then
    return
  end
  local bufnr = vim.api.nvim_win_get_buf(win)
  local active = is_active(bufnr)
  if active then
    -- 不依赖 LSP attach：gwms 冷启动 60s 内也能用 gd 跳 i18n
    keymaps.setup_buffer(bufnr)
  end
  -- 只在目标 buffer 接收鼠标移动事件，避免全局开销
  vim.o.mousemoveevent = config.mouse_hover and active
  if active and preview.is_enabled() then
    preview.attach_win(win)
    preview.render(win)
  else
    preview.detach_win(win)
    preview.clear(win)
  end
end

local function schedule(delay)
  timer:stop()
  timer:start(delay or config.debounce, 0, vim.schedule_wrap(render_current))
end

-- 光标进入/离开 key 时重渲染（还原原文/恢复覆盖）
local function on_cursor()
  local bufnr = vim.api.nvim_get_current_buf()
  if not is_active(bufnr) then
    return
  end
  local info = scanner.key_at_cursor(bufnr)
  local id = info and (info.row .. ":" .. info.col_start) or ""
  if id ~= last_cursor then
    last_cursor = id
    preview.render()
  end
end

-- 鼠标悬停在 key 上时弹浮窗（延迟去抖，避免划过时连弹）
local function on_mouse_move()
  mouse_timer:stop()
  mouse_timer:start(
    config.mouse_hover_delay,
    0,
    vim.schedule_wrap(function()
      local pos = vim.fn.getmousepos()
      if pos.winid == 0 or pos.line == 0 then
        return
      end
      local bufnr = vim.api.nvim_win_get_buf(pos.winid)
      if not is_active(bufnr) then
        return
      end
      local info = scanner.key_at(bufnr, pos.line - 1, pos.column - 1)
      if info and hover.show(bufnr, info) then
        return
      end
      hover.close()
    end)
  )
end

function M.setup(opts)
  if vim.g.vscode then
    return
  end
  config.setup(opts)
  if M._did_setup then
    return
  end
  M._did_setup = true

  vim.api.nvim_set_hl(0, "LocalesailPreview", { fg = "#999999", italic = true, default = true })
  vim.api.nvim_set_hl(0, "LocalesailPreviewMissing", { fg = "#f43f5e", italic = true, default = true })

  local group = vim.api.nvim_create_augroup("Localesail", { clear = true })

  vim.api.nvim_create_autocmd("BufEnter", {
    group = group,
    callback = function()
      last_cursor = nil
      render_current()
    end,
  })
  vim.api.nvim_create_autocmd("FileType", { group = group, callback = render_current })
  vim.api.nvim_create_autocmd("WinEnter", { group = group, callback = render_current })
  vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
    group = group,
    callback = function()
      if is_active(vim.api.nvim_get_current_buf()) then
        schedule()
      end
    end,
  })
  vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
    group = group,
    callback = on_cursor,
  })
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = group,
    callback = function()
      -- 语言包 mtime 缓存自校验，源文件保存后重扫当前 buffer 即可
      if is_active(vim.api.nvim_get_current_buf()) then
        schedule(0)
      end
    end,
  })
  vim.api.nvim_create_autocmd("LspAttach", {
    group = group,
    callback = function(args)
      -- 首次 attach 时注册 snacks 键位：保证晚于 LazyVim 的注册，id 更大
      keymaps.register_lsp_keys()
      keymaps.setup_buffer(args.buf)
    end,
  })
  vim.keymap.set("n", "<MouseMove>", on_mouse_move, { desc = "i18n hover (localesail)" })
  vim.api.nvim_create_autocmd("BufWipeout", {
    group = group,
    callback = function(args)
      scanner.clear(args.buf)
    end,
  })
  vim.api.nvim_create_autocmd("WinClosed", {
    group = group,
    callback = function(args)
      preview.forget_win(tonumber(args.match))
    end,
  })

  vim.api.nvim_create_user_command("LocalesailToggle", function()
    local on = preview.toggle()
    render_current()
    vim.notify("localesail: 预览" .. (on and "开启" or "关闭"), vim.log.levels.INFO)
  end, { desc = "切换 i18n 行内预览" })
  vim.api.nvim_create_user_command("LocalesailRefresh", function()
    locale.clear_cache()
    render_current()
  end, { desc = "清缓存并重绘 i18n 预览" })
  vim.api.nvim_create_user_command("LocalesailDebug", function()
    local bufnr = vim.api.nvim_get_current_buf()
    local lines = {}
    local function add(fmt, ...)
      lines[#lines + 1] = string.format(fmt, ...)
    end
    add("file: %s", vim.api.nvim_buf_get_name(bufnr))
    add("filetype: %s", vim.bo[bufnr].filetype)
    add("project_root: %s", tostring(locale.project_root(bufnr)))
    add("available: %s", tostring(locale.available(bufnr)))
    add("locales: %s", table.concat(locale.locales(bufnr), ", "))
    local data = scanner.scan(bufnr)
    add("keys: %d", #data.keys)
    local scopes = {}
    for caller, scope in pairs(data.callers) do
      if scope then
        scopes[#scopes + 1] = caller .. "=" .. scope
      end
    end
    add("scoped callers: %s", table.concat(scopes, ", "))
    local info = scanner.key_at_cursor(bufnr)
    add("cursor key: %s", info and (info.key .. " scope=" .. tostring(info.scope)) or "nil")
    if info then
      local resolved = locale.resolve(bufnr, info, config.preview_locale)
      add("resolve: %s", resolved and (resolved.value .. " @ " .. resolved.file .. ":" .. resolved.lnum) or "nil")
    end
    local km = vim.fn.maparg("K", "n", false, true)
    local gm = vim.fn.maparg("gd", "n", false, true)
    add("K ours: %s (desc=%s)", tostring(km.callback == keymaps.k_handler), tostring(km.desc))
    add("gd ours: %s (desc=%s)", tostring(gm.callback == keymaps.gd_handler), tostring(gm.desc))
    print(table.concat(lines, "\n"))
  end, { desc = "输出 localesail 诊断信息（:messages 查看）" })

  -- 插件加载前已 attach 的 client 补挂 K/gd
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(bufnr) then
      keymaps.setup_buffer(bufnr)
    end
  end

  render_current()
end

return M
