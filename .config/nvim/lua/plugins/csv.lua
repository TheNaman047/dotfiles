vim.pack.add({ "https://github.com/hat0uma/csvview.nvim" })

local csv = require("csvview")
csv.setup({
  view = { display_mode = "border" },
  keymaps = {
    jump_next_field_start = { "<Tab>", mode = { "n", "x" } },
    jump_prev_field_start = { "<S-Tab>", mode = { "n", "x" } },
  },
})

vim.api.nvim_create_autocmd("FileType", {
  group = require("utils").augroup("csv_view"),
  pattern = { "csv", "tsv" },
  callback = function(ev)
    vim.keymap.set("n", "<leader>mc", "<cmd>CsvViewToggle<cr>", { buffer = ev.buf, desc = "Toggle CSV table" })
    csv.enable(ev.buf)
  end,
})
