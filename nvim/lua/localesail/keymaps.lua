-- 包装目标 buffer 的 K/gd：优先 i18n，否则交给 LSP 原生行为。
-- LazyVim 16 的 LSP 键位由 snacks.keymap 在 attach 后 debounce 才应用，
-- 这里用同一机制注册（后注册 id 更大、应用时优先），避免被覆盖。
local config = require("localesail.config")
local definition = require("localesail.definition")
local hover = require("localesail.hover")
local locale = require("localesail.locale")
local scanner = require("localesail.scanner")

local M = {}

function M.is_target(bufnr)
  return vim.tbl_contains(config.filetypes, vim.bo[bufnr].filetype) and locale.available(bufnr)
end

function M.k_handler()
  local bufnr = vim.api.nvim_get_current_buf()
  local info = scanner.key_at_cursor(bufnr)
  if info and hover.show(bufnr, info) then
    return
  end
  return vim.lsp.buf.hover()
end

function M.gd_handler()
  local bufnr = vim.api.nvim_get_current_buf()
  if definition.goto_key(bufnr) then
    return
  end
  local ok, fzf = pcall(require, "fzf-lua")
  if ok then
    return fzf.lsp_definitions()
  end
  return vim.lsp.buf.definition()
end

-- FileType/BufEnter 时直接设置：LSP attach 前的冷启动期也能用 gd/K
function M.setup_buffer(bufnr)
  if not M.is_target(bufnr) then
    return
  end
  if config.hover then
    vim.keymap.set("n", "K", M.k_handler, { buffer = bufnr, desc = "Hover" })
  end
  if config.definition then
    vim.keymap.set("n", "gd", M.gd_handler, { buffer = bufnr, desc = "Goto Definition" })
  end
end

-- 与 LazyVim 相同的 snacks keymap 机制：后注册优先，attach 后的重新应用不会覆盖我们。
-- 必须在 LazyVim（nvim-lspconfig 加载时注册）之后调用，否则 id 反而更小。
function M.register_lsp_keys()
  if M._registered then
    return
  end
  local ok, Snacks = pcall(require, "snacks")
  if not ok or not Snacks.keymap then
    return
  end
  M._registered = true
  if config.hover then
    Snacks.keymap.set("n", "K", M.k_handler, {
      lsp = {},
      desc = "Hover",
      enabled = function(buf)
        return M.is_target(buf)
      end,
    })
  end
  if config.definition then
    Snacks.keymap.set("n", "gd", M.gd_handler, {
      lsp = { method = "textDocument/definition" },
      desc = "Goto Definition",
      enabled = function(buf)
        return M.is_target(buf)
      end,
    })
  end
end

return M
