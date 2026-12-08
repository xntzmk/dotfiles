-- 语言包定位与读取：src/i18n/lang/<locale>/<route>.ts 里是 export default { 'key': '文案' }
local config = require("localesail.config")
local uv = vim.uv

local M = {}

local root_cache = {}
local available_cache = {}
local prefix_cache = {}
local locales_cache = {}
local entries_cache = {}

local function normalize(path)
  return (path:gsub("\\", "/"))
end

function M.project_root(bufnr)
  local name = vim.api.nvim_buf_get_name(bufnr)
  if name == "" then
    return nil
  end
  local dir = vim.fs.dirname(normalize(name))
  local cached = root_cache[dir]
  if cached ~= nil then
    return cached or nil
  end
  local found = vim.fs.find("package.json", { path = dir, upward = true, type = "file", limit = 1 })[1]
  local root = found and normalize(vim.fs.dirname(found)) or false
  root_cache[dir] = root
  return root or nil
end

local function lang_root(bufnr)
  local root = M.project_root(bufnr)
  if not root then
    return nil
  end
  return root .. "/" .. config.locales_dir
end

function M.available(bufnr)
  local hit = available_cache[bufnr]
  if hit ~= nil then
    return hit
  end
  local lang = lang_root(bufnr)
  local st = lang and uv.fs_stat(lang) or nil
  local ok = st ~= nil and st.type == "directory"
  available_cache[bufnr] = ok
  return ok
end

