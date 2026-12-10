local Terminal = require("toggleterm.terminal").Terminal

-- Well above the ids <leader>nt hands out; Terminal:new returns an existing
-- terminal by id even when it is hidden, so an overlap would hijack this float.
local PREVIEW_ID = 99

local preview = nil

-- The saved file itself, so relative links and images resolve; a temp copy
-- only when the buffer has unsaved edits.
local function source()
  local file = vim.api.nvim_buf_get_name(0)
  if file ~= "" and not vim.bo.modified and vim.uv.fs_stat(file) then
    return file, nil
  end
  local tmp = vim.fn.tempname() .. ".md"
  vim.fn.writefile(vim.api.nvim_buf_get_lines(0, 0, -1, false), tmp)
  return tmp, tmp
end

local function open_preview()
  if vim.fn.executable("mdcat") == 0 then
    vim.notify("mdcat not found on PATH", vim.log.levels.ERROR)
    return
  end

  -- The window may already be gone (:q) while mdcat is still running.
  if preview then
    preview:shutdown()
    preview = nil
  end

  local file, tmp = source()
  local width = math.floor(vim.o.columns * 0.85)
  local height = math.floor(vim.o.lines * 0.85)

  preview = Terminal:new({
    id = PREVIEW_ID,
    -- --theme auto misdetects the background inside nvim's PTY.
    cmd = string.format(
      "mdcat --paginate --theme %s --columns %d %s",
      vim.o.background == "light" and "light" or "dark",
      math.max(width - 4, 40),
      vim.fn.shellescape(file)
    ),
    hidden = true, -- keep it out of <leader>t / ToggleTermToggleAll
    direction = "float",
    close_on_exit = true,
    display_name = "mdcat",
    float_opts = { width = width, height = height },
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
  else
    open_preview()
  end
end

vim.keymap.set("n", "<leader>mv", toggle_preview, { desc = "Toggle markdown preview (mdcat)" })
