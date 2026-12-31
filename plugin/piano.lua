-- SPDX-License-Identifier: GPL-3.0-or-later
if vim.g.loaded_piano_nvim then return end
vim.g.loaded_piano_nvim = true

local command = vim.api.nvim_create_user_command
command("PianoToggle", function() require("piano").toggle() end, {})
command("PianoPanic", function() require("piano").panic() end, {})
command("PianoOctave", function(args)
  require("piano").set_octave(tonumber(args.args))
end, { nargs = 1 })
