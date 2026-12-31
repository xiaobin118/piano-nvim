-- SPDX-License-Identifier: GPL-3.0-or-later
-- Port of defaultxr/piano-mode, Copyright (C) 2016-2021 modula t.
local M = {}
local api = vim.api
local keys = {}
for row, start in pairs({ ["zsxdcvgbhnjm,l.;/"] = 0, ["q2w3er5t6y7ui9o0p[=]"] = 12 }) do
  for i = 1, #row do
    keys[row:sub(i, i)] = start + i - 1
  end
end

local defaults = {
  backend = "diagnostic",
  octave = 4,
  release_ms = 190,
  fn_octaves = false,
  layout = keys,
  on_press = function(note) api.nvim_echo({ { "Note on  " .. note } }, false, {}) end,
  on_release = function(note) api.nvim_echo({ { "Note off " .. note } }, false, {}) end,
}
local opts = vim.tbl_extend("force", {}, defaults)
local active, note, timer, sound

local function emit(callback, n)
  local ok, err = pcall(callback, n)
  if not ok then vim.notify(tostring(err), vim.log.levels.ERROR) end
end

local function cancel()
  if timer then
    if not timer:is_closing() then
      timer:stop()
      timer:close()
    end
    timer = nil
  end
end

local function release()
  cancel()
  local old = note
  note = nil
  if old then emit(sound.on_release, old) end
end

local function play(offset)
  local n = 12 * (opts.octave + 1) + offset
  if n > 127 or n < 0 then return end
  cancel()
  if n ~= note then
    release()
    note = n
    emit(sound.on_press, n)
  end
  -- A previous timeout may already be queued on Neovim's main loop.
  local pending
  pending = vim.defer_fn(function()
    if timer ~= pending then return end
    timer = nil
    release()
  end, opts.release_ms)
  timer = pending
end

function M.panic()
  cancel()
  note = nil
  if sound and sound.panic then return emit(sound.panic) end
  if opts.backend ~= "diagnostic" then return end
  for n = 0, 127 do emit(opts.on_release, n) end
end

function M.set_octave(value)
  assert(type(value) == "number" and value % 1 == 0, "Expected an integer octave")
  opts.octave = math.max(0, math.min(8, value))
  api.nvim_echo({ { "Octave " .. opts.octave } }, false, {})
  return opts.octave
end

function M.disable()
  if not active then return end
  local state = active
  active = nil
  api.nvim_del_augroup_by_id(state.group)
  if api.nvim_buf_is_loaded(state.buf) then
    api.nvim_buf_call(state.buf, function()
      for lhs, entry in pairs(state.maps) do
        local current = vim.fn.maparg(lhs, "n", false, true)
        if current.callback == entry.callback then
          vim.keymap.del("n", lhs, { buffer = state.buf })
          if entry.previous.buffer == 1 then vim.fn.mapset("n", false, entry.previous) end
        end
      end
    end)
  end
  release()
  if sound.close then emit(sound.close) end
  sound = nil
end

function M.enable()
  if active then return end
  if opts.backend == "diagnostic" then
    sound = { on_press = opts.on_press, on_release = opts.on_release }
  else
    sound = require("piano." .. opts.backend)(opts[opts.backend])
  end
  local buf = api.nvim_get_current_buf()
  local group = api.nvim_create_augroup("PianoNvimSession", {})
  active = { buf = buf, group = group, maps = {} }
  local function bind(lhs, callback)
    local previous = vim.fn.maparg(lhs, "n", false, true)
    vim.keymap.set("n", lhs, callback, { buffer = buf, nowait = true, desc = "Piano mode" })
    active.maps[lhs] = { previous = previous, callback = callback }
  end
  local ok, err = pcall(function()
    for key, offset in pairs(opts.layout) do
      bind(key, function() play(offset) end)
    end
    for key in ("afk'148-"):gmatch(".") do
      if not opts.layout[key] then bind(key, function() end) end
    end
    bind("<M-[>", function() M.set_octave(opts.octave - 1) end)
    bind("<M-]>", function() M.set_octave(opts.octave + 1) end)
    if opts.fn_octaves then
      for i = 1, 9 do bind("<F" .. i .. ">", function() M.set_octave(i - 1) end) end
    end
    for _, key in ipairs({ "<Esc>", "<CR>", "<C-g>" }) do bind(key, M.disable) end
    api.nvim_create_autocmd({ "BufLeave", "BufUnload" }, {
      buffer = buf, group = group, callback = M.disable,
    })
    api.nvim_create_autocmd("FocusLost", { group = group, callback = release })
    api.nvim_create_autocmd("VimLeavePre", { group = group, callback = M.disable })
  end)
  if not ok then
    M.disable()
    error(err)
  end
end

function M.toggle()
  if active then M.disable() else M.enable() end
end

function M.setup(config)
  local next_opts = vim.tbl_extend("force", defaults, config or {})
  assert(vim.tbl_contains({ "diagnostic", "supercollider", "winmm" }, next_opts.backend),
    "Unknown piano backend")
  assert(type(next_opts.release_ms) == "number" and next_opts.release_ms > 0
    and next_opts.release_ms % 1 == 0, "release_ms must be a positive integer")
  assert(type(next_opts.octave) == "number" and next_opts.octave % 1 == 0
    and next_opts.octave >= 0 and next_opts.octave <= 8, "octave must be 0..8")
  assert(type(next_opts.on_press) == "function" and type(next_opts.on_release) == "function")
  for key, offset in pairs(next_opts.layout) do
    assert(type(key) == "string" and vim.fn.strchars(key) == 1, "Expected single-character keys")
    assert(type(offset) == "number" and offset % 1 == 0, "Expected integer offsets")
  end
  M.disable()
  opts = next_opts
end

return M
