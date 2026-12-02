-- Run from the repo root: luajit tests/rex-pane-navigation.lua
local bindings, before, after, request = {}, { revision = 1 }, { revision = 2 }, nil
local foreground = { name = "fish", argv0 = "-fish" }
local ctx = { block_id = "pane" }
rex = {
	bind = function(key, action) bindings[key] = action end,
	block = {
		call = function(creator, method, args)
			assert(creator == "com.superlogical.terminal" and method == "process" and args.block_id == ctx.block_id)
			return { foreground = foreground }
		end,
	},
	session = {
		view = function() return before end,
		focus_direction = function(args)
			request = args
			return after
		end,
	},
}
dofile("home/.config/rex/v36372/keymaps.lua")
dofile("home/.config/rex/v36372/smart_splits.lua")

for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
	assert(bindings["ctrl+s>" .. key] == "pane.focus", "prefixed focus remains unconditional")
	assert(bindings["ctrl+" .. key](ctx) == true)
	assert(request.direction == direction and request.wrap == false)
end

local right = bindings["ctrl+l"]
request = nil
foreground = { name = "nvim" }
assert(right(ctx) == false and request == nil, "Neovim gets the key before Rex")
foreground = { name = "wrapper", argv0 = "/some/path/NVIM" }
assert(right(ctx) == false and request == nil, "also recognize Vim by its argv0")
foreground = nil
assert(right(ctx) == true, "no foreground process: try moving focus")
assert(right({}) == true, "no target block: try moving focus without a process lookup")
after = before
assert(right(ctx) == false, "no neighbor: pass Ctrl+L through")
after = nil
assert(right(ctx) == false, "focus call failed: pass Ctrl+L through")
before, request = nil, nil
assert(right(ctx) == false and request == nil, "no view: pass through without moving focus")
print("Rex pane navigation checks passed")
