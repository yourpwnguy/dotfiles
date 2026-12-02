require "nvchad.options"

-- add yours here!

local orig_util_open_floating_preview = vim.lsp.util.open_floating_preview
function vim.lsp.util.open_floating_preview(contents, syntax, opts, ...)
  opts = opts or {}
  opts.border = "rounded"
  return orig_util_open_floating_preview(contents, syntax, opts, ...)
end

local o = vim.o
local g = vim.g
o.smoothscroll = true
o.sessionoptions = "blank,buffers,curdir,folds,help,tabpages,winsize,winpos,terminal,localoptions"
g.rust_recommended_style = 0
-- vim.o.termguicolors = true
vim.opt.termguicolors = true
vim.opt.tabstop = 2
vim.opt.softtabstop = 2
vim.opt.shiftwidth = 2
vim.opt.expandtab = true
vim.opt.autoindent = true
vim.opt.smartindent = true

vim.api.nvim_create_user_command("DapRunWithArgs", function()
  local dap = require "dap"
  local args = vim.split(vim.fn.input "Args: ", " ", { trimempty = true })

  -- Wait for configs to exist
  if not dap.configurations.rust or #dap.configurations.rust == 0 then
    print "No rust DAP configs yet. Try opening a .rs file first."
    return
  end

  for _, config in ipairs(dap.configurations.rust) do
    config.args = args
  end

  dap.continue()
end, {})

-- Optional: To apply these settings specifically for Python files
-- vim.api.nvim_create_autocmd("FileType", {
--   pattern = "python",
--   callback = function()
--     vim.opt_local.tabstop = 2
--     vim.opt_local.softtabstop = 2
--     vim.opt_local.shiftwidth = 2
--     vim.opt_local.expandtab = true
--   end,
-- })

-- vim.opt.spelllang = { "en" }
-- vim.opt.listchars:append { tab = "»-" }
-- vim.opt.listchars:append { trail = "·" }
-- vim.opt.listchars:append { extends = "»" }
-- vim.opt.listchars:append { precedes = "«" }
-- vim.opt.fillchars:append { eob = " ", fold = " ", foldsep = " ", foldopen = "", foldclose = "" }
--
vim.api.nvim_set_hl(0, "Cursor", { bg = "#ff69b4", fg = "NONE" })
-- vim.api.nvim_set_hl(0, "ModeMsg", { fg = "#ff69b4", bg = "NONE" })
vim.api.nvim_set_hl(0, "ModeMsg", { fg = "#219fb5" })
vim.api.nvim_set_hl(0, "FloatBorder", { fg = "#40486A", bg = "NONE" })
vim.api.nvim_set_hl(0, "ImLazy", { fg = "#7AA2F7", bold = true })

vim.opt.guicursor = {
  "n-v-c:block-Cursor/lCursor-blinkwait500-blinkon250-blinkoff250",
  "i-ci-ve:block-Cursor/lCursor-blinkwait500-blinkon250-blinkoff250",
  "r-cr:block-Cursor/lCursor-blinkwait500-blinkon250-blinkoff250",
  "o:block-Cursor/lCursor-blinkwait500-blinkon250-blinkoff250",
}

-- vim.lsp.handlers["textDocument/hover"] = vim.lsp.with(vim.lsp.handlers.hover, { border = "rounded" })

-- vim.lsp.handlers["textDocument/signatureHelp"] = vim.lsp.with(vim.lsp.handlers.signature_help, { border = "rounded" })
-- vim.opt.fillchars:append {
--   vert = " ",
--   horiz = " ",
--   horizup = " ",
--   horizdown = " ",
--   vertleft = " ",
--   vertright = " ",
--   verthoriz = " ",
-- }
-- vim.o.foldenable = true -- Enable code folding
