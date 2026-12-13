pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "."

ColumnLayout {
    id: chart
    required property var samples
    required property string error
    property int hours: 1
    property int series: 0
    readonly property var columns: ["cpu_percent", "ram_percent", "cpu_temp", "battery_charge", "gpu_percent"]
    readonly property var colors: [Theme.green, Theme.aqua, Theme.orange, Theme.yellow, Theme.red]
    readonly property var points: {
        const end = Date.now();
        const duration = hours * 3600000;
        const key = columns[series];
        return samples.map(row => ({
            x: 1 - (end - Date.parse(row.timestamp)) / duration,
            y: row[key] === "" || row[key] == null ? NaN : Number(row[key])
        })).filter(p => p.x >= 0 && p.x <= 1 && isFinite(p.y));
    }
    onPointsChanged: plot.requestPaint()

    RowLayout {
        Layout.fillWidth: true
        ComboBox {
            model: ["CPU %", "RAM %", "CPU °C", "Battery %", "GPU %"]
            onActivated: index => chart.series = index
        }
        Item { Layout.fillWidth: true }
        Repeater {
            model: [1, 6, 24]
            delegate: Button {
                required property int modelData
                text: modelData + "h"
                checked: modelData === chart.hours
                onClicked: chart.hours = modelData
            }
        }
    }
    Canvas {
        id: plot
        Layout.fillWidth: true
        implicitHeight: 110
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.fillStyle = Theme.bg2;
            ctx.fillRect(0, 0, width, height);
            ctx.strokeStyle = Theme.bg4;
            ctx.beginPath();
            for (let i = 1; i < 4; ++i) {
                ctx.moveTo(0, i * height / 4);
                ctx.lineTo(width, i * height / 4);
            }
            ctx.stroke();
            ctx.strokeStyle = chart.colors[chart.series];
            ctx.fillStyle = ctx.strokeStyle;
            ctx.lineWidth = 1.5;
            ctx.beginPath();
            let previous = -1;
            for (const point of chart.points) {
                const x = point.x * width;
                const y = height - 2 - (height - 4) * point.y / (chart.series === 2 ? 120 : 100);
                if ((point.x - previous) * chart.hours * 3600 > 95) ctx.moveTo(x, y);
                else ctx.lineTo(x, y);
                ctx.fillRect(x - 1, y - 1, 2, 2);
                previous = point.x;
            }
            ctx.stroke();
        }
        Text {
            anchors.centerIn: parent
            visible: !!chart.error || !chart.points.length
            text: chart.error || "No samples in this range"
            color: Theme.gray
        }
    }
    Text {
        color: Theme.gray
        font.family: Theme.font
        font.pixelSize: 11
        text: chart.hours + "h ago → now    " + (chart.series === 2 ? "0–120 °C" : "0–100%")
            + (chart.points.length ? "    Latest " + chart.points[chart.points.length - 1].y : "")
    }
}
