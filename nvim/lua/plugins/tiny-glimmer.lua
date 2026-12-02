return {
  "rachartier/tiny-glimmer.nvim",
  event = "VeryLazy",
  config = function()
    require("tiny-glimmer").setup {
      transparency_color = "nil", -- terminal has no bg
      animations = {
        fade = {
          from_color = "#2F3549", -- exact Visual sel color
          to_color = "#131225", -- fade to transparent
        },
      },
    }
  end,
}
