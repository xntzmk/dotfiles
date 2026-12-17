return {
  {
    "kdheepak/lazygit.nvim",
    cmd = "LazyGit",
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
      { "<C-g>", "<cmd>LazyGit<cr>", desc = "LazyGit" },
    },
  },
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
    "ibhagwan/fzf-lua",
    keys = {
      { "<leader>gc", false },
      { "<leader>gd", false },
      { "<leader>gl", false },
      { "<leader>gs", false },
      { "<leader>gS", false },
    },
  },
}
