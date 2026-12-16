return {
  "saghen/blink.cmp",
  opts = function(_, opts)
    opts.sources.default = vim.tbl_filter(function(source)
      return source ~= "snippets"
    end, opts.sources.default)
    -- LazyDev 已禁用，Lua 文件使用默认补全来源。
    opts.sources.per_filetype.lua = nil
    opts.sources.providers.lazydev = nil
  end,
}
