return {
  "rcarriga/nvim-notify",
  config = function()
    require("notify").setup {
      background_colour = "#000000",
      fps = 144,
      timeout = 3000,
      stages = "slide",
    }
  end,
}
