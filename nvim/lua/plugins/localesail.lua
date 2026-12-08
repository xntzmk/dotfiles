return {
  {
    "localesail",
    virtual = true,
    event = "BufReadPre",
    config = function()
      require("localesail").setup()
    end,
  },
}
