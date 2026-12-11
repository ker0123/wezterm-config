local wezterm = require('wezterm')
local platform = require('utils.platform')
local act = wezterm.action

local mod = {}

-- named after the key position, not the actual key name:
-- MAIN:     main modifier (win: Ctrl, mac: Cmd)
-- MAIN_BTM: main + the other modifier on the bottom row (win: Alt, mac: Ctrl)
-- MAIN_UP:  main + Shift on the row above
if platform.is_mac then
    mod.MAIN = 'SUPER'
    mod.MAIN_BTM = 'SUPER|CTRL'
    mod.MAIN_UP = 'SUPER|SHIFT'
elseif platform.is_win or platform.is_linux then
    mod.MAIN = 'CTRL' -- to not conflict with Windows key shortcuts
    mod.MAIN_BTM = 'CTRL|ALT'
    mod.MAIN_UP = 'CTRL|SHIFT'
end

-- key to enter/leave a modal key table.
-- CTRL+G would read nicer, but it is `abort` in readline/zsh and in many TUIs,
-- and binding it here would steal it from every pane, not just the locked one.
local LOCK_KEY = { key = 'l', mods = mod.MAIN_BTM }

-- modes are mutually exclusive: clear the stack first, so that only the global
-- `keys` and the active mode are in effect (no leaking into a previous mode)
local function enter_mode(name, timeout_milliseconds)
    local args = { name = name, one_shot = false }
    if timeout_milliseconds then
        args.timeout_milliseconds = timeout_milliseconds
    end
    return act.Multiple({ act.ClearKeyTableStack, act.ActivateKeyTable(args) })
end

-- stylua: ignore
---@type Key[]
local keys = {
    -- misc/useful --
    { key = 'F1',  mods = 'NONE',   action = act.ActivateCopyMode },
    { key = 'F2',  mods = 'NONE',   action = act.ActivateCommandPalette },
    { key = 'F3',  mods = 'NONE',   action = act.ShowLauncher },
    { key = 'F11', mods = 'NONE',   action = act.ToggleFullScreen },
    { key = 'F12', mods = 'NONE',   action = act.ShowDebugOverlay },
    { key = 'f',   mods = mod.MAIN, action = act.Search({ CaseInSensitiveString = '' }) },
    {
        key = 'u',
        mods = mod.MAIN_BTM,
        action = wezterm.action.QuickSelectArgs({
            label = 'open url',
            patterns = {
                '\\((https?://\\S+)\\)',
                '\\[(https?://\\S+)\\]',
                '\\{(https?://\\S+)\\}',
                '<(https?://\\S+)>',
                '\\bhttps?://\\S+[)/a-zA-Z0-9-]+'
            },
            action = wezterm.action_callback(function(window, pane)
                local url = window:get_selection_text_for_pane(pane)
                wezterm.log_info('opening: ' .. url)
                wezterm.open_with(url)
            end),
        }),
    },

    -- copy/paste --
    { key = 'c', mods = mod.MAIN_UP,  action = act.CopyTo('Clipboard') },
    { key = 'v', mods = mod.MAIN_UP,  action = act.PasteFrom('Clipboard') },

    -- tabs --
    -- tabs: spawn+close
    { key = 't', mods = mod.MAIN,     action = act.SpawnTab('DefaultDomain') },
    { key = 'w', mods = mod.MAIN,     action = act.CloseCurrentTab({ confirm = false }) },

    -- tabs: navigation
    { key = '[', mods = 'ALT',        action = act.ActivateTabRelative(-1) },
    { key = ']', mods = 'ALT',        action = act.ActivateTabRelative(1) },
    { key = '[', mods = mod.MAIN_BTM, action = act.MoveTabRelative(-1) },
    { key = ']', mods = mod.MAIN_BTM, action = act.MoveTabRelative(1) },

    -- tab: title
    { key = 'r', mods = 'ALT',        action = act.EmitEvent('tabs.manual-update-tab-title') },

    -- workspaces: title
    {
        key = 'r',
        mods = 'ALT|SHIFT',
        action = act.PromptInputLine({
            description = 'Enter new name for workspace',
            action = wezterm.action_callback(function(window, _pane, line)
                if line and line ~= '' then
                    wezterm.mux.rename_workspace(window:active_workspace(), line)
                end
            end),
        }),
    },

    -- panes --
    -- panes: split panes
    {
        key = [[/]],
        mods = 'ALT',
        action = act.SplitVertical({ domain = 'CurrentPaneDomain' }),
    },
    {
        key = [[\]],
        mods = 'ALT',
        action = act.SplitHorizontal({ domain = 'CurrentPaneDomain' }),
    },

    -- panes: zoom+close pane
    { key = 'Escape', mods = 'SHIFT', action = act.TogglePaneZoomState },
    { key = 'w',      mods = 'ALT',   action = act.CloseCurrentPane({ confirm = false }) },

    -- panes: navigation
    { key = 'k',      mods = 'ALT',   action = act.ActivatePaneDirection('Up') },
    { key = 'j',      mods = 'ALT',   action = act.ActivatePaneDirection('Down') },
    { key = 'h',      mods = 'ALT',   action = act.ActivatePaneDirection('Left') },
    { key = 'l',      mods = 'ALT',   action = act.ActivatePaneDirection('Right') },
    {
        key = 'p',
        mods = 'ALT',
        action = act.PaneSelect({ alphabet = '1234567890', mode = 'SwapWithActiveKeepFocus' }),
    },

    -- key-tables --
    -- resize panes
    {
        key = 'p',
        mods = mod.MAIN_BTM,
        action = enter_mode('resize_pane', 3000),
    },
    -- lock: disable every wezterm shortcut, all keys go straight to the shell
    {
        key = LOCK_KEY.key,
        mods = LOCK_KEY.mods,
        action = enter_mode('lock'),
    },
}

