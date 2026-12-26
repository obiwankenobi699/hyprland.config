return function(home, programs)
    local main_mod = "SUPER"
    local exec = function(command)
        return hl.dsp.exec_cmd(command)
    end
    local function register(description, keys, dispatcher, flags)
        flags = flags or {}
        flags.description = description
        hl.bind(keys, dispatcher, flags)
    end
    local function bind(description, keys, dispatcher, flags)
        register(description, main_mod .. " + " .. keys, dispatcher, flags)
    end

    bind("Terminal", "T", exec(programs.terminal))
    bind("App launcher", "R", exec(programs.menu))
    bind("Dolphin", "E", exec(programs.file_manager))
    bind("Zen browser", "B", exec(programs.browser))
    bind("Save and copy area", "S", exec(programs.screenshot))
    bind("Notifications", "N", exec("swaync-client -t"))
    register("Dismiss notifications", main_mod .. " + SHIFT + N", exec("swaync-client -d"))
    bind("Wallpaper", "W", exec("waypaper"))
    register("Lock wallpaper", main_mod .. " + SHIFT + W", exec(home .. "/.config/hypr/scripts/lock-wallpaper-select.sh"))

    bind("Close window", "Q", hl.dsp.window.close())
    bind("Fullscreen", "F", hl.dsp.window.fullscreen({ action = "toggle" }))
    bind("Pseudo tiling", "P", hl.dsp.window.pseudo({ action = "toggle" }))
    register("Toggle split", main_mod .. " + CTRL + V", hl.dsp.layout("togglesplit"))
    bind("Terminal", "Return", exec(programs.terminal))
    bind("Float window", "Space", hl.dsp.window.float({ action = "toggle" }))
    bind("Scratchpad", "grave", hl.dsp.workspace.toggle_special("scratchpad"))
    register("Swap split", main_mod .. " + SHIFT + V", hl.dsp.layout("swapsplit"))
    bind("Clipboard history", "V", exec(home .. "/.config/hypr/scripts/clipboard.sh picker"))
    register("Send to scratchpad", main_mod .. " + SHIFT + grave", hl.dsp.window.move({
        workspace = "special:scratchpad",
        follow = false,
    }))

    for key, direction in pairs({ left = "l", right = "r", up = "u", down = "d" }) do
        bind("Focus " .. key, key, hl.dsp.focus({ direction = direction }))
    end

    for key, direction in pairs({ H = "l", L = "r", K = "u", J = "d" }) do
        register("Move " .. key, main_mod .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = direction }))
    end

    for key, delta in pairs({ H = { x = -40, y = 0 }, L = { x = 40, y = 0 }, K = { x = 0, y = -40 }, J = { x = 0, y = 40 } }) do
        register("Resize 40px " .. key, main_mod .. " + CTRL + " .. key, hl.dsp.window.resize({ x = delta.x, y = delta.y, relative = true }), { repeating = true })
    end

    for key, delta in pairs({ H = { x = -10, y = 0 }, L = { x = 10, y = 0 }, K = { x = 0, y = -10 }, J = { x = 0, y = 10 } }) do
        register("Resize 10px " .. key, main_mod .. " + ALT + " .. key, hl.dsp.window.resize({ x = delta.x, y = delta.y, relative = true }), { repeating = true })
    end

    for i = 1, 10 do
        local key = i == 10 and "0" or tostring(i)
        bind("Workspace " .. i, key, hl.dsp.focus({ workspace = tostring(i) }))
        register("Send to workspace " .. i, main_mod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = tostring(i) }))
    end

    local media = {
        ["XF86AudioRaiseVolume"] = "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+",
        ["XF86AudioLowerVolume"] = "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-",
        ["XF86AudioMute"] = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle",
        ["XF86MonBrightnessUp"] = "brightnessctl set 5%+",
        ["XF86MonBrightnessDown"] = "brightnessctl set 5%-",
    }
    for key, command in pairs(media) do
        register(command:match("brightnessctl") and "Adjust brightness" or "Adjust audio", key, exec(command), { repeating = true })
    end

    register("Copy area", main_mod .. " + SHIFT + S", exec("grimblast copy area"))
    register("Save screen", main_mod .. " + CTRL + S", exec("grimblast save screen"))
    bind("List displays", "O", exec("wlr-randr"))
    bind("Choose lock screen", "L", exec(home .. "/.config/hypr/scripts/lock-screen.sh"))
    register("Lock now", main_mod .. " + ESCAPE", exec("hyprlock"))
    register("Logout menu", main_mod .. " + SHIFT + ESCAPE", exec("wlogout --css " .. home .. "/.config/hypr/themes/current/wlogout.css"))
    register("Exit Hyprland", main_mod .. " + SHIFT + E", hl.dsp.exit())

    bind("Dashboard", "D", exec("qs ipc call dashboard toggle"))
    bind("Shortcut viewer", "C", exec("kitty --class cheatsheet -e nvim +HyprCheat"))
    bind("System update", "U", exec("kitty --class system-maintenance -e " .. home .. "/.config/hypr/scripts/system-update.sh"))
    register("Power profile", main_mod .. " + SHIFT + P", exec(home .. "/.config/hypr/scripts/toggle-profile.sh"))
    register("Power profile", main_mod .. " + ALT + P", exec(home .. "/.config/hypr/scripts/toggle-profile.sh"))
    register("Standard display", main_mod .. " + CTRL + 1", exec(home .. "/.config/hypr/scripts/display-mode.sh standard"))
    register("Black and white", main_mod .. " + CTRL + 2", exec(home .. "/.config/hypr/scripts/display-mode.sh bw"))
    register("Display modes", main_mod .. " + SHIFT + M", exec(home .. "/.config/hypr/scripts/display-mode.sh menu"))
    register("Fan max or auto", main_mod .. " + SHIFT + F", exec(home .. "/.config/hypr/scripts/fan-max.sh"))
    register("Agent monitor", main_mod .. " + SHIFT + A", exec("kitty -o background_opacity=1.0 --class cc-monitor -e " .. home .. "/.config/hypr/scripts/cc-monitor.sh"))
    register("Review diff", main_mod .. " + SHIFT + G", exec(home .. "/.config/hypr/scripts/cc-diffpanel.sh"))
    register("Agent cockpit", main_mod .. " + SHIFT + D", exec("kitty -o background_opacity=1.0 -e " .. home .. "/.config/hypr/scripts/cc-tmux.sh"))
    register("Workspace overview", main_mod .. " + TAB", exec(home .. "/.config/hypr/quickshell/modules/overview/toggle.sh"))
    register("Calculator", "XF86Calculator", exec("qalculate-gtk"))
    register("Float window", "Insert", hl.dsp.window.float({ action = "toggle" }))
    local picker = home .. "/.config/hypr/scripts/theme-switch.py"
    register("Theme picker (OMEN)", "XF86Launch2", exec(picker))
    register("Theme picker", main_mod .. " + SHIFT + T", exec(picker))

    register("Drag window", main_mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
    register("Resize window", main_mod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
end
