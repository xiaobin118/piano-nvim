vim.opt.runtimepath:prepend(vim.fn.getcwd())
vim.cmd("runtime plugin/piano.lua")
local piano = require("piano")
local log = {}
local function press(key)
  vim.api.nvim_feedkeys(vim.keycode(key), "mx", false)
end
local function expect(expected)
  assert(vim.deep_equal(log, expected), vim.inspect(log))
end
local config = {
  release_ms = 80,
  fn_octaves = true,
  on_press = function(n) table.insert(log, n) end,
  on_release = function(n) table.insert(log, -n) end,
}
piano.setup(config)
local restored = false
vim.keymap.set("n", "z", function() restored = true end, { buffer = true })
vim.cmd.PianoToggle()
press("z")
press("z")
press("x")
expect({ 60, -60, 62 })
assert(vim.wait(500, function() return #log == 4 end))
expect({ 60, -60, 62, -62 })
log = {}
press("<F1>")
press("q")
press(",")
press("<Esc>")
expect({ 24, -24 })
press("z")
assert(restored)
assert(vim.fn.maparg("x", "n") == "")
vim.cmd.PianoToggle()
vim.cmd("PianoOctave 9")
log = {}
press("]")
press("z")
vim.cmd.enew()
expect({ 108, -108 })
vim.cmd.PianoToggle()
log = {}
press("z")
vim.cmd.PianoPanic()
vim.wait(120)
assert(#log == 129 and log[1] == 108)
for i = 0, 127 do assert(log[i + 2] == -i) end
piano.disable()
print("piano-nvim tests passed")
