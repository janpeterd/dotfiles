return {
  {
    enabled = vim.g.jp_profile == 'dev',
    "mrcjkb/rustaceanvim",
    version = "^6", -- Recommended
    ft = "rust",
    config = function()
      vim.g.rustaceanvim = {
        tools = {
          float_win_config = {
            border = "rounded",
          },
        },
      }

      -- Overwride keybinds *only for Rust buffers*

      local bufnr = vim.api.nvim_get_current_buf()
      vim.keymap.set("n", "<leader>ca", function()
        vim.cmd.RustLsp "codeAction" -- supports rust-analyzer's grouping
      end, { desc = "[C]ode [A]ction (rustaceanvim)", silent = true, buffer = bufnr })
      vim.keymap.set(
        "n",
        "K", -- Override Neovim's built-in hover keymap with rustaceanvim's hover actions
        function()
          vim.cmd.RustLsp { "hover", "actions" }
        end,
        { silent = true, buffer = bufnr }
      )
      vim.keymap.set("n", "J", function()
        vim.cmd.RustLsp "joinLines"
      end, { silent = true, buffer = bufnr })
    end,
  },
}
