local wezterm = require('wezterm')
local mux = wezterm.mux

local M = {}

M.setup = function()
    wezterm.on('gui-startup', function(cmd)
        local _, _, window = mux.spawn_window(cmd or {})
        window:gui_window():maximize()
    end)

    wezterm.on('gui-attached', function()
        for _, window in ipairs(mux.all_windows()) do
            local gui_win = window:gui_window()
            if gui_win then
                gui_win:maximize()
            end
        end
    end)
end

return M
