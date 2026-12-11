local wezterm = require('wezterm')

local M = {}

local ICON_WORKSPACE = wezterm.nerdfonts.md_monitor_dashboard

M.setup = function()
    wezterm.on('update-status', function(window, _pane)
        window:set_right_status(
            wezterm.format({
                { Foreground = { Color = '#fab387' } },
                { Background = { Color = 'rgba(0, 0, 0, 0.4)' } },
                { Attribute = { Intensity = 'Bold' } },
                { Text = ICON_WORKSPACE .. '  ' .. window:active_workspace() },
                'ResetAttributes',
            })
        )
    end)
end

return M
