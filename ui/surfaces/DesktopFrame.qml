import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: frame

    required property var targetScreen
    property real frameRadius: 0
    property real frameThickness: 0
    property color frameColor: "transparent"

    screen: targetScreen
    color: "transparent"
    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "qora-frame"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // An empty input region lets the compositor deliver edge clicks underneath.
    mask: Region {}

    Shape {
        id: border

        readonly property real inset: Math.max(0,
            Math.min(frame.frameThickness, (Math.min(width, height) - 1) / 2))
        readonly property real openingWidth: width - 2 * inset
        readonly property real openingHeight: height - 2 * inset

        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: frame.frameColor
            fillRule: ShapePath.OddEvenFill
            strokeWidth: -1

            PathRectangle {
                width: border.width
                height: border.height
            }
            PathRectangle {
                x: border.inset
                y: border.inset
                width: border.openingWidth
                height: border.openingHeight
                radius: Math.max(0, Math.min(frame.frameRadius,
                    Math.min(width, height) / 2))
            }
        }
    }
}
