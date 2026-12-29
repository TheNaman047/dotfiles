local splits = require("smart-splits")
for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  vim.keymap.set({ "n", "t" }, "<C-" .. key .. ">", splits["move_cursor_" .. dir], { desc = "Navigate " .. dir })
  vim.keymap.set({ "n", "t" }, "<M-" .. key .. ">", splits["resize_" .. dir], { desc = "Resize " .. dir })
end
