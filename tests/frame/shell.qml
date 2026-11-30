import QtQuick
import Quickshell
import Quickshell.Wayland
import "surfaces" as Surfaces

ShellRoot {
    PanelWindow {
        anchors {
            left: true
            right: true
            top: true
            bottom: true
        }
        exclusionMode: ExclusionMode.Ignore
        color: "#263440"
        WlrLayershell.layer: WlrLayer.Background
    }

    Surfaces.DesktopFrame {
        targetScreen: Quickshell.screens[0]
        frameThickness: 6
        frameRadius: 32
        frameColor: "#23a468"
    }
}
