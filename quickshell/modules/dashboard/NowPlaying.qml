import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Services.Mpris
import "."

Item {
    id: np
    implicitHeight: 60
    property bool active: true

    readonly property var player: Mpris.players.values.find(p => p.isPlaying)
        || Mpris.players.values[0] || null
    readonly property string artist: player ? player.trackArtist : ""
    readonly property string title: player ? player.trackTitle || player.identity : ""
    readonly property string artUrl: player ? player.trackArtUrl : ""
    readonly property bool hasPlayer: player !== null

    // ── Active player ──
    Rectangle {
        anchors.fill: parent
        radius: 12
        color: Theme.bg2
        visible: np.hasPlayer
        RowLayout {
            anchors { fill: parent; leftMargin: 12; rightMargin: 10 }
            spacing: 12
            // album art (with glyph fallback)
            Rectangle {
                Layout.preferredWidth: 40
                Layout.preferredHeight: 40
                radius: 8
                color: Theme.bg3
                clip: true
                Image {
                    anchors.fill: parent
                    source: np.artUrl
                    visible: np.artUrl.length > 0 && status === Image.Ready
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                }
                Text {
                    anchors.centerIn: parent
                    visible: np.artUrl.length === 0 || parent.children[0].status !== Image.Ready
                    text: "󰝙"; color: Theme.orange; font.family: Theme.font; font.pixelSize: 22
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    text: np.title; color: Theme.fg; font.family: Theme.font
                    font.pixelSize: 14; font.bold: true; elide: Text.ElideRight; Layout.fillWidth: true
                }
                Text {
                    text: np.artist; color: Theme.gray; font.family: Theme.font
                    font.pixelSize: 11; elide: Text.ElideRight; Layout.fillWidth: true
                }
            }
            MediaBtn { glyph: "󰒮"; label: "Previous"; enabled: np.hasPlayer && np.player.canGoPrevious; onClicked: np.player.previous() }
            MediaBtn { glyph: np.hasPlayer && np.player.isPlaying ? "󰏤" : "󰐊"; label: np.hasPlayer && np.player.isPlaying ? "Pause" : "Play"; enabled: np.hasPlayer && np.player.canTogglePlaying; onClicked: np.player.togglePlaying() }
            MediaBtn { glyph: "󰒭"; label: "Next"; enabled: np.hasPlayer && np.player.canGoNext; onClicked: np.player.next() }
        }
    }

    // ── Nothing playing ──
    Rectangle {
        anchors.fill: parent
        radius: 12
        color: Theme.bg2
        visible: !np.hasPlayer
        Text {
            anchors.centerIn: parent
            text: "󰝛   Nothing playing"
            color: Theme.gray; font.family: Theme.font; font.pixelSize: 12
        }
    }

    component MediaBtn: Button {
        id: mediaButton
        property string glyph: ""
        property string label: ""
        text: label
        Accessible.name: label
        opacity: enabled ? 1 : 0.4
        implicitWidth: 34
        implicitHeight: 34
        focusPolicy: Qt.StrongFocus
        background: Rectangle {
            radius: 17
            color: parent.down || parent.hovered ? Theme.bg3 : "transparent"
            border.width: parent.activeFocus ? 2 : 0
            border.color: Theme.orange
        }
        contentItem: Text {
            text: mediaButton.glyph
            color: Theme.fg
            font.family: Theme.font
            font.pixelSize: 17
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
}
