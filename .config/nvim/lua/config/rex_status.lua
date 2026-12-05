-- Relay the Program Status Protocol (OSC 7501) from :terminal programs to Rex, so
-- Claude Code running inside nvim still drives Rex's status, notifications and
-- titles. nvim swallows OSC sequences from its terminals and never answers
-- Claude's `OSC 7501 ; ?` probe, so without this Claude doesn't report at all.
-- https://www.superlogical.com/rex/docs/build/program-status

if (vim.env.REX_BLOCK or "") == "" or not vim.api.nvim_ui_send then
  return
end

local PREFIX = "\27]7501;"
local ST = "\27\\"
local group = vim.api.nvim_create_augroup("rex_program_status", { clear = true })
local reported = {} -- buf -> { title = <7501 title key, decoded> }
local last_buf, sent_title

-- Rex labels a pane by its terminal title and falls back to the foreground
-- process (nvim here). Mirror the reporting program's title so the pane reads
-- as Claude, preferring the terminal in the current window.
local function sync_title()
  local buf = vim.api.nvim_get_current_buf()
  if not reported[buf] then
    buf = last_buf
  end
  local title
  if buf and reported[buf] and vim.api.nvim_buf_is_valid(buf) then
    title = vim.b[buf].term_title
    -- Until the program sets a title, b:term_title is the term:// buffer name.
    if not title or title == "" or title:find("^term://") then
      title = reported[buf].title
    end
  end
  title = (title or ""):gsub("%c", "")
  if title == (sent_title or "") then
    return
  end
  sent_title = title ~= "" and title or nil
  vim.api.nvim_ui_send("\27]2;" .. title .. ST)
end

local function decode_title(seq)
  local b64 = seq:match("[;:]title=([^:]*)")
  if not b64 then
    return nil
  end
  local ok, text = pcall(vim.base64.decode, b64)
  return ok and text or nil
end

vim.api.nvim_create_autocmd("TermRequest", {
  group = group,
  desc = "Answer OSC 7501 probes and forward reports to Rex",
  callback = function(ev)
    local seq = ev.data.sequence
    if seq:sub(1, #PREFIX) ~= PREFIX then
      return
    end
    if seq == PREFIX .. "?" then
      local chan = vim.bo[ev.buf].channel
      if chan ~= 0 then
        vim.api.nvim_chan_send(chan, PREFIX .. "?" .. ST)
      end
      return
    end
    local rec = reported[ev.buf] or {}
    -- Only root-record reports (no id) carry the program's own title.
    if not seq:find("[;:]id=") then
      rec.title = decode_title(seq) or rec.title
    end
    reported[ev.buf] = rec
    last_buf = ev.buf
    vim.api.nvim_ui_send(seq .. ST)
    sync_title()
    -- The program often retitles just after reporting; there is no event for it.
    vim.defer_fn(sync_title, 500)
  end,
})

vim.api.nvim_create_autocmd("BufEnter", {
  group = group,
  callback = function()
    if next(reported) then
      sync_title()
    end
  end,
})

-- Rex clears records when the pane's own process (nvim) exits, not the program
-- inside a terminal buffer, so drop them when that buffer's job ends.
vim.api.nvim_create_autocmd("TermClose", {
  group = group,
  callback = function(ev)
    if not reported[ev.buf] then
      return
    end
    reported[ev.buf] = nil
    if last_buf == ev.buf then
      last_buf = next(reported)
    end
    vim.api.nvim_ui_send(PREFIX .. "state=clear" .. ST)
    sync_title()
  end,
})
