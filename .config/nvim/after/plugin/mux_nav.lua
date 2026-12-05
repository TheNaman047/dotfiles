-- <C-h/j/k/l>: Neovim splits, then herdr / tmux / Rex panes at a split edge
-- (see lua/config/mux_nav.lua). Lives in after/plugin so it loads last and wins
-- over any plugin's own <C-h/j/k/l> mappings. The herdr side is vendored from
-- https://github.com/paulbkim-dev/vim-herdr-navigation:
--   herdr plugin install paulbkim-dev/vim-herdr-navigation

local nav = require("config.mux_nav").nav

for lhs, dir in pairs({ ["<C-h>"] = "left", ["<C-j>"] = "down", ["<C-k>"] = "up", ["<C-l>"] = "right" }) do
  vim.keymap.set("n", lhs, function()
    nav(dir)
  end, { silent = true, noremap = true, desc = "Navigate " .. dir .. " (vim/mux)" })
end
