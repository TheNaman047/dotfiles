vim.pack.add({ "https://github.com/rohit746/pdf-view.nvim" })

local pdf = require("pdf-view")
-- Rex supports Kitty graphics but isn't in pdf-view's terminal list.
local rex = vim.env.TERM_PROGRAM == "rex" or (vim.env.REX_BLOCK or "") ~= ""
pdf.setup({
  extensions = { "pdf" },
  protocol = rex and "kitty" or "auto",
  force = rex,
})

vim.api.nvim_create_autocmd("FileType", {
  group = require("utils").augroup("pdf_view"),
  pattern = "pdf-view",
  callback = function(ev)
    vim.keymap.set("n", "<leader>mp", function()
      local cmd = rex and vim.fn.executable("rex") == 1 and { "rex", "open" } or nil
      local _, err = vim.ui.open(pdf.get(ev.buf).path, { cmd = cmd })
      if err then vim.notify(err, vim.log.levels.ERROR) end
    end, { buffer = ev.buf, desc = "Open PDF externally" })
  end,
})
