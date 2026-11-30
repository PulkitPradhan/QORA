pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

Rectangle {
    id: card

    required property var entry
    required property var theme
    property bool interactive: true
    property date now: new Date()
    signal dismissed()

    radius: theme.panelRadius
    color: theme.surface
    border.color: entry?.critical ? (theme.critical ?? theme.accent) : theme.border
    clip: true
    antialiasing: true
    enabled: interactive

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 14 * card.theme.scale
        anchors.rightMargin: 14 * card.theme.scale
        anchors.topMargin: 8 * card.theme.scale
        anchors.bottomMargin: 9 * card.theme.scale
        spacing: 3 * card.theme.scale

        RowLayout {
            Layout.fillWidth: true
            spacing: 7

            Image {
                visible: status === Image.Ready
                Layout.preferredWidth: 18
                Layout.preferredHeight: 18
                sourceSize.width: 24
                sourceSize.height: 24
                source: {
                    const icon = card.entry?.icon ?? "";
                    if (icon.startsWith("file:"))
                        return icon;
                    if (icon.startsWith("/"))
                        return "file:" + icon;
                    if (icon && !icon.includes(":"))
                        return Quickshell.iconPath(icon, true);
                    return "";
                }
                asynchronous: true
                fillMode: Image.PreserveAspectFit
            }

            Text {
                Layout.fillWidth: true
                text: card.entry?.app || qsTr("Application")
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: card.theme.secondary
                font.pixelSize: 12 * card.theme.scale
                font.weight: Font.DemiBold
            }

            Text {
                text: {
                    if (!card.entry)
                        return "";
                    const minutes = Math.floor((card.now.getTime() - card.entry.arrival.getTime()) / 60000);
                    if (minutes < 1)
                        return qsTr("Now");
                    if (minutes < 60)
                        return qsTr("%1 min").arg(minutes);
                    return Qt.formatTime(card.entry.arrival, Qt.locale().timeFormat(Locale.ShortFormat));
                }
                color: card.theme.secondary
                font.pixelSize: 11 * card.theme.scale
            }

            CardButton {
                text: "×"
                Accessible.name: qsTr("Dismiss notification")
                Layout.preferredWidth: 26 * card.theme.scale
                quiet: true
                onClicked: card.dismissed()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 7

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3

                Text {
                    Layout.fillWidth: true
                    text: card.entry?.summary ?? ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: card.theme.foreground
                    font.pixelSize: 15 * card.theme.scale
                    font.weight: Font.DemiBold
                }

                Text {
                    Layout.fillWidth: true
                    text: card.entry?.body ?? ""
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    color: card.theme.secondary
                    font.pixelSize: 12 * card.theme.scale
                    visible: text.length > 0
                }
            }

            Image {
                Layout.preferredWidth: 52
                Layout.preferredHeight: 52
                visible: status === Image.Ready
                sourceSize.width: 64
                sourceSize.height: 64
                asynchronous: true
                fillMode: Image.PreserveAspectFit
                source: {
                    const image = card.entry?.image ?? "";
                    if (image.startsWith("image://") || image.startsWith("file:"))
                        return image;
                    if (image.startsWith("/"))
                        return "file:" + image;
                    return "";
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 5

            Repeater {
                model: (card.entry?.actions ?? []).slice(0, 3)

                CardButton {
                    required property var modelData
                    Layout.fillWidth: true
                    text: modelData.text || qsTr("Open")
                    onClicked: modelData.invoke()
                }
            }
        }
    }

    component CardButton: Button {
        id: button

        property bool quiet: false

        implicitHeight: 25 * card.theme.scale
        padding: 4 * card.theme.scale
        contentItem: Text {
            text: button.text
            textFormat: Text.PlainText
            color: card.theme.foreground
            elide: Text.ElideRight
            font.pixelSize: 12 * card.theme.scale
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: card.theme.controlRadius
            color: button.hovered || button.visualFocus || !button.quiet ? card.theme.raised : "transparent"
            border.width: button.visualFocus ? 1 : 0
            border.color: card.theme.accent
        }
    }
}
