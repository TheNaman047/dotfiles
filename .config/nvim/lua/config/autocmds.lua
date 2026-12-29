local augroup = require("utils").augroup

-- close some filetypes with <q>
vim.api.nvim_create_autocmd("FileType", {
  group = augroup("close_with_q"),
  pattern = {
    "PlenaryTestPopup",
    "checkhealth",
    "dbout",
    "gitsigns-blame",
    "grug-far",
    "help",
    "lspinfo",
    "neotest-output",
    "neotest-output-panel",
    "neotest-summary",
    "notify",
    "qf",
    "spectre_panel",
    "startuptime",
    "tsplayground",
  },
  callback = function(event)
    vim.bo[event.buf].buflisted = false
    vim.schedule(function()
      vim.keymap.set("n", "q", function()
        vim.cmd("close")
        pcall(vim.api.nvim_buf_delete, event.buf, { force = true })
      end, {
        buffer = event.buf,
        silent = true,
        desc = "Quit buffer",
      })
    end)
  end,
})


-- Set filetype for .toml files
vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
  group = augroup("toml_filetype"),
  pattern = { "*.tomg-config*" },
  callback = function()
    vim.opt_local.filetype = "toml"
  end,
})


vim.api.nvim_create_autocmd("TermOpen", {
  group = augroup("term_keymaps"),
  callback = function(ev)
    vim.opt_local.spell = false
    vim.opt_local.cursorline = false
    vim.opt_local.colorcolumn = ""

    local map = function(lhs, rhs, o)
      o.buffer = ev.buf
      vim.keymap.set("t", lhs, rhs, o)
    end
    -- Match the executable because the cwd can also contain the app name.
    local cmd = vim.api.nvim_buf_get_name(ev.buf):match("//%d+:(%S+)") or ""
    local exe = vim.fs.basename(cmd)
    local agent = exe == "claude" or exe == "opencode"
    -- A double-Esc mapping delays every single Esc by timeoutlen.
    if not agent and exe ~= "lazygit" then
      map("<esc><esc>", "<c-\\><c-n>", { desc = "Enter Normal Mode" })
    end
    if agent then
      -- Closing only the split leaves a dead buffer when it was the last window.
      vim.api.nvim_create_autocmd("TermClose", {
        buffer = ev.buf,
        once = true,
        callback = vim.schedule_wrap(function()
          pcall(vim.api.nvim_buf_delete, ev.buf, { force = true })
        end),
      })
      vim.api.nvim_create_autocmd("BufEnter", {
        buffer = ev.buf,
        -- A window hop can pass through the terminal on its way elsewhere.
        callback = function()
          vim.schedule(function()
            if vim.api.nvim_get_current_buf() == ev.buf then vim.cmd.startinsert() end
          end)
        end,
      })
    end
    map("<c-_>", "<cmd>close<cr>", { desc = "which_key_ignore" })
  end,
})

-- The agents daemon outlives nvim, so background sessions (and their MCP node servers) linger.
-- Exact cwd match, not `--cwd` alone: that is a prefix filter and would catch nested projects.
vim.api.nvim_create_autocmd("VimLeavePre", {
  group = augroup("claude_stop_cwd_agents"),
  callback = function()
    if vim.fn.executable("claude") == 0 then return end
    local cwd = vim.fn.getcwd()
    local res = vim.system({ "claude", "agents", "--json", "--cwd", cwd }, { text = true }):wait(3000)
    if res.code ~= 0 then return end
    local ok, sessions = pcall(vim.json.decode, res.stdout)
    if not ok or type(sessions) ~= "table" then return end
    local worktrees = cwd .. "/.claude/worktrees/"
    for _, s in ipairs(sessions) do
      if s.kind == "background" and type(s.id) == "string"
        and (s.cwd == cwd or vim.startswith(s.cwd or "", worktrees)) then
        vim.system({ "claude", "stop", s.id }, { detach = true })
      end
    end
  end,
})
