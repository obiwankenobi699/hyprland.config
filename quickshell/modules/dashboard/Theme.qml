pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: theme
    property var palette: ({})
    readonly property FileView themeFile: FileView {
        path: Quickshell.env("HOME") + "/.config/hypr/themes/current/dashboard.json"
        onLoaded: theme.palette = JSON.parse(text())
    }

    readonly property color bg: palette.bg || "#1d2021"
    readonly property color bg2: palette.bg2 || "#282828"
    readonly property color bg3: palette.bg3 || "#3c3836"
    readonly property color bg4: palette.bg4 || "#504945"
    readonly property color fg: palette.fg || "#ebdbb2"
    readonly property color gray: palette.gray || "#a89984"
    readonly property color green: palette.green || "#b8bb26"
    readonly property color orange: palette.orange || "#fe8019"
    readonly property color aqua: palette.aqua || "#83a598"
    readonly property color red: palette.red || "#fb4934"
    readonly property color yellow: palette.yellow || "#fabd2f"
    readonly property color surface: palette.surface || "#232526"
    readonly property color surfaceRaised: palette.surfaceRaised || "#2d2f30"
    readonly property color border: palette.border || "#504945"
    readonly property color focus: palette.focus || "#fabd2f"
    readonly property string ui: "Gabarito"
    readonly property string font:  "JetBrainsMono Nerd Font"
}
