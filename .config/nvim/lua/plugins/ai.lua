vim.pack.add({
  "https://github.com/coder/claudecode.nvim",
})

require("claudecode").setup({
  terminal = {
    provider = "native",
    split_side = "right",
    split_width_percentage = 0.4,
  },
  diff_opts = {
    layout = "vertical",
    open_in_new_tab = false,
  },
})

local function cc(desc) return { noremap = true, silent = true, desc = desc } end

vim.keymap.set("n", "<leader>ac", "<cmd>ClaudeCode<cr>", cc("Claude: toggle"))
vim.keymap.set("n", "<leader>af", "<cmd>ClaudeCodeFocus<cr>", cc("Claude: focus"))
vim.keymap.set("n", "<leader>ar", "<cmd>ClaudeCode --resume<cr>", cc("Claude: resume"))
vim.keymap.set("n", "<leader>aC", "<cmd>ClaudeCode --continue<cr>", cc("Claude: continue"))
-- Agent view lists every project's sessions by default; --cwd scopes it to nvim's cwd
vim.keymap.set("n", "<leader>aa", function()
  vim.cmd("ClaudeCode agents --cwd " .. vim.fn.shellescape(vim.fn.getcwd()))
end, cc("Claude: agent view (cwd only)"))
vim.keymap.set("n", "<leader>am","<cmd>ClaudeCodeSelectModel<cr>", cc("Claude: select model"))

vim.keymap.set("n", "<leader>ab", "<cmd>ClaudeCodeAdd %<cr>", cc("Claude: add current file"))
vim.keymap.set("v", "<leader>as", "<cmd>ClaudeCodeSend<cr>", cc("Claude: send selection"))
vim.keymap.set("n", "<leader>ad", "<cmd>ClaudeCodeDiffDeny<cr>", cc("Claude: deny diff"))
vim.keymap.set("n", "<leader>aq", "<cmd>ClaudeCodeCloseAllDiffs<cr>", cc("Claude: close all diffs"))

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("claudecode_tree", { clear = true }),
  pattern = "oil",
  callback = function(args)
    vim.keymap.set({ "n", "v" }, "<leader>as", "<cmd>ClaudeCodeTreeAdd<cr>",
      { buffer = args.buf, noremap = true, silent = true, desc = "Claude: add file(s)" })
  end,
})

require("plugins.opencode")
