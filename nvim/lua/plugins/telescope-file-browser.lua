-- ~/.config/nvim/lua/custom/plugins/file_browser.lua

return {
  -- Add the telescope-file-browser extension
  {
    "nvim-telescope/telescope-file-browser.nvim",
    dependencies = { "nvim-telescope/telescope.nvim", "nvim-lua/plenary.nvim" },
    -- Optional: Lazy load the extension only when Telescope is loaded or explicitly called
    -- You can remove `lazy = false` if you want to lazy load,
    -- but for a core file browser, it's often better to have it ready.
    -- If you experience slow startup, consider `lazy = true` and `cmd = "Telescope"`
    lazy = false,
    config = function()
      -- Load the extension
      require("telescope").load_extension "file_browser"

      -- You can configure the file_browser extension here
      require("telescope").setup {
        extensions = {
          file_browser = {
            hijack_netrw = true,

            mappings = {
              ["i"] = {
                ["<A-c>"] = require("telescope._extensions.file_browser.actions").create,
                ["<A-r>"] = require("telescope._extensions.file_browser.actions").rename,
                ["<A-m>"] = require("telescope._extensions.file_browser.actions").move,
                ["<A-y>"] = require("telescope._extensions.file_browser.actions").copy,
                ["<A-d>"] = require("telescope._extensions.file_browser.actions").remove,
                -- Example: go to parent directory with Ctrl-p in insert mode
                -- ["<C-p>"] = require("telescope._extensions.file_browser.actions").goto_parent_dir,
              },
              ["n"] = {
                ["c"] = require("telescope._extensions.file_browser.actions").create,
                ["r"] = require("telescope._extensions.file_browser.actions").rename,
                ["m"] = require("telescope._extensions.file_browser.actions").move,
                ["y"] = require("telescope._extensions.file_browser.actions").copy,
                ["d"] = require("telescope._extensions.file_browser.actions").remove,
                -- Example: go to parent directory with p in normal mode
                -- ["p"] = require("telescope._extensions.file_browser.actions").goto_parent_dir,
              },
            },
            -- Other file_browser specific options
            -- theme = "ivy", -- You can try different themes like "ivy", "dropdown"
            -- hide_parent_dir = false,
            -- use_fd = true, -- Requires 'fd' command for faster searching
            -- git_status = true, -- Requires 'git' for git status display
          },
        },
      }
    end,
  },
}
