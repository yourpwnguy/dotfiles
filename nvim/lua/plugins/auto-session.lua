return {
  "rmagatti/auto-session",
  lazy = false,
  keys = {
    -- 1. Search / Open (Picker)
    { "<leader>sf", "<cmd>AutoSession search<CR>", desc = "Session Search/Select" },

    -- 2. Quick Save (Current Directory Name)
    { "<leader>ss", "<cmd>AutoSession save<CR>", desc = "Session Save (Current Dir)" },

    -- 3. Save AS... (Prompt for Name)
    {
      "<leader>sS",
      function()
        vim.ui.input({ prompt = "Input Session Name: " }, function(input)
          if input then
            -- Uses the correct command: :AutoSession save <name>
            vim.cmd("AutoSession save " .. input)
          end
        end)
      end,
      desc = "Session Save As...",
    },

    -- 4. Restore (Current Directory)
    { "<leader>sr", "<cmd>AutoSession restore<CR>", desc = "Session Restore (Current Dir)" },

    -- 5. Delete Picker
    { "<leader>sd", "<cmd>AutoSession deletePicker<CR>", desc = "Session Delete" },

    -- 6. Toggle Auto-Save
    { "<leader>st", "<cmd>AutoSession toggle<CR>", desc = "Session Toggle Autosave" },
  },

  ---enables autocomplete for opts
  ---@module "auto-session"
  ---@type AutoSession.Config
  opts = {
    suppressed_dirs = { "~/", "~/Projects", "~/Downloads", "/" },
    -- The following are already the default values, no need to provide them if these are already the settings you want.
    session_lens = {
      picker = "snacks", -- "telescope"|"snacks"|"fzf"|"select"|nil Pickers are detected automatically but you can also manually choose one. Falls back to vim.ui.select
      mappings = {
        -- Mode can be a string or a table, e.g. {"i", "n"} for both insert and normal mode
        delete_session = { "i", "<C-d>" },
        alternate_session = { "i", "<C-s>" },
        copy_session = { "i", "<C-y>" },
      },

      picker_opts = {
        preview = true,
      },

      -- Telescope only: If load_on_setup is false, make sure you use `:AutoSession search` to open the picker as it will initialize everything first
      load_on_setup = true,
    },
    -- log_level = 'debug',
  },
}
