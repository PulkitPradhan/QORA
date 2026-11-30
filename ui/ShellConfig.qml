import QtQuick
import Quickshell
import Quickshell.Io
import "Config.js" as Config

Scope {
    id: configuration
    property var current: Config.defaults
    property string errorMessage: ""
    readonly property string explicitPath: Quickshell.env("QORA_CONFIG") || ""

    FileView {
        path: configuration.explicitPath || (Quickshell.env("XDG_CONFIG_HOME")
            || Quickshell.env("HOME") + "/.config") + "/qora/shell.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                configuration.current = Config.parse(text())
                configuration.errorMessage = ""
            } catch (error) {
                configuration.errorMessage = qsTr("Configuration ignored: %1").arg(error.message)
                console.warn(configuration.errorMessage)
            }
        }
        onLoadFailed: (error) => {
            if (configuration.explicitPath || error !== FileViewError.FileNotFound) {
                configuration.errorMessage = qsTr("Could not read configuration. Using the last valid settings.")
                console.warn(configuration.errorMessage)
            }
        }
    }
}
