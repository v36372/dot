assert(vim.v.errmsg == "", vim.v.errmsg)
assert(package.loaded["v36372.plugins.keymaps"], "dotfiles config did not load")

local ft = vim.filetype.match({ filename = "example.mdx" })
assert(ft == "mdx" and vim.treesitter.language.get_lang(ft) == "markdown")
local formatters = require("conform").formatters_by_ft
assert(vim.deep_equal(formatters[ft], formatters.markdown), "MDX should use the Markdown formatters")

local hint = vim.lsp.inlay_hint
local filter = { bufnr = 0 }
local before = hint.is_enabled(filter)
local toggle = vim.fn.maparg("<Space>i", "n", false, true).callback
toggle()
assert(hint.is_enabled(filter) ~= before, "inlay hints did not toggle")
toggle()
assert(hint.is_enabled(filter) == before)

local accept = require("blink.cmp.config").keymap["<C-y>"]
assert(accept and accept[1] == "select_and_accept", "Ctrl+Y should accept completion")
print("NVIM_SETUP_OK")
