-- Let Vim take the key first; Neovim's Rex backend can hand it back at a split edge.
local vim_names = { vi = true, vim = true, nvim = true, view = true, vimdiff = true, nvimdiff = true }

local function foreground_is_vim(ctx)
	if not ctx.block_id then return false end
	local process = rex.block.call("com.superlogical.terminal", "process", { block_id = ctx.block_id })
	local foreground = process and process.foreground
	if not foreground then return false end
	local name = (foreground.name or ""):lower()
	local argv0 = ((foreground.argv0 or ""):match("[^/]+$") or ""):lower()
	return vim_names[name] or vim_names[argv0]
end

for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
	rex.bind("ctrl+" .. key, function(ctx)
		if foreground_is_vim(ctx) then return false end
		local before = rex.session.view({})
		if not before then return false end
		local after = rex.session.focus_direction({ direction = direction, wrap = false })
		-- At the outer edge, keep terminal shortcuts such as Ctrl+L.
		return after ~= nil and after.revision ~= before.revision
	end)
end
