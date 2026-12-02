require "nvchad.mappings"

local map = vim.keymap.set

-- map("i", "jk", "<ESC>")
map("n", "<leader>ca", vim.lsp.buf.code_action, { desc = "LSP Code Action" })
map("n", "<leader>z", vim.diagnostic.open_float, { desc = "Open Diagnostic Window" })
-- map("n", "<leader>xB", ":bd<CR>", { desc = "Close current window" })
map("n", "<leader>nn", ":ASToggle<CR>", { desc = "Toggle autosave" })
-- vim.keymap.set("n", "<leader>q", function()
--   vim.api.nvim_buf_delete(0, {})
-- end, { desc = "Close current buffer" })
-- map("n", "<space><space>", ":e!<CR>", { desc = "Force reload file" })
-- map("i", "<C-[>", "<Esc><cmd>w<CR>a", { desc = "Save file (insert mode)" })
-- map("n", "<C-]>", "<Esc><cmd>w<CR>", { desc = "Save file (normal mode)" })
--
--
map("n", "<leader>re", function()
  vim.cmd "write"
  vim.cmd("vsplit | terminal go run " .. vim.fn.expand "%")
end, { desc = "Run current Go file" })

map({ "i", "n" }, "<C-CR>", "<Esc>o", { desc = "Insert new line below", noremap = true })
map("n", "<leader>sa", "<cmd>wall<CR>", { desc = "Save all files", noremap = true })
map("n", "<leader>sc", "<cmd>w<CR>", { desc = "Save current file", noremap = true })
-- vim.keymap.set("n", "<leader>fb", ":Telescope file_browser<CR>")
-- vim.keymap.set({ "n", "v" }, "<leader>st", require("stay-centered").toggle, { desc = "Toggle stay-centered.nvim" })

-- local bufnr = vim.api.nvim_get_current_buf()
-- vim.keymap.set("n", "<leader>ca", function()
--   vim.cmd.RustLsp "codeAction" -- supports rust-analyzer's grouping
--   -- or vim.lsp.buf.codeAction() if you don't want grouping.
-- end, { silent = true, buffer = bufnr })
--
-- vim.keymap.set(
--   "n",
--   "K", -- Override Neovim's built-in hover keymap with rustaceanvim's hover actions
--   function()
--     vim.cmd.RustLsp { "hover", "actions" }
--   end,
--   { silent = true, buffer = bufnr }
-- )

-- For Rust DAP
vim.keymap.set("n", "<leader>dz", ":DapRunWithArgs<CR>", { desc = "Debug with args" })

vim.keymap.set("n", "<leader><ESC>", function()
  require("noice").cmd "dismiss"
end)

local del = vim.keymap.del

-- remove telescope defaults to free keys for snacks
del("n", "<leader>fw") -- telescope live_grep
del("n", "<leader>fb") -- telescope buffers
del("n", "<leader>fh") -- telescope help_tags
del("n", "<leader>ma") -- telescope marks
del("n", "<leader>fo") -- telescope oldfiles
del("n", "<leader>fz") -- telescope current_buffer_fuzzy_find
del("n", "<leader>cm") -- telescope git_commits
del("n", "<leader>gt") -- telescope git_status
del("n", "<leader>pt") -- telescope terms
-- del("n", "<leader>th") -- nvchad themes
del("n", "<leader>ff") -- telescope find_files
del("n", "<leader>fa") -- telescope find all files
del("n", "<leader>x")

-- Snacks Core
-- Lazygit
map("n", "<leader>lg", function()
  require("snacks").lazygit()
end, { desc = "Lazygit" })

-- Lazygit Logs
map("n", "<leader>gl", function()
  require("snacks").lazygit.log()
end, { desc = "Lazygit Logs" })

-- Rename File
map("n", "<leader>rN", function()
  require("snacks").rename.rename_file()
end, { desc = "Fast Rename Current File" })

-- Buf Delete
map("n", "<leader>xB", function()
  require("snacks").bufdelete()
end, { desc = "Delete or Close Buffer (Confirm)" })

-- Snacks Picker - Files
map("n", "<leader>ff", function()
  require("snacks").picker.files()
end, { desc = "Find Files (Snacks Picker)" })

-- LSP Symbols
map("n", "<leader>fs", function()
  require("snacks").picker.lsp_symbols()
end, { desc = "Find LSP Symbols" })

-- LSP References
map("n", "<leader>fr", function()
  require("snacks").picker.lsp_references()
end, { desc = "Find LSP References" })

-- LSP Incoming calls
map("n", "<leader>fi", function()
  require("snacks").picker.lsp_incoming_calls()
end, { desc = "Find LSP Incoming calls" })

-- LSP Outgoing calls
map("n", "<leader>fo", function()
  require("snacks").picker.lsp_outgoing_calls()
end, { desc = "Find LSP Outgoing calls" })

-- LSP Workspace Symbols
map("n", "<leader>fws", function()
  require("snacks").picker.lsp_workspace_symbols()
end, { desc = "Find LSP Symbols" })

-- LSP Type Definitions
map("n", "<leader>ft", function()
  require("snacks").picker.lsp_type_definitions()
end, { desc = "Find LSP Type Definitions" })

-- LSP Diagnostics
map("n", "<leader>fd", function()
  require("snacks").picker.diagnostics()
end, { desc = "Find LSP Diagnostics" })

-- Marks
map("n", "<leader>fm", function()
  require("snacks").picker.marks()
end, { desc = "Goto Marks" })

-- Buffers
map("n", "<leader>fb", function()
  require("snacks").picker.buffers()
end, { desc = "Goto Buffers" })

-- Find config files
map("n", "<leader>fc", function()
  require("snacks").picker.files { cwd = vim.fn.stdpath "config" }
end, { desc = "Find Config File" })

-- Snacks Picker - Grep
map("n", "<leader>fg", function()
  require("snacks").picker.grep()
end, { desc = "Grep word" })

map({ "n", "x" }, "<leader>fwg", function()
  require("snacks").picker.grep_word()
end, { desc = "Search Visual selection or Word" })

-- Snacks Picker - Other
map("n", "<leader>fk", function()
  require("snacks").picker.keymaps { layout = "telescope" }
end, { desc = "Search Keymaps (Snacks Picker)" })
-- map("n", "<leader>gbr", function()
--   require("snacks").picker.git_branches { layout = "select" }
-- end, { desc = "Pick and Switch Git Branches" })
-- map("n", "<leader>th", function()
--   require("snacks").picker.colorschemes { layout = "ivy" }
-- end, { desc = "Pick Color Schemes" })
map("n", "<leader>fh", function()
  require("snacks").picker.help()
end, { desc = "Help Pages" })

-- Optional: toggle smooth scroll (commented)
-- map("n", "<leader>sd", function() require("snacks").scroll.disable() end, { desc = "Disable smooth scroll" })
-- map("n", "<leader>se", function() require("snacks").scroll.enable() end, { desc = "Enable smooth scroll" })

-- Todo Comments via Snacks
map("n", "<leader>pt", function()
  require("snacks").picker.todo_comments()
end, { desc = "Todo" })
map("n", "<leader>pT", function()
  require("snacks").picker.todo_comments { keywords = { "TODO", "FIX", "FIXME" } }
end, { desc = "Todo/Fix/Fixme" })
