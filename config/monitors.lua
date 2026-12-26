return function()
    hl.monitor({
        output = "eDP-1",
        -- The AUO panel is 8-bit and does not advertise VRR. Prefer 60 Hz for
        -- lower power usage; 144.15 Hz remains available when needed.
        mode = "1920x1080@60",
        position = "0x0",
        scale = 1,
    })

    local function configure_hdmi()
        -- Use the driver's timing, including the optional Z24i EDID override.
        local monitor = hl.get_monitor("HDMI-A-1")
        local fallback = monitor and monitor.description == ""
            and monitor.width == 1024 and monitor.height == 768
        hl.monitor({
            output = "HDMI-A-1",
            mode = "preferred",
            position = "1920x0",
            scale = fallback and 0.8 or 1,
            transform = 1,
        })
    end

    configure_hdmi()
    hl.on("monitor.added", function()
        -- Wait until the connector has its selected mode before checking scale.
        hl.timer(configure_hdmi, { timeout = 500, type = "oneshot" })
    end)

    -- Keep unlisted dock, projector, and replacement displays usable without
    -- overriding the tuned rules above.
    hl.monitor({
        output = "",
        mode = "preferred",
        position = "auto-right",
        scale = 1,
    })
end