-- rebind every entry of `keys` inside the lock table as "send it to the pane",
-- so that all wezterm shortcuts pass through; keys without a binding in `keys`
-- already pass through untouched
local function make_lock_table()
    local t = {}
    for _, k in ipairs(keys) do
        local mods = k.mods or 'NONE'
        if mods ~= 'LEADER' then
            t[#t + 1] = {
                key = k.key,
                mods = mods,
                action = act.SendKey({ key = k.key, mods = mods }),
            }
        end
    end
    -- leaving the mode: same key as entering, overrides the entry generated above.
    -- NOTE: the leader is matched before any key table, so it still swallows the
    -- next key while locked; drop `leader` if you don't use LEADER bindings.
    t[#t + 1] = { key = LOCK_KEY.key, mods = LOCK_KEY.mods, action = 'PopKeyTable' }
    return t
end

-- stylua: ignore
---@type table<string, Key[]>
local key_tables = {
    resize_font = {
        { key = 'k',      action = act.IncreaseFontSize },
        { key = 'j',      action = act.DecreaseFontSize },
        { key = 'r',      action = act.ResetFontSize },
        { key = 'Escape', action = 'PopKeyTable' },
        { key = 'q',      action = 'PopKeyTable' },
    },
    resize_pane = {
        { key = 'k',      action = act.AdjustPaneSize({ 'Up', 1 }) },
        { key = 'j',      action = act.AdjustPaneSize({ 'Down', 1 }) },
        { key = 'h',      action = act.AdjustPaneSize({ 'Left', 1 }) },
        { key = 'l',      action = act.AdjustPaneSize({ 'Right', 1 }) },
        { key = 'Escape', action = 'PopKeyTable' },
        { key = 'q',      action = 'PopKeyTable' },
    },
    lock = make_lock_table(),
}

---@type MouseBinding[]
local mouse_bindings = {
    -- Ctrl-click will open the link under the mouse cursor
    {
        event = { Up = { streak = 1, button = 'Left' } },
        mods = 'CTRL',
        action = act.OpenLinkAtMouseCursor,
    },
}

---@type Config
return {
    disable_default_key_bindings = true,
    -- disable_default_mouse_bindings = true,
    leader = { key = 'Space', mods = mod.MAIN_BTM },
    keys = keys,
    key_tables = key_tables,
    mouse_bindings = mouse_bindings,
}
