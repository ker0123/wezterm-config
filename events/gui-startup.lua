local wezterm = require('wezterm')
local mux = wezterm.mux

local M = {}

M.setup = function()
   wezterm.on('gui-startup', function(cmd)
   end)

   wezterm.on('gui-attached', function()
   end)
end

return M
