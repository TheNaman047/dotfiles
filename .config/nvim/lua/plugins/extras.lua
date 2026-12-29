vim.pack.add({
  "https://github.com/smart-splits-nvim/smart-splits.nvim",
  "https://github.com/smart-splits-nvim/backend-tmux",
  "https://github.com/rawnly/smart-splits-backend-rex",
  "https://github.com/ibhagwan/smartyank.nvim",
  "https://github.com/smithbm2316/centerpad.nvim",
  "https://github.com/jtprogru/pack-ui.nvim",
  "https://github.com/MunifTanjim/nui.nvim",
  "https://github.com/vuki656/package-info.nvim",
  "https://github.com/tpope/vim-sleuth",
})

require("smart-splits").setup({
  move = { at_edge = vim.env.TMUX and "wrap" or "stop" },
  mux = {
    -- A tmux pane inside Rex inherits REX_BLOCK.
    backend = { "smart-splits-backend-tmux", "smart-splits-backend-rex" },
    warn_if_unusable = false,
  },
})
require "package-info".setup({})
require "smartyank".setup()

local opts = { noremap = true, silent = true }

vim.keymap.set("n", "<leader>v", "<cmd>PackStatus<cr>", { desc = "Plugin status" })
vim.keymap.set('n', '<leader>z', '<cmd>Centerpad<cr>', opts)
vim.keymap.set('n', '<leader>ns', '<cmd>lua require("package-info").show()<cr>', opts)
vim.keymap.set('n', '<leader>np', '<cmd>lua require("package-info").change_version()<cr>', opts)