-- 源文件相对 source_base 的点分路径，如 views.account.Customer
function M.src_prefix(bufnr)
  local hit = prefix_cache[bufnr]
  if hit ~= nil then
    return hit or nil
  end
  local root = M.project_root(bufnr)
  local name = normalize(vim.api.nvim_buf_get_name(bufnr))
  local prefix = false
  if root then
    local base = root .. "/" .. config.source_base .. "/"
    if name:sub(1, #base) == base then
      local rel = name:sub(#base + 1):gsub("%.[%w]+$", "")
      prefix = rel:gsub("/", ".")
    end
  end
  prefix_cache[bufnr] = prefix
  return prefix or nil
end

function M.locales(bufnr)
  local lang = lang_root(bufnr)
  if not lang then
    return {}
  end
  local hit = locales_cache[lang]
  if hit then
    return hit
  end
  local dirs = {}
  local handle = uv.fs_scandir(lang)
  if handle then
    while true do
      local name, kind = uv.fs_scandir_next(handle)
      if not name then
        break
      end
      if kind == "directory" then
        dirs[#dirs + 1] = name
      end
    end
  end
  table.sort(dirs)
  for i, name in ipairs(dirs) do
    if name == config.preview_locale then
      table.remove(dirs, i)
      table.insert(dirs, 1, name)
      break
    end
  end
  locales_cache[lang] = dirs
  return dirs
end

local escapes = { n = "\n", r = "\r", t = "\t" }

-- 解析 JS 单/双引号字符串字面量（生成器会转义 \\ \' \n 等）
local function parse_js_string(line, pos)
  local quote = line:sub(pos, pos)
  local out = {}
  local i = pos + 1
  while i <= #line do
    local ch = line:sub(i, i)
    if ch == quote then
      return table.concat(out)
    elseif ch == "\\" then
      local nxt = line:sub(i + 1, i + 1)
      if nxt == "u" then
        local code = tonumber(line:sub(i + 2, i + 5), 16)
        out[#out + 1] = code and vim.fn.nr2char(code) or ""
        i = i + 6
      else
        out[#out + 1] = escapes[nxt] or nxt
        i = i + 2
      end
    else
      out[#out + 1] = ch
      i = i + 1
    end
  end
  return nil
end

-- 取行首 key 及剩余文本：'key': ...   或   key: ...
local function parse_key_prefix(line)
  local lead, rest = line:match("^(%s*)(.*)$")
  if rest == "" then
    return nil
  end
  local first = rest:sub(1, 1)
  if first == "'" or first == '"' then
    local end_pos = rest:find(first, 2, true)
    if not end_pos then
      return nil
    end
    return rest:sub(2, end_pos - 1), rest:sub(end_pos + 1), #lead + 1
  end
  local key = rest:match("^([%w_$]+)")
  if not key then
    return nil
  end
  return key, rest:sub(#key + 1), #lead
end

-- 单行条目：  'key': '文案',
local function parse_entry(line, lnum)
  local key, after, col = parse_key_prefix(line)
  if not key then
    return nil
  end
  local value_start = after:match("^%s*:%s*()")
  if not value_start then
    return nil
  end
  local quote = after:sub(value_start, value_start)
  if quote ~= "'" and quote ~= '"' then
    return nil
  end
  local value = parse_js_string(after, value_start)
  if not value then
    return nil
  end
  return { key = key, value = value, lnum = lnum, col = col }
end

-- key 行、值在下一行（prettier 对超长值换行）：  'key':
local function parse_key_only(line, lnum)
  local key, after, col = parse_key_prefix(line)
  if key and after:match("^%s*:%s*$") then
    return { key = key, lnum = lnum, col = col }
  end
end

local function parse_entries(path)
  local file = io.open(path, "r")
  if not file then
    return nil
  end
  local entries = {}
  local in_block = false
  local pending = nil
  local lnum = 0
  for line in file:lines() do
    lnum = lnum + 1
    if not in_block then
      if line:find("export default", 1, true) then
        in_block = true
      end
    elseif line:match("^%s*}%s*;?%s*$") then
      in_block = false
      pending = nil
    elseif line:match("^%s*//") then
      -- 注释行跳过
    elseif pending then
      local value = parse_js_string(line:match("^%s*(.*)$"), 1)
      if value then
        entries[pending.key] = { key = pending.key, value = value, lnum = pending.lnum, col = pending.col }
      end
      pending = nil
    else
      local entry = parse_entry(line, lnum)
      if entry then
        entries[entry.key] = entry
      else
        pending = parse_key_only(line, lnum)
      end
    end
  end
  file:close()
  return entries
end

function M.entries(path)
  local st = uv.fs_stat(path)
  if not st or st.type ~= "file" then
    return nil
  end
  local id = st.mtime.sec .. ":" .. st.mtime.nsec .. ":" .. st.size
  local hit = entries_cache[path]
  if hit and hit.id == id then
    return hit.entries
  end
  local entries = parse_entries(path) or {}
  entries_cache[path] = { id = id, entries = entries }
  return entries
end

-- key 路由推导文件：最后一段是文件内 key（hash），倒数第二段是文件名
local function route_files(lang, locale_name, dotted)
  local parts = vim.split(dotted, ".", { plain = true })
  if #parts < 2 then
    return {}
  end
  table.remove(parts) -- 文件内 key
  local file_name = table.remove(parts)
  local dir = lang .. "/" .. locale_name
  if #parts > 0 then
    dir = dir .. "/" .. table.concat(parts, "/")
  end
  return { dir .. "/" .. file_name .. ".ts", dir .. "/" .. file_name .. ".js" }
end

-- 候选 key：scope 优先（scope.hash），无 scope 的裸 hash 用源文件路径前缀
function M.candidates(bufnr, info)
  local out = {}
  local scope = info.scope
  if scope then
    local full = info.key
    if info.key:sub(1, #scope + 1) ~= scope .. "." then
      full = scope .. "." .. info.key
    end
    out[#out + 1] = full
    if full ~= info.key then
      out[#out + 1] = info.key
    end
  else
    if not info.key:find(".", 1, true) then
      local prefix = M.src_prefix(bufnr)
      if prefix then
        out[#out + 1] = prefix .. "." .. info.key
      end
    end
    out[#out + 1] = info.key
  end
  return out
end

function M.resolve(bufnr, info, locale_name)
  local lang = lang_root(bufnr)
  if not lang then
    return nil
  end
  for _, candidate in ipairs(M.candidates(bufnr, info)) do
    if candidate:find(".", 1, true) then
      for _, path in ipairs(route_files(lang, locale_name, candidate)) do
        local entries = M.entries(path)
        if entries then
          local entry = entries[candidate] or entries[info.key]
          if entry then
            return {
              value = entry.value,
              file = path,
              lnum = entry.lnum,
              col = entry.col,
              locale = locale_name,
              key = candidate,
            }
          end
        end
      end
    end
  end
end

function M.resolve_all(bufnr, info)
  local out = {}
  for _, name in ipairs(M.locales(bufnr)) do
    out[#out + 1] = { locale = name, result = M.resolve(bufnr, info, name) }
  end
  return out
end

function M.clear_cache()
  root_cache = {}
  available_cache = {}
  prefix_cache = {}
  locales_cache = {}
  entries_cache = {}
end

return M
