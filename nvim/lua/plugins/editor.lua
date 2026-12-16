return {
  {
    "mcauley-penney/visual-whitespace.nvim",
    event = "ModeChanged *:[vV\22]",
    opts = {},
  },
  { "folke/snacks.nvim", opts = { indent = { enabled = false } } },
  {
    "saghen/blink.indent",
    event = "LazyFile",
    opts = {
      blocked = { filetypes = { "bigfile" } },
      -- 只接管缩进线，保留原有的跳转和文本对象。
      mappings = { goto_top = "", goto_bottom = "", object_scope = "", object_scope_with_border = "" },
    },
    keys = {
      {
        "<leader>ug",
        function()
          local indent = require("blink.indent")
          indent.enable(not indent.is_enabled())
        end,
        desc = "Toggle Indent Guides",
      },
    },
  },
  {
    "saghen/blink.pairs",
    dependencies = { "saghen/blink.lib" },
    version = "*",
    event = "VeryLazy",
    build = function()
      require("blink.pairs").download():pwait(60000)
    end,
    opts = {
      mappings = {
        disabled_filetypes = { "bigfile" },
        wrap = { ["<C-b>"] = false, ["<C-S-b>"] = false },
      },
    },
    keys = {
      {
        "<leader>up",
        function()
          vim.g.blink_pairs = vim.g.blink_pairs == false
        end,
        desc = "Toggle Auto Pairs",
      },
    },
  },
}
