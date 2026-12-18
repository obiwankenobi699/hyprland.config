import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "."

Item {
    id: sp
    implicitHeight: col.implicitHeight
    required property DiagnosticsService diagnostics

    function value(key, localKey) {
        if (diagnostics.error) return diagnostics.fallback[localKey] ?? -1;
        const metric = diagnostics.health.metrics[key];
        return metric && metric.available && metric.value !== null ? Math.round(metric.value) : -1;
    }
    readonly property int cpu: value("cpu.usage", "cpu")
    readonly property int ram: value("ram.usage", "ram")
    readonly property int temp: value("thermal.cpu_temperature", "temp")
    readonly property int batt: value("battery.charge", "batt")
    readonly property int disk: value("storage.disk_usage", "disk")
    readonly property string up: diagnostics.error ? (diagnostics.fallback.up || "—")
        : Math.floor(diagnostics.uptime / 3600) + "h " + Math.floor(diagnostics.uptime / 60) % 60 + "m"
    readonly property string insight: {
        if (diagnostics.error) return diagnostics.error;
        if (cpu < 0 || ram < 0 || disk < 0)
            return "Collecting live system data...";
        if (disk >= 95)
            return "Action needed: disk space is critically low";
        if (temp < 0) return "Temperature unavailable";
        if (temp >= 85)
            return "Watch thermal load: system temperature is high";
        if (ram >= 90)
            return "Memory pressure is high: close unused applications";
        if (cpu >= 90)
            return "Heavy CPU load detected: check active applications";
        if (batt > 0 && batt <= 20)
            return "Battery is low: connect the charger soon";
        return "System stable";
    }
    signal requestDiagnostics()

    ColumnLayout {
        id: col
        anchors.fill: parent
        spacing: 14

        Item { Layout.fillHeight: true }
        Text {
            visible: sp.height > 180
            text: "System"
            font.family: Theme.ui
            font.pixelSize: 19
            font.bold: true
            color: Theme.fg
        }
        RowLayout {
            Layout.fillWidth: true
            Ring { Layout.fillWidth: true; value: Math.max(0, sp.cpu) / 100; center: sp.cpu < 0 ? "—" : sp.cpu + "%"; label: "CPU"; accent: Theme.green }
            Ring { Layout.fillWidth: true; value: Math.max(0, sp.ram) / 100; center: sp.ram < 0 ? "—" : sp.ram + "%"; label: "RAM"; accent: Theme.aqua }
            Ring { Layout.fillWidth: true; value: Math.max(0, sp.disk) / 100; center: sp.disk < 0 ? "—" : sp.disk + "%"; label: "DISK"; accent: Theme.orange }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            MiniStat { icon: "󰔏"; value: sp.temp < 0 ? "—" : sp.temp + "°C"; accent: Theme.orange }
            MiniStat { icon: "󰁹"; value: sp.batt < 0 ? "—" : sp.batt + "%"; accent: Theme.yellow }
            Item { Layout.fillWidth: true }
            MiniStat { icon: "󰅐"; value: sp.up; accent: Theme.green }
            Button {
                id: healthButton
                text: sp.diagnostics.error ? "OFFLINE  ›" : "HEALTH  ›"
                focusPolicy: Qt.StrongFocus
                onClicked: sp.requestDiagnostics()
                background: Rectangle {
                    color: "transparent"
                    border.width: healthButton.activeFocus ? 1 : 0
                    border.color: Theme.orange
                    radius: 4
                }
                contentItem: Text {
                    text: healthButton.text
                    color: Theme.orange
                    font.family: Theme.font
                    font.pixelSize: 11
                    font.bold: true
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
            }
        }
    }

    component MiniStat: RowLayout {
        property string icon: ""
        property string value: ""
        property color accent: Theme.green
        spacing: 6
        Text { text: icon; color: accent; font.family: Theme.font; font.pixelSize: 14 }
        Text { text: value; color: Theme.fg; font.family: Theme.font; font.pixelSize: 13; font.bold: true }
    }
}
