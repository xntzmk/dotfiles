return {
  {
    "lewis6991/gitsigns.nvim",
    opts = {
      current_line_blame = true,
      current_line_blame_opts = { delay = 200 },
      current_line_blame_formatter = " <author>, <author_time:%R> • <summary> ",
      current_line_blame_formatter_nc = " You, Uncommitted changes ",
    },
  },
  {
    "niekdomi/conflict.nvim",
    event = "BufReadPre",
    -- 主题自带的 DiffText/DiffAdd 背景太淡，冲突块用显眼色区分
    opts = {
      highlights = {
        current = "ConflictOursBg",
        incoming = "ConflictTheirsBg",
      },
    },
    config = function(_, opts)
      vim.api.nvim_set_hl(0, "ConflictOursBg", { bg = "#ddf4ff" })
      vim.api.nvim_set_hl(0, "ConflictTheirsBg", { bg = "#ffd7d5" })
      require("conflict").setup(opts)
    end,
  },
}
