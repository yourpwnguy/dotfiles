return {
  "neovim/nvim-lspconfig",
  opts = function(_, opts)
    -- keys go here
    opts.diagnostics = {
      float = {
        border = "rounded",
      },
    }
  end,
}

-- return {
--   {
--     "neovim/nvim-lspconfig",
--     opts = {
--       diagnostics = {
--         float = {
--           border = "rounded",
--         },
--       },
--     },
--     config = function()
--       vim.lsp.config("pyright", {
--         settings = {
--           pyright = {
--             -- Using Ruff's import organizer
--             disableOrganizeImports = true,
--           },
--           python = {
--             analysis = {
--               -- Ignore all files for analysis to exclusively use Ruff for linting
--               ignore = { "*" },
--             },
--           },
--         },
--       })
-- j   end,
--   },
-- }
