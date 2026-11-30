import QtQuick
import QtQuick.Shapes

Item {
    id: ring
    required property var theme
    property real level: -1
    property bool charging: false
    readonly property bool known: Number.isFinite(level) && level >= 0 && level <= 1
    readonly property color chargeColor: level < 0.12 ? theme.critical
        : level < 0.25 ? theme.caution : theme.healthy
    readonly property real arcRadius: width / 2 - 2 * theme.scale

    implicitWidth: 30 * theme.scale
    implicitHeight: implicitWidth
    Accessible.role: Accessible.Indicator
    Accessible.name: known
        ? qsTr("Battery %1%").arg(Math.round(level * 100)) + (charging ? qsTr(", charging") : "")
        : qsTr("Battery level unavailable")

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            capStyle: ShapePath.RoundCap
            strokeColor: ring.theme.border
            strokeWidth: 2 * ring.theme.scale
            fillColor: "transparent"
            PathAngleArc {
                centerX: ring.width / 2
                centerY: ring.height / 2
                radiusX: ring.arcRadius
                radiusY: ring.arcRadius
                startAngle: -90
                sweepAngle: 360
            }
        }
        ShapePath {
            capStyle: ShapePath.RoundCap
            strokeColor: ring.known ? ring.chargeColor : "transparent"
            strokeWidth: 2 * ring.theme.scale
            fillColor: "transparent"
            PathAngleArc {
                centerX: ring.width / 2
                centerY: ring.height / 2
                radiusX: ring.arcRadius
                radiusY: ring.arcRadius
                startAngle: -90
                sweepAngle: ring.known ? 360 * ring.level : 0
            }
        }
    }

    Text {
        anchors.centerIn: parent
        text: ring.known ? (ring.charging ? "ϟ" : Math.round(ring.level * 100)) : "—"
        color: ring.theme.foreground
        font.pixelSize: 10 * ring.theme.scale
        font.weight: Font.DemiBold
    }
}
