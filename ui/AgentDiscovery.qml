import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: discovery
    readonly property string executable: Quickshell.env("QORA_AGENTS_BIN") || ""
    property var agents: []
    property string state: executable ? "idle" : "disabled"
    readonly property int detectedCount: state === "ready"
        ? agents.filter(agent => agent.installation === "detected").length : -1

    function refresh() {
        if (executable && !collector.running) {
            state = "loading"
            deadline.start()
            collector.running = true
        }
    }

    Component.onCompleted: refresh()

    Timer {
        id: deadline
        interval: 4000
        onTriggered: {
            discovery.state = "unavailable"
            collector.running = false
        }
    }

    Process {
        id: collector
        command: [discovery.executable, "discover"]
        onRunningChanged: {
            if (!running && discovery.state === "loading") {
                deadline.stop()
                discovery.state = "unavailable"
            }
        }
        onExited: (exitCode) => {
            deadline.stop()
            if (discovery.state !== "loading")
                return
            try {
                const snapshot = JSON.parse(output.text)
                if (exitCode !== 0 || snapshot.version !== 1 || !Array.isArray(snapshot.agents))
                    throw new Error("Invalid discovery snapshot")
                discovery.agents = snapshot.agents
                discovery.state = "ready"
            } catch (_) {
                discovery.state = "unavailable"
            }
        }
        stdout: StdioCollector { id: output }
    }
}
