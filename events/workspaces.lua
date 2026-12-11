local wezterm = require('wezterm')
local act = wezterm.action
local mux = wezterm.mux

local M = {}

local NEW_ID = '__new__'

---@param window Window
---@return { id: string, label: string }[]
local function choices_for(window)
    local current = window:active_workspace()
    local names = mux.get_workspace_names()
    local choices = {}

    table.sort(names)

    for _, name in ipairs(names) do
        local marker = name == current and '● ' or '  '
        choices[#choices + 1] = { id = name, label = marker .. name }
    end

    choices[#choices + 1] = { id = NEW_ID, label = '  + new workspace' }

    return choices
end

---@param win Window
---@param pane Pane
---@param name string?
local function switch_to(win, pane, name)
    if name == nil or name == '' then
        return
    end
    win:perform_action(act.SwitchToWorkspace({ name = name }), pane)
end

---@param win Window
---@param pane Pane
---@param id string?
local function on_selected(win, pane, id)
    if id == NEW_ID then
        local prompt = act.PromptInputLine({
            description = 'New workspace name',
            action = wezterm.action_callback(switch_to),
        })
        win:perform_action(prompt, pane)
        return
    end

    if id ~= nil then
        win:perform_action(act.SwitchToWorkspace({ name = id }), pane)
    end
end

---@param window Window
---@param pane Pane
local function open_selector(window, pane)
    local selector = act.InputSelector({
        title = 'Switch Workspace',
        choices = choices_for(window),
        fuzzy = true,
        action = wezterm.action_callback(on_selected),
    })
    window:perform_action(selector, pane)
end

M.setup = function()
    wezterm.on('workspaces.switch', open_selector)
end

return M
