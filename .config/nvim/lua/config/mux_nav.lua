-- Seamless <C-h/j/k/l> navigation between Neovim splits and multiplexer panes:
-- move between Neovim splits, and at a split edge hand off to the surrounding
-- multiplexer (herdr, tmux or Rex) so focus crosses into its neighbouring pane.
-- Used by after/plugin/mux_nav.lua (normal mode) and the TermOpen autocmd
-- (terminal mode). The multiplexer side must pass <C-hjkl> through when nvim is
-- in front: herdr via the vim-herdr-navigation plugin, tmux via
-- vim-tmux-navigator, Rex via the ctrl+hjkl functions in ~/.config/rex/init.lua.

local M = {}

local wincmds = { left = "h", down = "j", up = "k", right = "l" }
local tmux_cmds = { left = "Left", down = "Down", up = "Up", right = "Right" }

local function set(name)
  local v = vim.env[name]
  return v ~= nil and v ~= ""
end

function M.nav(dir)
  local prev = vim.api.nvim_get_current_win()
  vim.cmd("wincmd " .. wincmds[dir])
  if vim.api.nvim_get_current_win() ~= prev then
    return
  end
  -- At a split edge. Innermost multiplexer first: tmux or herdr inside Rex
  -- leaves REX_BLOCK set too.
  if set("HERDR_PANE_ID") then
    local herdr = set("HERDR_BIN_PATH") and vim.env.HERDR_BIN_PATH or "herdr"
    -- Target this pane explicitly: `--current` resolves to the server's
    -- globally focused pane, which is not necessarily the one we are in.
    vim.fn.system({ herdr, "pane", "focus", "--direction", dir, "--pane", vim.env.HERDR_PANE_ID })
  elseif set("TMUX") then
    pcall(vim.cmd, "TmuxNavigate" .. tmux_cmds[dir])
  elseif set("REX_BLOCK") and vim.fn.executable("rex") == 1 then
    -- -s with the pane's ID scopes to the session that holds this pane.
    vim.system({ "rex", "focus", "-s", vim.env.REX_BLOCK, dir })
  end
end

return M
