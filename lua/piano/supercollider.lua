-- SPDX-License-Identifier: GPL-3.0-or-later
local ffi = require("ffi")
local function osc_string(s)
  return s .. string.rep("\0", 4 - #s % 4)
end

-- OSC numbers are 32-bit, big endian.
local function word(kind, value)
  local bytes = ffi.string(ffi.new(kind .. "[1]", value), 4)
  if ffi.abi("le") then return bytes:reverse() end
  return bytes
end

-- Keep IDs outside the normal low range used by sclang.
local id = 1000000 + (vim.uv.os_getpid() % 100000) * 10000
return function(config)
  local cfg = vim.tbl_extend("force", {
    host = "127.0.0.1", port = 57110, instrument = "default", amp = 0.1,
  }, config or {})
  assert(type(cfg.instrument) == "string" and cfg.instrument ~= "" and not cfg.instrument:find("%z"),
    "Invalid SynthDef name")
  assert(cfg.port >= 1 and cfg.port <= 65535 and cfg.port % 1 == 0, "Invalid UDP port")
  assert(cfg.amp >= 0 and cfg.amp <= 1, "amp must be between 0 and 1")
  local socket = assert(vim.uv.new_udp())
  local ok, err = pcall(function()
    assert(socket:bind("0.0.0.0", 0))
    assert(socket:connect(cfg.host, cfg.port))
  end)
  if not ok then
    socket:close()
    error(err)
  end
  local function send(packet)
    -- Send synchronously so note-off is submitted even during VimLeavePre.
    assert(socket:try_send(packet, nil, nil))
  end

  local nodes = {}
  local function stop(n, force)
    if not nodes[n] then return end
    local node = word("int32_t", nodes[n])
    if force then
      send(osc_string("/n_free") .. osc_string(",i") .. node)
    else
      send(osc_string("/n_set") .. osc_string(",isi") .. node .. osc_string("gate") .. word("int32_t", 0))
    end
    nodes[n] = nil
  end
  return {
    on_press = function(n)
      id = id + 1
      local freq = 440 * 2 ^ ((n - 69) / 12)
      send(osc_string("/s_new") .. osc_string(",siiisfsf") .. osc_string(cfg.instrument)
        .. word("int32_t", id) .. string.rep("\0", 8) -- add to head of root group
        .. osc_string("freq") .. word("float", freq) .. osc_string("amp") .. word("float", cfg.amp))
      nodes[n] = id
    end,
    on_release = stop,
    panic = function()
      for n in pairs(nodes) do stop(n, true) end
    end,
    close = function() socket:close() end,
  }
end
