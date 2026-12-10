local Terminal = require("toggleterm.terminal").Terminal

-- Well above the ids <leader>nt hands out; Terminal:new returns an existing
-- terminal by id even when it is hidden, so an overlap would hijack this float.
local PREVIEW_ID = 99

local preview = nil

-- The saved file itself, so relative image paths resolve and --watch follows
-- later saves; a temp copy only when the buffer has unsaved edits.
local function source()
  local file = vim.api.nvim_buf_get_name(0)
  if file ~= "" and not vim.bo.modified and vim.uv.fs_stat(file) then
    return file, nil
  end
  local tmp = vim.fn.tempname() .. ".md"
  vim.fn.writefile(vim.api.nvim_buf_get_lines(0, 0, -1, false), tmp)
  return tmp, tmp
end

local function command(file)
  return "mdfried --watch " .. vim.fn.shellescape(file)
end

-- nvim's :terminal drops kitty graphics, so mdfried there falls back to
-- half-block images. A tmux popup passes them through (allow-passthrough).
local function open_popup(file, tmp)
  vim.system({
    "tmux", "display-popup", "-E", "-w", "85%", "-h", "85%",
    "-d", vim.fn.getcwd(), command(file),
  }, {}, function()
    if tmp then
      vim.schedule(function() vim.fn.delete(tmp) end)
    end
  end)
end

local function open_float(file, tmp)
  -- The window may already be gone (:q) while mdfried is still running.
  if preview then
    preview:shutdown()
    preview = nil
  end

  preview = Terminal:new({
    id = PREVIEW_ID,
    cmd = command(file),
    hidden = true, -- keep it out of <leader>t / ToggleTermToggleAll
    direction = "float",
    close_on_exit = true,
    display_name = "mdfried",
    float_opts = {
      width = math.floor(vim.o.columns * 0.85),
      height = math.floor(vim.o.lines * 0.85),
    },
    on_exit = function(term)
      if tmp then
        vim.fn.delete(tmp)
      end
      -- on_exit is async, so a newer preview may already own the global.
      if preview == term then
        preview = nil
      end
    end,
  })
  preview:open()
end

local function toggle_preview()
  if preview and preview:is_open() then
    preview:shutdown()
    preview = nil
    return
  end
  if vim.fn.executable("mdfried") == 0 then
    vim.notify("mdfried not found on PATH", vim.log.levels.ERROR)
    return
  end
  local file, tmp = source()
  if vim.env.TMUX then
    open_popup(file, tmp)
  else
    open_float(file, tmp)
  end
end

vim.keymap.set("n", "<leader>mv", toggle_preview, { desc = "Toggle markdown preview (mdfried)" })
