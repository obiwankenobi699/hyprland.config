import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: service
    property bool active: false
    property bool showHistory: false
    property var health: ({categories: {}, metrics: {}, missing_dependencies: []})
    property var findings: []
    property var history: []
    property var fallback: ({})
    property int uptime: 0
    property string error: ""
    property string historyError: ""
    readonly property string base: "http://127.0.0.1:17373"

    function request(path, callback) {
        const xhr = new XMLHttpRequest();
        const timer = timeout.createObject(service);
        timer.triggered.connect(() => {
            xhr.onreadystatechange = function() {};
            xhr.abort();
            timer.destroy();
            callback(null);
        });
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return;
            timer.stop();
            timer.destroy();
            let result = null;
            if (xhr.status === 200) {
                try { result = JSON.parse(xhr.responseText); } catch (e) {}
            }
            callback(result);
        };
        xhr.open("GET", base + path);
        xhr.send();
        timer.start();
    }

    Component {
        id: timeout
        Timer { interval: 4000 }
    }

    Timer {
        id: snapshotTimer
        interval: 2000
        running: service.active
        repeat: true
        triggeredOnStart: true
        property bool pending: false
        onTriggered: {
            if (pending) return;
            pending = true;
            service.request("/snapshot", data => {
                pending = false;
                if (data && data.health && data.health.metrics && Array.isArray(data.findings)) {
                    service.health = data.health;
                    service.findings = data.findings;
                    service.uptime = data.uptime || 0;
                    service.error = Date.now() / 1000 - data.health.last_updated > 15 ? "Stale diagnostics" : "";
                } else {
                    service.error = "Diagnostics offline · last known values";
                }
                if (service.active && service.error) localStats.running = true;
            });
        }
    }

    Process {
        id: localStats
        command: [Quickshell.env("HOME") + "/.config/hypr/scripts/sysinfo.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { service.fallback = JSON.parse(text); } catch (e) { service.fallback = {}; }
            }
        }
    }

    Timer {
        interval: 60000
        running: service.active && service.showHistory
        repeat: true
        triggeredOnStart: true
        property bool pending: false
        onTriggered: {
            if (pending) return;
            pending = true;
            service.request("/history?limit=1440", data => {
                pending = false;
                if (data && Array.isArray(data.history)) {
                    service.history = data.history;
                    service.historyError = "";
                } else {
                    service.historyError = "History unavailable";
                }
            });
        }
    }
}
