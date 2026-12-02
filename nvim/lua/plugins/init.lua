return {
  {
    "stevearc/conform.nvim",
    event = "BufWritePre", -- uncomment for format on save
    opts = require "configs.conform",
  },

  -- These are some examples, uncomment them if you want to see them work!
  {
    "neovim/nvim-lspconfig",
    config = function()
      require "configs.lspconfig"
    end,
  },

  {
    require "plugins.surround",
  },

  {
    require "plugins.auto-session",
  },

  {
    require "plugins.snacks",
  },

  {
    require "plugins.render-markdown",
  },

  {
    require "plugins.lazygit",
  },

  -- {
  --   require "plugins.cord",
  -- },
  {
    require "plugins.nvim-lint",
  },
  {
    require "plugins.conform",
  },

  -- {
  --   require "plugins.ruff",
  -- },

  -- {
  --   require "plugins.autosave",
  -- },

  {
    require "plugins.nvim-dap",
  },

  {
    require "plugins.nvim-dap-go",
  },

  {
    require "plugins.devicons",
  },
  {
    require "plugins.telescope-file-browser",
  },

  {
    require "plugins.mason",
  },

  {
    require "plugins.nvim-tree",
  },

  {
    require "plugins.trouble",
  },

  {
    require "plugins.tiny-glimmer",
  },

  -- {
  --   require "plugins.nvim-cmp",
  -- },
  -- {
  --   require "plugins.image",
  -- },

  {
    require "plugins.telescope_media_files",
  },
  --
  -- {
  --   require "plugins.rustaceanvim",
  -- },

  -- {
  --   require "plugins.neoscroll",
  -- },

  {
    require "plugins.stay_centered",
  },

  -- {
  --   require "plugins.image_preview",
  -- },
  {
    require "plugins.telescope",
  },

  {
    "barrett-ruth/live-server.nvim",
    opts = require "plugins.live-server",
  },

  -- -- test new blink
  -- { import = "nvchad.blink.lazyspec" },
  --
  -- {
  --   "saghen/blink.cmp",
  --
  --   opts = {
  --     completion = {
  --       ghost_text = {
  --         enabled = true, -- Correct location for ghost_text (inline completion)
  --       },
  --     },
  --     keymap = {
  --       preset = "default",
  --       ["<Tab>"] = { "select_next", "fallback" },
  --       ["<S-Tab>"] = { "select_prev", "fallback" },
  --     },
  --   },
  -- },

  {
    "nvim-treesitter/nvim-treesitter",
    opts = {
      ensure_installed = {
        "vim",
        "lua",
        "vimdoc",
        "html",
        "css",
        "javascript",
        "typescript",
        "http",
        "scss",
        "json",
        "rust",
        "python",
        "cpp",
        "go",
        "gomod",
        "gowork",
        "gosum",
        "c",
        "bash",
        "regex",
        "latex",
        "tsx",
        "typst",
      },
    },
  },
}
