vim.pack.add({ "https://github.com/NickvanDyke/opencode.nvim" })

local api = vim.api
local ok, editor = pcall(require, "opencode.editor")
if not ok then
  vim.notify("Run :packupdate ++lockfile opencode.nvim and restart Neovim to enable OpenCode", vim.log.levels.WARN)
  return
end
local buf

local function window()
  return buf and api.nvim_buf_is_valid(buf) and vim.fn.bufwinid(buf) or -1
end

local function open(continue)
  local win = window()
  if win ~= -1 then
    api.nvim_set_current_win(win)
  else
    local start = not buf or not api.nvim_buf_is_valid(buf)
    if start then
      if vim.fn.executable("opencode") == 0 then
        vim.notify("OpenCode is missing from PATH", vim.log.levels.ERROR)
        return
      end
      buf = api.nvim_create_buf(false, false)
    end
    api.nvim_open_win(buf, true, { split = "right", win = -1, width = math.floor(vim.o.columns * 0.4) })
    if start then
      -- OpenCode picks the newest matching IDE lock; Claude has its own in the same directory.
      editor.update_lock()
      vim.fn.jobstart(continue and { "opencode", "--continue" } or { "opencode" }, { term = true })
      vim.bo[buf].bufhidden = "hide"
    end
    vim.wo.number = false
    vim.wo.relativenumber = false
    vim.wo.signcolumn = "no"
  end
  vim.cmd.startinsert()
  return buf
end

local function with_editor(action)
  local running = buf and api.nvim_buf_is_valid(buf)
  local target = open()
  if not target then return end
  if running and editor.has_client() then return action(target) end

  -- The first mention or shortcut must wait for the TUI handshake.
  local off
  off = editor.on("initialize", vim.schedule_wrap(function()
    if not off then return end
    off()
    off = nil
    if api.nvim_buf_is_valid(target) then action(target) end
  end))
  vim.defer_fn(function()
    if not off then return end
    off()
    off = nil
    if api.nvim_buf_is_valid(target) then
      vim.notify("OpenCode didn't connect to Neovim. See :checkhealth opencode", vim.log.levels.WARN)
    end
  end, 10000)
end

local function shortcut(keys)
  return function()
    with_editor(function(target) api.nvim_chan_send(vim.bo[target].channel, vim.keycode(keys)) end)
  end
end

local function mention(first, last)
  local paths = {}
  if vim.bo.filetype == "oil" then
    local oil = require("oil")
    local dir = oil.get_current_dir()
    if not dir then return end
    for line = first or vim.fn.line("."), last or vim.fn.line(".") do
      local entry = oil.get_entry_on_line(0, line)
      if entry and entry.type == "file" then
        table.insert(paths, vim.fs.joinpath(dir, entry.name))
      end
    end
    first, last = nil, nil
  elseif vim.bo.buftype == "" and vim.fn.filereadable(vim.fn.expand("%:p")) == 1 then
    if vim.bo.modified then
      return vim.notify("Save changes before mentioning this file in OpenCode", vim.log.levels.WARN)
    end
    paths[1] = api.nvim_buf_get_name(0)
  end
  if #paths == 0 then return vim.notify("Select a file on disk for OpenCode", vim.log.levels.WARN) end
  with_editor(function()
    for _, path in ipairs(paths) do require("opencode").mention(path, first, last) end
  end)
end

local function range()
  vim.go.operatorfunc = function() mention(vim.fn.line("'["), vim.fn.line("']")) end
  return "g@"
end

local function map(mode, key, action, desc, expr)
  vim.keymap.set(mode, "<leader>e" .. key, action, { desc = "OpenCode: " .. desc, expr = expr })
end

map("n", "c", function()
  local win = window()
  if win == -1 then
    open()
  elseif vim.fn.winnr("$") == 1 then
    vim.cmd.enew()
  else
    api.nvim_win_hide(win)
  end
end, "toggle")
map("n", "F", function() open() end, "focus")
map("n", "C", function() open(true) end, "continue")
map("n", "R", shortcut("<C-x>l"), "resume session")
map("n", "m", shortcut("<C-x>m"), "select model")
map("n", "n", shortcut("<C-x>n"), "new session")
map({ "n", "x" }, "x", shortcut("<C-p>"), "command palette")
map("n", "b", function() mention() end, "add current file")
map("x", "s", range, "send selection", true)
map({ "n", "x" }, "r", range, "add range", true)
map("n", "f", function() return range() .. "_" end, "add line", true)
map({ "n", "x" }, "a", function()
  return range() .. (vim.fn.mode() == "n" and "_" or "")
end, "ask about line or selection", true)

api.nvim_create_autocmd("FileType", {
  group = api.nvim_create_augroup("opencode_tree", { clear = true }),
  pattern = "oil",
  callback = function(ev)
    vim.keymap.set("n", "<leader>es", function() mention() end,
      { buffer = ev.buf, desc = "OpenCode: add file" })
  end,
})
