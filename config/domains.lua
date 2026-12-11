local platform = require('utils.platform')

---@type Config
local options = {
    -- ref: https://wezfurlong.org/wezterm/config/lua/SshDomain.html
    ssh_domains = {
        {
            name = 'ker0123@kers.site',
            username = 'ker0123',
            remote_address = 'kers.site',
            multiplexing = 'None',
            default_prog = { 'bash', '-l' },
            assume_shell = 'Posix',
        },
    },

    -- ref: https://wezfurlong.org/wezterm/multiplexing.html#unix-domains
    unix_domains = {
        {
            name = 'unix',
        },
    },
    default_domain = 'unix',
    default_gui_startup_args = { 'connect', 'unix' },

    -- ref: https://wezfurlong.org/wezterm/config/lua/WslDomain.html
    wsl_domains = {},
}

return options
