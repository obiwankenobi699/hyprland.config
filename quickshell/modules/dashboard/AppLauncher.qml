import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import "."

Rectangle {
    id: launcher
    property bool active: false
    property bool showAll: false
    property var sessions: []
    signal requestClose()

    signal requestDiagnostics()
    readonly property string scripts: Quickshell.env("HOME") + "/.config/hypr/scripts/"
    property var projects: []
    property var shortcuts: []
    property int mode: 0
    readonly property var modes: ["Apps", "Projects", "Actions", "Shortcuts"]
    readonly property var preferred: ["zen browser", "kitty", "code - oss", "dolphin", "obsidian",
        "neovim", "figma", "vesktop", "okular", "vlc media player", "spotify", "btop++", "yazi file manager"]
    onActiveChanged: {
        if (active) {
            searchField.clear();
            Qt.callLater(() => appsGrid.positionViewAtBeginning());
        }
    }
    readonly property var actions: [
        {name: "View diagnostics", page: "diagnostics"},
        {name: "Agent monitor", command: ["kitty", "-e", scripts + "cc-monitor.sh"]},
        {name: "Search shortcuts", page: "shortcuts"},
        {name: "Display modes", command: [scripts + "display-mode.sh", "menu"]},
        {name: "Toggle power profile", command: [scripts + "toggle-profile.sh"]},
        {name: "Choose wallpaper", command: ["waypaper"]},
        {name: "Choose lock wallpaper", command: [scripts + "lock-wallpaper-select.sh"]},
        {name: "Check desktop health", command: ["kitty", "--hold", "-e", scripts + "health-check.sh"]},
        {name: "System update", command: ["kitty", "--class", "system-maintenance", "-e", scripts + "system-update.sh"]}
    ].concat(["Development", "Research", "Monitoring", "Communication", "Focus"].map(
        (name, i) => ({name: "Workspace " + (i + 1) + " · " + name, command: [scripts + "workspace-profile.sh", name]})))
    readonly property var results: {
        const query = searchField.text.trim().toLowerCase();
        const entries = mode === 1 ? projects : mode === 2 ? actions : shortcuts;
        return entries.filter(item => item.name.toLowerCase().includes(query));
    }

    function selectMode(index) {
        mode = index;
        searchField.clear();
        focusSearch();
    }

    function activate(entry) {
        if (!entry || mode === 3) return;
        if (entry.page === "diagnostics") {
            requestDiagnostics();
        } else if (entry.page === "shortcuts") {
            selectMode(3);
        } else {
            Quickshell.execDetached(entry.command);
            requestClose();
        }
    }

    Process {
        id: projectRead
        command: [launcher.scripts + "projects.sh", "--details"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    launcher.projects = JSON.parse(text).map(item => ({
                        name: item.path.replace(Quickshell.env("HOME"), "~") + "  ·  " + item.info,
                        command: ["kitty", "-e", launcher.scripts + "cc-tmux.sh", "", item.path]
                    }));
                } catch (e) { launcher.projects = []; }
            }
        }
    }
    Process {
        id: shortcutRead
        command: ["lua", launcher.scripts + "shortcuts.lua"]
        stdout: StdioCollector {
            onStreamFinished: launcher.shortcuts = text.trim().split("\n").filter(Boolean)
                .map(row => ({name: row.replace("\t", "    ·    ")}))
        }
    }
    readonly property bool browsingProjects: active && mode === 1
    readonly property bool browsingShortcuts: active && mode === 3
    onBrowsingProjectsChanged: if (browsingProjects) projectRead.running = true
    onBrowsingShortcutsChanged: if (browsingShortcuts) shortcutRead.running = true

    Process {
        id: sessionRead
        command: ["tmux", "list-sessions", "-F", "#{session_name}"]
        stdout: StdioCollector {
            onStreamFinished: {
                const names = text.split("\n").filter(name => name.length > 0);
                if (names.join("\n") !== launcher.sessions.join("\n"))
                    launcher.sessions = names;
            }
        }
    }
    Timer {
        interval: 5000
        running: launcher.active
        repeat: true
        triggeredOnStart: true
        onTriggered: sessionRead.running = true
    }

    function runTool(script) {
        Quickshell.execDetached(["kitty", "-e", "bash", Quickshell.env("HOME") + "/.config/hypr/scripts/" + script]);
        launcher.requestClose();
    }

    component WorkButton: Button {
        id: workButton
        property bool selected: false
        Layout.fillWidth: true
        implicitHeight: 38
        focusPolicy: Qt.StrongFocus
        background: Rectangle {
            radius: 8
            color: workButton.selected ? Theme.yellow : workButton.down || workButton.hovered ? Theme.bg3 : Theme.bg2
            Behavior on color { ColorAnimation { duration: 100 } }
            border.color: workButton.activeFocus ? Theme.fg : workButton.selected ? Theme.yellow : Theme.bg3
            border.width: workButton.activeFocus ? 2 : 1
        }
        contentItem: Text {
            text: workButton.text
            color: workButton.selected ? Theme.bg : Theme.fg
            font.family: Theme.ui
            font.bold: workButton.selected
            font.pixelSize: 15
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }

    radius: 18
    color: Theme.surface
    border.color: Theme.border
    border.width: 1

    function focusSearch() {
        searchField.forceActiveFocus();
        searchField.selectAll();
    }

    function launch(entry) {
        if (!entry)
            return;
        entry.execute();
        launcher.requestClose();
    }

    function appRank(entry) {
        const name = entry.name.toLowerCase();
        for (let index = 0; index < preferred.length; index++) {
            if (name === preferred[index] || (preferred[index] === "figma" && name.startsWith("figma ")))
                return index;
        }
        return preferred.length;
    }

    ScriptModel {
        id: appsModel
        values: {
            const query = searchField.text.trim().toLowerCase();
            if (launcher.mode !== 0) return [];
            return DesktopEntries.applications.values
                .filter(entry => {
                    if (entry.noDisplay)
                        return false;
                    if (!query)
                        return launcher.showAll || launcher.appRank(entry) < launcher.preferred.length;
                    const haystack = [entry.name, entry.genericName, entry.comment, entry.id]
                        .join(" ").toLowerCase();
                    return haystack.includes(query);
                })
                .sort((a, b) => {
                    const rankDifference = launcher.appRank(a) - launcher.appRank(b);
                    return rankDifference || a.name.localeCompare(b.name);
                });
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Text {
                Layout.fillWidth: true
                text: "Workbench"
                color: Theme.fg
                font.family: Theme.ui
                font.pixelSize: 26
                font.bold: true
            }
            WorkButton {
                Layout.fillWidth: false
                implicitWidth: 90
                text: "Agents"
                onClicked: launcher.runTool("cc-tmux.sh")
            }
            WorkButton {
                Layout.fillWidth: false
                implicitWidth: 104
                text: "Review diff"
                onClicked: {
                    Quickshell.execDetached(["bash", launcher.scripts + "cc-diffpanel.sh"]);
                    launcher.requestClose();
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: launcher.modes
                WorkButton {
                    required property int index
                    required property string modelData
                    text: modelData
                    selected: launcher.mode === index
                    onClicked: launcher.selectMode(index)
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            visible: launcher.sessions.length > 0
            ComboBox {
                id: sessionPicker
                Layout.fillWidth: true
                model: launcher.sessions
                Accessible.name: "Running tmux session"
                font.family: Theme.font
                font.pixelSize: 12
                palette.button: Theme.bg2
                palette.base: Theme.bg2
                palette.text: Theme.fg
                palette.buttonText: Theme.fg
                palette.highlight: Theme.orange
                palette.highlightedText: Theme.bg
            }
            WorkButton {
                Layout.fillWidth: false
                implicitWidth: 90
                text: "Resume"
                enabled: sessionPicker.currentIndex >= 0
                onClicked: {
                    Quickshell.execDetached(["kitty", "-e", "tmux", "attach-session", "-t", "=" + sessionPicker.currentText]);
                    launcher.requestClose();
                }
            }
        }

        TextField {
            id: searchField
            Layout.fillWidth: true
            implicitHeight: 46
            leftPadding: 42
            rightPadding: 78
            placeholderText: "Search " + launcher.modes[launcher.mode].toLowerCase() + "…"
            Accessible.name: placeholderText
            color: Theme.fg
            placeholderTextColor: Theme.gray
            selectionColor: Theme.orange
            selectedTextColor: Theme.bg
            font.pixelSize: 16
            font.family: Theme.ui
            focus: launcher.active

            onTextChanged: Qt.callLater(() => {
                appsGrid.currentIndex = -1;
                appsGrid.positionViewAtBeginning();
            })

            background: Rectangle {
                radius: 12
                color: Theme.bg2
                border.width: 1
                Text {
                    anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                    text: "Ctrl K"
                    color: Theme.gray
                    font.family: Theme.font
                    font.pixelSize: 11
                }
                border.color: searchField.activeFocus ? Theme.focus : Theme.bg3
                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 14
                    anchors.verticalCenter: parent.verticalCenter
                    text: "󰍉"
                    color: searchField.activeFocus ? Theme.orange : Theme.gray
                    font.family: Theme.font
                    font.pixelSize: 16
                }
            }

            Keys.onDownPressed: {
                if (launcher.mode && resultList.count) {
                    resultList.currentIndex = 0;
                    resultList.forceActiveFocus();
                } else if (appsGrid.count > 0) {
                    appsGrid.currentIndex = 0;
                    appsGrid.forceActiveFocus();
                }
            }
            Keys.onReturnPressed: launcher.mode ? launcher.activate(launcher.results[0]) : launcher.launch(appsModel.values[0])
            Keys.onEnterPressed: launcher.mode ? launcher.activate(launcher.results[0]) : launcher.launch(appsModel.values[0])
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
                id: resultList
                visible: launcher.mode !== 0
                anchors.fill: parent
                clip: true
                spacing: 4
                model: visible ? launcher.results : []
                ScrollBar.vertical: ScrollBar {}
                Keys.onReturnPressed: launcher.activate(launcher.results[currentIndex])
                Keys.onEnterPressed: launcher.activate(launcher.results[currentIndex])
                delegate: ItemDelegate {
                    id: result
                    required property var modelData
                    width: resultList.width - 10
                    height: 44
                    onClicked: launcher.activate(modelData)
                    background: Rectangle {
                        radius: 8
                        color: result.hovered || (resultList.activeFocus && result.ListView.isCurrentItem)
                            ? Theme.bg4 : Theme.bg2
                    }
                    contentItem: Text {
                        text: result.modelData.name
                        textFormat: Text.PlainText
                        color: Theme.fg
                        font.family: Theme.font
                        font.pixelSize: 12
                        elide: Text.ElideMiddle
                        verticalAlignment: Text.AlignVCenter
                    }
                }
            }

            GridView {
                id: appsGrid
                visible: launcher.mode === 0
                anchors.fill: parent
                clip: true
                model: appsModel
                readonly property int columnCount: Math.max(2, Math.floor(width / 145))
                cellWidth: width / columnCount
                cellHeight: !launcher.showAll && !searchField.text.trim() && count > 0
                    ? Math.max(108, Math.min(164, Math.floor(height / Math.ceil(count / columnCount))))
                    : 116
                boundsBehavior: Flickable.StopAtBounds
                keyNavigationWraps: true
                highlightMoveDuration: 100
                currentIndex: -1

                ScrollBar.vertical: ScrollBar {
                    policy: appsGrid.contentHeight > appsGrid.height ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
                    contentItem: Rectangle {
                        implicitWidth: 4
                        radius: 2
                        color: Theme.bg4
                    }
                }

                delegate: Button {
                    id: appButton
                    required property var modelData
                    width: appsGrid.cellWidth - 8
                    height: appsGrid.cellHeight - 8
                    x: 4
                    y: 4
                    text: modelData.name
                    focusPolicy: Qt.StrongFocus
                    onClicked: launcher.launch(modelData)

                    background: Rectangle {
                        radius: 12
                        color: appButton.down ? Theme.bg4
                            : appButton.hovered || appButton.activeFocus ? Theme.surfaceRaised
                            : Theme.bg2
                        Behavior on color { ColorAnimation { duration: 100 } }
                        border.width: appButton.activeFocus ? 2 : 0
                        border.color: Theme.focus
                    }

                    contentItem: ColumnLayout {
                        spacing: 10
                        Item { Layout.fillHeight: true }

                        Item {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.preferredWidth: 46
                            Layout.preferredHeight: 46

                            Text {
                                anchors.centerIn: parent
                                visible: !appIcon.visible
                                text: appButton.modelData.name.slice(0, 1).toUpperCase()
                                color: Theme.aqua
                                font.family: Theme.font
                                font.pixelSize: 30
                            }
                            Image {
                                id: appIcon
                                anchors.fill: parent
                                visible: source.toString().length > 0 && status === Image.Ready
                                source: appButton.modelData.icon
                                    ? Quickshell.iconPath(appButton.modelData.icon, true)
                                    : ""
                                sourceSize.width: 46
                                sourceSize.height: 46
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                smooth: true
                            }
                        }
                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: appButton.modelData.name
                            color: Theme.fg
                            font.family: Theme.ui
                            font.pixelSize: 15
                            maximumLineCount: 2
                            wrapMode: Text.Wrap
                            elide: Text.ElideRight
                        }
                        Item { Layout.fillHeight: true }
                    }
                }

                Keys.onReturnPressed: launcher.launch(appsModel.values[currentIndex])
                Keys.onEnterPressed: launcher.launch(appsModel.values[currentIndex])
            }

            Column {
                anchors.centerIn: parent
                visible: launcher.mode ? !launcher.results.length : !appsModel.values.length
                spacing: 8
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "󰅙"
                    color: Theme.gray
                    font.family: Theme.font
                    font.pixelSize: 30
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: projectRead.running && launcher.mode === 1 ? "Reading projects…" : "No matches"
                    color: Theme.gray
                    font.family: Theme.font
                    font.pixelSize: 12
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Text {
                Layout.fillWidth: true
                text: searchField.text.trim() ? (launcher.mode ? launcher.results.length : appsModel.values.length) + " matches"
                    : launcher.mode ? launcher.modes[launcher.mode] : launcher.showAll ? "All apps" : "Favorites"
                font.family: Theme.ui
                font.pixelSize: 14
                color: Theme.gray
            }
            WorkButton {
                visible: launcher.mode === 0 && !searchField.text.trim()
                Layout.fillWidth: false
                implicitWidth: 120
                text: launcher.showAll ? "Favorites" : "All apps"
                onClicked: {
                    launcher.showAll = !launcher.showAll;
                    Qt.callLater(() => appsGrid.positionViewAtBeginning());
                }
            }
        }
    }
}
