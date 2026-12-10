vim.pack.add({
  "https://github.com/folke/snacks.nvim",
  "https://github.com/nvim-tree/nvim-web-devicons",
})

-- prefix: Dockerfile.dev, Makefile.local etc. fall back to the base name's icon
require("nvim-web-devicons").setup({ prefix = true })

local Snacks = require("snacks")

-- Rex speaks the kitty graphics protocol (it is Ghostty-based), but snacks.image
-- only recognises terminals by name: Rex answers XTVERSION with "rex …", and under
-- tmux snacks reads #{client_termname}, which is plain xterm-256color.
local function in_rex()
  if vim.env.TERM_PROGRAM == "rex" then
    return true
  end
  if vim.env.TMUX then
    local ok, out = pcall(vim.fn.system, { "tmux", "display-message", "-p", "#{client_termtype}" })
    return ok and out:lower():find("^rex") ~= nil
  end
  return false
end
if vim.env.SNACKS_GHOSTTY == nil and in_rex() then
  vim.env.SNACKS_GHOSTTY = "1"
end

-- snacks.image hard-codes `mmdc` for mermaid; bin/mmdc wraps mmdr instead, so
-- diagrams render without mermaid-cli's headless Chrome. Scoped to nvim's PATH.
vim.env.PATH = vim.fn.stdpath("config") .. "/bin:" .. vim.env.PATH

Snacks.setup({
  dim = { enabled = false },
  image = {
    enabled = true,
    -- float only: the buffer stays plain text (see markview removal, #14);
    -- images and ```mermaid blocks pop up while the cursor is on them.
    doc = { enabled = true, inline = false, float = true },
  },
  indent = { enabled = false },
  notifier = { enabled = true },
  picker = {
    enabled = true,
    matcher = {
      frecency = true,   -- rank frequent/recent files first, like fff
      cwd_bonus = true,  -- boost matches in the current dir
    },
    win = {
      input = {
        keys = {
          -- single Esc closes from both insert and normal mode
          ["<Esc>"] = { "close", mode = { "n", "i" } },
        },
      },
    },
  },
  quickfile = { enabled = false },
  statuscolumn = { enabled = false },
  terminal = { enabled = false },
})

-- stylua: ignore start
local keymaps = {
  { "<leader>gg", function() Snacks.lazygit() end,               desc = "Lazygit" },
  { "<leader>p",  function() Snacks.picker.files() end,          desc = "Find files" },
  { "<leader>l",  function() Snacks.picker.grep() end,           desc = "Live grep" },
  { "<leader>gb", function() Snacks.picker.buffers() end,        desc = "Buffers" },
  { "<leader>sh", function() Snacks.picker.help() end,           desc = "Help" },
  { "<leader>r",  function() Snacks.picker.resume() end,         desc = "Resume picker" },
  {
    "<leader>N",
    desc = "Neovim News",
    function()
      Snacks.win({
        file = vim.api.nvim_get_runtime_file("doc/news.txt", false)[1],
        width = 0.6,
        height = 0.6,
        wo = {
          spell = false,
          wrap = false,
          signcolumn = "yes",
          statuscolumn = " ",
          conceallevel = 3,
        },
      })
    end,
  }
}
-- stylua: ignore end
for _, m in ipairs(keymaps) do
  vim.keymap.set(m.mode or "n", m[1], m[2], { desc = m.desc })
end
