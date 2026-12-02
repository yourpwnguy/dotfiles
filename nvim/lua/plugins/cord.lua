return {
  {
    "vyfor/cord.nvim",
    build = ":Cord update",
    event = "VeryLazy",
    opts = {
      enabled = true,
      -- log_level = vim.log.levels.OFF,

      editor = {
        client = "neovim",
        tooltip = "Editor For Larpers",
      },

      display = {
        theme = "catppuccin", -- Try: 'default', 'catppuccin', 'atom', 'minecraft'
        flavor = "dark", -- mocha / latte / frappe / macchiato
        view = "full", -- full | editor | asset | auto
      },

      timestamp = {
        enabled = true,
      },

      idle = {
        enabled = true,
        timeout = 300000, -- 5 minutes
        details = "Idling 💤",
      },

      -- hooks = {
      --   ready = function()
      --     vim.notify("󰙯 Cord connected to Discord!", vim.log.levels.INFO, { title = "cord.nvim" })
      --   end,
      -- },
      --
    },
  },
}
