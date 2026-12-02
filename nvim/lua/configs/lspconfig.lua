require("nvchad.configs.lspconfig").defaults()

-- local lspconfig = require "lspconfig" -- still needed for util functions

local servers = {
  "bashls",
  "intelephense",
  "ts_ls",
  "tailwindcss",
  "eslint",
  "html",
  "emmet_ls",
  "cssls",
  "clangd",
  "cmake",
  "gopls",
  "pyright",
  "ruff",
  "terraformls",
  "tflint",
  "yamlls",
  "dockerls",
  "solidity_ls_nomicfoundation",
  "glsl_analyzer",
}

-- vim.lsp.config("solidity_ls_nomicfoundation", {
--   default_config = {
--     cmd = { "nomicfoundation-solidity-language-server", "--stdio" },
--     filetypes = { "solidity" },
--     root_dir = lspconfig.util.find_git_ancestor,
--     single_file_support = true,
--   },
-- })

vim.lsp.config("pyright", {
  settings = {
    pyright = {
      -- Using Ruff's import organizer
      disableOrganizeImports = true,
      disableTaggedHints = true,
    },
    python = {
      analysis = {
        diagnosticSeverityOverrides = {
          -- https://github.com/microsoft/pyright/blob/main/docs/configuration.md#type-check-diagnostics-settings
          reportUndefinedVariable = "none",
        },
        -- Ignore all files for analysis to exclusively use Ruff for linting
        ignore = { "*" },
      },
    },
  },
})

vim.lsp.config("ruff", {
  capabilities = {
    textDocument = {
      publishDiagnostics = {
        tagSupport = {
          valueSet = { 2 },
        },
      },
    },
  },
  on_attach = function(client, _)
    client.server_capabilities.documentFormattingProvider = true
    client.server_capabilities.hoverProvider = false
    -- require("lsp.attach").on_attach(client, bufnr)
  end,
  init_options = {
    settings = {
      lint = {
        ignore = { "F403" },
      },
    },
  },
})

vim.lsp.enable(servers)
