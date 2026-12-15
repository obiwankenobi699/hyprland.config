return function()
    -- Intel is the primary renderer; NVIDIA remains available for per-app offload.
    hl.env("AQ_DRM_DEVICES", "/dev/dri/card1:/dev/dri/card0")

    hl.env("XCURSOR_THEME", require("themes.current.palette").cursor)
    hl.env("XCURSOR_SIZE", "24")
    hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")

    hl.env("GDK_BACKEND", "wayland,x11")
    hl.env("QT_QPA_PLATFORM", "wayland;xcb")
    hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
    hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
    hl.env("SDL_VIDEODRIVER", "wayland")
    hl.env("CLUTTER_BACKEND", "wayland")
    hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
    hl.env("MOZ_ENABLE_WAYLAND", "1")
    hl.env("_JAVA_AWT_WM_NONREPARENTING", "1")
end
