import QtQuick
import QtQuick.Controls

Button {
    id: control
    required property var theme

    implicitHeight: 36 * theme.scale
    implicitWidth: Math.max(implicitHeight, contentItem.implicitWidth + 22 * theme.scale)
    hoverEnabled: true
    font.pixelSize: 13 * theme.scale
    font.weight: Font.Medium

    contentItem: Text {
        textFormat: Text.PlainText
        text: control.text
        color: control.enabled ? control.theme.foreground : control.theme.secondary
        opacity: control.enabled ? 1 : 0.65
        font: control.font
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    background: Rectangle {
        radius: control.theme.controlRadius
        color: control.down || control.hovered || control.checked
            ? control.theme.raised : Qt.rgba(control.theme.raised.r, control.theme.raised.g, control.theme.raised.b, 0.52)
        border.width: control.visualFocus || control.checked ? 1 : 0
        border.color: control.theme.accent
    }
}
