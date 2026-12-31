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
local server = assert(vim.uv.new_udp())
assert(server:bind("127.0.0.1", 0))
local packets = {}
server:recv_start(function(err, data)
  assert(not err, err)
  if data then table.insert(packets, data) end
end)
piano.setup({ backend = "supercollider", supercollider = { port = server:getsockname().port } })
piano.enable()
press("n") -- A4, 440 Hz
press("n")
press("z")
piano.panic()
press("x")
piano.disable()
assert(vim.wait(1000, function() return #packets >= 6 end), vim.inspect(packets))
server:recv_stop()
server:close()
local prefix = "/s_new\0\0,siiisfsf\0\0\0default\0"
assert(packets[1]:sub(1, 28) == prefix, vim.inspect(packets))
assert(packets[1]:sub(41) == "freq\0\0\0\0\67\220\0\0amp\0\61\204\204\205")
local function node(i) return packets[i]:sub(29, 32) end
local function gate(i)
  return "/n_set\0\0,isi\0\0\0\0" .. node(i) .. "gate\0\0\0\0\0\0\0\0"
end
assert(packets[2] == gate(1))
assert(node(1) ~= node(3))
assert(packets[4] == "/n_free\0,i\0\0" .. node(3))
assert(packets[6] == gate(5))
assert(not pcall(piano.setup, { backend = "missing" }))
print("piano-nvim tests passed")
