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
local reported = {}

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
    reported[ev.buf] = true
    vim.api.nvim_ui_send(seq .. ST)
  end,
})

-- Rex clears records when the pane's own process (nvim) exits, not the program
-- inside a terminal buffer, so drop them when that buffer's job ends.
vim.api.nvim_create_autocmd("TermClose", {
  group = group,
  callback = function(ev)
    if reported[ev.buf] then
      reported[ev.buf] = nil
      vim.api.nvim_ui_send(PREFIX .. "state=clear" .. ST)
    end
  end,
})
