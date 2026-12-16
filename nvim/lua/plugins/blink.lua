return {
  "saghen/blink.cmp",
  opts = function(_, opts)
    -- 插入模式的 Ctrl+P 留给文件搜索，补全菜单仍可用方向键。
    opts.keymap["<C-p>"] = false
    opts.sources.default = vim.tbl_filter(function(source)
      return source ~= "snippets"
    end, opts.sources.default)
    -- LazyDev 已禁用，Lua 文件使用默认补全来源。
    opts.sources.per_filetype.lua = nil
    opts.sources.providers.lazydev = nil
  end,
}
