-- Leave the standalone Neovim mappings alone.
if not vim.env.REX_BLOCK or vim.env.REX_BLOCK == "" then
	return
end

local splits = require("smart-splits")
splits.setup({
	move = { at_edge = "stop" },
	mux = { backend = "smart-splits-backend-rex" },
})

for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
	vim.keymap.set("n", "<C-" .. key .. ">", splits["move_cursor_" .. direction], {
		desc = "Navigate " .. direction .. " (Neovim/Rex)",
	})
end
