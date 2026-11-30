import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    ShellConfig { id: configuration }
    IpcHandler {
        target: "shell"
        function state(): string {
            return JSON.stringify({configError: configuration.errorMessage})
        }
    }
}
