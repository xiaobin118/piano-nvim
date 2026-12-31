-- SPDX-License-Identifier: GPL-3.0-or-later
local ffi = require("ffi")
assert(ffi.os == "Windows", "winmm requires Windows")
ffi.cdef[[
  unsigned int __stdcall midiOutOpen(void **, unsigned int, uintptr_t, uintptr_t, unsigned int);
  unsigned int __stdcall midiOutShortMsg(void *, unsigned int);
  unsigned int __stdcall midiOutClose(void *);
]]
local midi = ffi.load("winmm")
local function check(code)
  assert(code == 0, "Windows MIDI output error " .. code)
end

return function(config)
  local cfg = vim.tbl_extend("force", { device = -1, program = 0, velocity = 80 }, config or {})
  assert(cfg.device >= -1 and cfg.device <= 65535 and cfg.device % 1 == 0, "Invalid MIDI device")
  assert(cfg.program >= 0 and cfg.program <= 127 and cfg.program % 1 == 0, "Invalid MIDI program")
  assert(cfg.velocity >= 1 and cfg.velocity <= 127 and cfg.velocity % 1 == 0, "Invalid MIDI velocity")
  local out = ffi.new("void *[1]")
  check(midi.midiOutOpen(out, cfg.device, 0, 0, 0))
  local function send(status, key, value)
    check(midi.midiOutShortMsg(out[0], status + key * 256 + value * 65536))
  end
  local ok, err = pcall(send, 0xC0, cfg.program, 0)
  if not ok then
    midi.midiOutClose(out[0])
    error(err)
  end
  return {
    on_press = function(n) send(0x90, n, cfg.velocity) end,
    on_release = function(n) send(0x80, n, 0) end,
    panic = function() send(0xB0, 120, 0) end,
    close = function() check(midi.midiOutClose(out[0])) end,
  }
end
