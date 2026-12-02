return {
  "mfussenegger/nvim-dap",
  recommended = true,
  desc = "Debugging support. Requires language specific adapters to be configured. (see lang extras)",

  dependencies = {
    "rcarriga/nvim-dap-ui",
    {
      "theHamsta/nvim-dap-virtual-text",
      opts = {},
    },
    {
      "mason-org/mason.nvim",
      opts = { ensure_installed = { "delve" } },
    },
    {
      "leoluz/nvim-dap-go",
      opts = {},
    },
    {
      "mfussenegger/nvim-dap-python",
      keys = {
        {
          "<leader>dPt",
          function()
            require("dap-python").test_method()
          end,
          desc = "Debug Method",
          ft = "python",
        },
        {
          "<leader>dPc",
          function()
            require("dap-python").test_class()
          end,
          desc = "Debug Class",
          ft = "python",
        },
      },
      config = function()
        require("dap-python").setup "debugpy-adapter"
      end,
    },
  },

  -- stylua: ignore
  keys = {
    { "<leader>dB", function() require("dap").set_breakpoint(vim.fn.input('Breakpoint condition: ')) end, desc = "Breakpoint Condition" },
    { "<leader>db", function() require("dap").toggle_breakpoint() end, desc = "Toggle Breakpoint" },
    { "<leader>da", function() require("dap").continue() end, desc = "Run with args" },
    { "<leader>dc", function() require("dap").continue() end, desc = "Run/Continue" },
    { "<leader>dC", function() require("dap").run_to_cursor() end, desc = "Run to Cursor" },
    { "<leader>dg", function() require("dap").goto_() end, desc = "Go to Line (No Execute)" },
    { "<leader>di", function() require("dap").step_into() end, desc = "Step Into" },
    { "<leader>dj", function() require("dap").down() end, desc = "Down" },
    { "<leader>dk", function() require("dap").up() end, desc = "Up" },
    { "<leader>dl", function() require("dap").run_last() end, desc = "Run Last" },
    { "<leader>do", function() require("dap").step_out() end, desc = "Step Out" },
    { "<leader>dO", function() require("dap").step_over() end, desc = "Step Over" },
    { "<leader>dP", function() require("dap").pause() end, desc = "Pause" },
    { "<leader>dr", function() require("dap").repl.toggle() end, desc = "Toggle REPL" },
    { "<leader>ds", function() require("dap").session() end, desc = "Session" },
    { "<leader>dt", function() require("dap").terminate() end, desc = "Terminate" },
    { "<leader>dw", function() require("dap.ui.widgets").hover() end, desc = "Widgets" },
  },

  config = function()
    local dap = require "dap"
    -- local dapui = require "dapui"

    -----------------------------------------------------------------------
    -- 1. ICON CONFIGURATION (Fixed for NvChad)
    -----------------------------------------------------------------------
    -- -- We define the signs manually instead of relying on LazyVim config
    -- local dap_signs = {
    --   DapBreakpoint = { text = "●", texthl = "DiagnosticError" },
    --   DapBreakpointCondition = { text = "", texthl = "DiagnosticWarn" },
    --   DapLogPoint = { text = ".>", texthl = "DiagnosticInfo" },
    --   DapStopped = { text = "▶", texthl = "DiagnosticWarn", linehl = "DapStoppedLine", numhl = "DapStoppedLine" },
    --   DapRejected = { text = "", texthl = "DiagnosticError" },
    -- }
    --
    -- for name, sign in pairs(dap_signs) do
    --   vim.fn.sign_define(name, sign)
    -- end

    -- Highlight for the line where execution has stopped
    vim.api.nvim_set_hl(0, "DapStoppedLine", { default = true, link = "Visual" })

    -----------------------------------------------------------------------
    -- 2. ADAPTER SETUP (With Timeout Fix)
    -----------------------------------------------------------------------
    -- Initialize dap-go
    require("dap-go").setup()

    -- CRITICAL FIX: Wrap the go adapter to inject a 30s timeout
    -- This prevents the debugger from exiting early on large codebases
    local original_go_adapter = dap.adapters.go
    dap.adapters.go = function(callback, config)
      original_go_adapter(function(adapter)
        adapter.options = adapter.options or {}
        adapter.options.initialize_timeout_sec = 120
        callback(adapter)
      end, config)
    end

    -----------------------------------------------------------------------
    -- 3. VSCODE LAUNCH.JSON SUPPORT
    -----------------------------------------------------------------------
    local vscode = require "dap.ext.vscode"
    local json = require "plenary.json"
    vscode.json_decode = function(str)
      return vim.json.decode(json.json_strip_comments(str))
    end
  end,
}
