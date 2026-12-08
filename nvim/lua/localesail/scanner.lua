-- 从 buffer 文本中提取 i18n key 调用及其 scope
local config = require("localesail.config")

local M = {}

local cache = {}

local function escape_pat(value)
  return (value:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

-- 读取 pos 处引号开始到配对引号的字符串（scope/key 不含转义引号）
local function read_quoted(text, pos)
  local quote = text:sub(pos, pos)
  if quote ~= "'" and quote ~= '"' and quote ~= "`" then
    return nil
  end
  local end_pos = text:find(quote, pos + 1, true)
  if not end_pos then
    return nil
  end
  return text:sub(pos + 1, end_pos - 1), end_pos + 1
end

-- 从解构文本中取出 t 的绑定名：{ t } / { t: tt } / { locale, t }
local function t_binding(destr)
  if not destr then
    return nil
  end
  local alias = destr:match("t%s*:%s*([%a_$][%w_$]*)")
  if alias then
    return alias
  end
  for part in destr:gmatch("[^,]+") do
    if vim.trim(part) == "t" then
      return "t"
    end
  end
  return nil
end

-- 收集本文件中可作为翻译函数调用的名字：name -> scope（false = 无 scope）
local function collect_callers(text)
  local callers = {}
  for _, name in ipairs(config.callers) do
    callers[name] = false
  end
  for name, scope in pairs(config.extra_scopes) do
    callers[name] = scope
  end

  for _, factory in ipairs(config.scoped_factories) do
    -- %s 可跨行：useLocale(\n  'scope'\n) 也能匹配
    local fpat = escape_pat(factory) .. "%s*%(%s*[\"'`]"
    local init = 1
    while true do
      local s, e = text:find(fpat, init)
      if not s then
        break
      end
      local scope, after = read_quoted(text, e)
      if scope and scope ~= "" then
        local window = text:sub(math.max(1, s - 200), s - 1)
        local name = window:match("([%a_$][%w_$]*)%s*=%s*$")
        if name then
          callers[name] = scope
          callers[name .. ".t"] = scope
        end
        init = after
      else
        init = e + 1
      end
    end
  end

  local upat = "useI18n%s*%("
  local init = 1
  while true do
    local s, e = text:find(upat, init)
    if not s then
      break
    end
    local window = text:sub(math.max(1, s - 300), s - 1)
    local destr = window:match("{%s*([^}]-)%s*}%s*=%s*$")
    if destr then
      local name = t_binding(destr)
      if name then
        callers[name] = false
      end
    else
      local name = window:match("([%a_$][%w_$]*)%s*=%s*$")
      if name then
        callers[name .. ".t"] = false
      end
    end
    init = e + 1
  end

  return callers
end

local function scan_line(line, row, callers, keys)
  for caller, scope in pairs(callers) do
    -- key 调用只认单/双引号（模板字符串是动态 key，与原插件一致不处理）
    local cpat = escape_pat(caller) .. "%s*%(%s*[\"']"
    local init = 1
    while true do
      local s, e = line:find(cpat, init)
      if not s then
        break
      end
      -- 排除成员访问/标识符尾部（foo.t(、$t( 里裸 t 等）
      local boundary_ok = s == 1 or not line:sub(s - 1, s - 1):match("[%w_$%.]")
      local key, after = read_quoted(line, e)
      if boundary_ok and key and key ~= "" then
        keys[#keys + 1] = {
          row = row,
          -- 0-based 字节列：key 内容起点与终点（end 为 exclusive）
          col_start = e,
          col_end = e + #key,
          key = key,
          caller = caller,
          scope = scope or nil,
        }
        init = after
      else
        init = e + 1
      end
    end
  end
end

function M.scan(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local tick = vim.api.nvim_buf_get_changedtick(bufnr)
  local hit = cache[bufnr]
  if hit and hit.tick == tick then
    return hit.data
  end
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local callers = collect_callers(table.concat(lines, "\n"))
  local keys = {}
  for i, line in ipairs(lines) do
    scan_line(line, i - 1, callers, keys)
  end
  local data = { keys = keys, callers = callers }
  cache[bufnr] = { tick = tick, data = data }
  return data
end

function M.key_at(bufnr, row, col)
  for _, info in ipairs(M.scan(bufnr).keys) do
    if info.row == row and col >= info.col_start and col <= info.col_end then
      return info
    end
  end
end

function M.key_at_cursor(bufnr)
  bufnr = bufnr or vim.api.nvim_get_current_buf()
  local cursor = vim.api.nvim_win_get_cursor(0)
  return M.key_at(bufnr, cursor[1] - 1, cursor[2])
end

function M.clear(bufnr)
  cache[bufnr] = nil
end

return M
