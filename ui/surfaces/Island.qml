pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import "../components"

PanelWindow {
    id: island
    required property var targetScreen
    required property var theme
    required property var settings
    property string workspaceName: ""
    property string timeText: ""
    property real batteryLevel: -1
    property bool charging: false
    property bool canNavigate: false
    property var player: null
    property bool notificationsAvailable: false
    property int unreadCount: 0
    property int agentCount: -1
    signal navigate(int direction)
    signal openLauncher
    signal openControls
    signal openNotifications
    signal openAgents

    property bool pinned: false
    property bool keyboardMode: false
    property bool hoverOpen: false
    property bool dismissedUnderPointer: false
    readonly property bool expanded: pinned || hoverOpen
    readonly property real compactHeight: 43 * theme.scale
    readonly property real expandedHeight: 233 * theme.scale
    readonly property real compactWidth: 226 * theme.scale

    function toggleKeyboard() {
        if (pinned)
            dismiss()
        else {
            pinned = true
            keyboardMode = true
            header.forceActiveFocus()
        }
    }

    function dismiss() {
        pinned = false
        keyboardMode = false
        hoverOpen = false
        dismissedUnderPointer = pointer.hovered
        opening.stop()
        closing.stop()
    }

    screen: targetScreen
    anchors.top: true
    implicitWidth: Math.max(1, Math.min(482 * theme.scale, (targetScreen?.width ?? 0) - 16))
    implicitHeight: Math.ceil(expandedHeight + 6)
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.namespace: "shell-island"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: keyboardMode ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    mask: Region {
        item: chrome
        radius: island.theme.controlRadius
    }
    onVisibleChanged: if (!visible) dismiss()

    Timer {
        id: opening
        interval: island.settings.hoverDelay
        onTriggered: if (pointer.hovered && !island.dismissedUnderPointer) island.hoverOpen = true
    }

    Timer {
        id: closing
        interval: island.settings.collapseDelay
        onTriggered: if (!pointer.hovered) island.hoverOpen = false
    }

    Rectangle {
        id: chrome
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: island.expanded ? parent.width : Math.min(parent.width, island.compactWidth)
        height: island.expanded ? island.expandedHeight : island.compactHeight
        radius: island.theme.panelRadius
        topLeftRadius: 0
        topRightRadius: 0
        color: island.theme.surface
        border.color: island.theme.border
        border.width: 1
        clip: true

        Behavior on width {
            NumberAnimation { duration: island.theme.motionDuration; easing.type: Easing.OutCubic }
        }
        Behavior on height {
            NumberAnimation { duration: island.theme.motionDuration; easing.type: Easing.OutCubic }
        }

        HoverHandler {
            id: pointer
            onHoveredChanged: {
                if (hovered) {
                    closing.stop()
                    if (!island.dismissedUnderPointer && !island.expanded)
                        opening.restart()
                } else {
                    island.dismissedUnderPointer = false
                    opening.stop()
                    closing.restart()
                }
            }
        }

        Keys.onEscapePressed: island.dismiss()
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 1
            spacing: 0

            ActionButton {
                id: header
                theme: island.theme
                Layout.fillWidth: true
                Layout.preferredHeight: island.compactHeight - 2
                text: island.pinned ? qsTr("Close island") : qsTr("Pin island")
                Accessible.name: text
                onClicked: {
                    if (island.pinned)
                        island.dismiss()
                    else
                        island.pinned = true
                }

                background: Rectangle {
                    color: "transparent"
                    border.width: header.visualFocus ? 1 : 0
                    border.color: island.theme.accent
                    radius: island.theme.controlRadius
                }

                contentItem: RowLayout {
                    spacing: 8 * island.theme.scale
                    Text {
                        Layout.fillWidth: true
                        textFormat: Text.PlainText
                        text: island.settings.workspaceLayout === "hidden" ? "" : island.workspaceName
                        color: island.theme.secondary
                        elide: Text.ElideRight
                        font.pixelSize: 12 * island.theme.scale
                    }
                    Text {
                        textFormat: Text.PlainText
                        text: island.timeText
                        color: island.theme.foreground
                        font.pixelSize: 14 * island.theme.scale
                        font.weight: Font.DemiBold
                    }
                    Item { Layout.fillWidth: true }
                    Rectangle {
                        visible: island.unreadCount > 0
                        Layout.preferredWidth: 6 * island.theme.scale
                        Layout.preferredHeight: width
                        radius: width / 2
                        color: island.theme.accent
                    }
                    BatteryRing {
                        theme: island.theme
                        level: island.batteryLevel
                        charging: island.charging
                    }
                }
            }

            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                active: island.expanded
                opacity: chrome.height > island.compactHeight + 44 * island.theme.scale ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: island.theme.motionDuration / 2 } }

                sourceComponent: Item {
                    ColumnLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 17 * island.theme.scale
                        anchors.rightMargin: 17 * island.theme.scale
                        anchors.bottomMargin: 13 * island.theme.scale
                        spacing: 8 * island.theme.scale

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 1
                            color: island.theme.border
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10 * island.theme.scale

                            ClippingRectangle {
                                visible: island.settings.showAvatar
                                Layout.preferredWidth: island.settings.avatarSize * island.theme.scale
                                Layout.preferredHeight: Layout.preferredWidth
                                radius: width / 2
                                color: island.theme.raised
                                Image {
                                    id: avatar
                                    anchors.fill: parent
                                    source: island.settings.avatar
                                    sourceSize.width: 160
                                    sourceSize.height: 160
                                    asynchronous: true
                                    fillMode: Image.PreserveAspectCrop
                                    verticalAlignment: island.settings.avatarPosition === "top" ? Image.AlignTop
                                        : island.settings.avatarPosition === "bottom" ? Image.AlignBottom : Image.AlignVCenter
                                }
                                Text {
                                    anchors.centerIn: parent
                                    visible: avatar.status !== Image.Ready
                                    textFormat: Text.PlainText
                                    text: island.settings.greeting.trim().charAt(0).toUpperCase() || "•"
                                    color: island.theme.accent
                                    font.pixelSize: 17 * island.theme.scale
                                    font.weight: Font.DemiBold
                                }
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Text {
                                    Layout.fillWidth: true
                                    textFormat: Text.PlainText
                                    text: island.settings.greeting
                                    elide: Text.ElideRight
                                    color: island.theme.foreground
                                    font.pixelSize: 19 * island.theme.scale
                                    font.weight: Font.DemiBold
                                }
                                Text {
                                    Layout.fillWidth: true
                                    textFormat: Text.PlainText
                                    text: island.workspaceName || qsTr("No active workspace")
                                    visible: island.settings.workspaceLayout !== "hidden"
                                    color: island.theme.secondary
                                    elide: Text.ElideRight
                                    font.pixelSize: 12 * island.theme.scale
                                }
                            }
                            ActionButton {
                                theme: island.theme
                                text: "‹"
                                Accessible.name: qsTr("Previous workspace")
                                enabled: island.canNavigate
                                visible: island.settings.workspaceLayout !== "hidden"
                                onClicked: island.navigate(-1)
                            }
                            ActionButton {
                                theme: island.theme
                                text: "›"
                                Accessible.name: qsTr("Next workspace")
                                enabled: island.canNavigate
                                visible: island.settings.workspaceLayout !== "hidden"
                                onClicked: island.navigate(1)
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 8 * island.theme.scale
                            layoutDirection: island.settings.petPosition === "left" ? Qt.RightToLeft : Qt.LeftToRight
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 3
                                Text {
                                    Layout.fillWidth: true
                                    textFormat: Text.PlainText
                                    text: island.player?.trackTitle || island.player?.identity || qsTr("No media playing")
                                    elide: Text.ElideRight
                                    color: island.theme.foreground
                                    font.pixelSize: 13 * island.theme.scale
                                }
                                Text {
                                    Layout.fillWidth: true
                                    textFormat: Text.PlainText
                                    text: island.player?.trackArtist || (island.batteryLevel >= 0
                                        ? qsTr("Battery %1%").arg(Math.round(island.batteryLevel * 100))
                                        : qsTr("Battery unavailable"))
                                    elide: Text.ElideRight
                                    color: island.theme.secondary
                                    font.pixelSize: 12 * island.theme.scale
                                }
                            }
                            ActionButton {
                                theme: island.theme
                                visible: !!island.player
                                enabled: island.player?.canTogglePlaying ?? false
                                text: island.player?.isPlaying ? qsTr("Pause") : qsTr("Play")
                                onClicked: island.player?.togglePlaying()
                            }
                            AnimatedImage {
                                id: pet
                                visible: status === AnimatedImage.Ready
                                Layout.preferredWidth: island.settings.petSize * island.theme.scale
                                Layout.preferredHeight: Math.min(Layout.preferredWidth, 56 * island.theme.scale)
                                source: island.settings.pet
                                cache: false
                                asynchronous: true
                                sourceSize.width: 192
                                sourceSize.height: 192
                                fillMode: Image.PreserveAspectFit
                                playing: island.visible && island.expanded && !island.settings.reducedMotion
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6 * island.theme.scale
                            ActionButton {
                                theme: island.theme
                                text: qsTr("Apps")
                                onClicked: island.openLauncher()
                            }
                            ActionButton {
                                theme: island.theme
                                text: qsTr("Controls")
                                onClicked: island.openControls()
                            }
                            ActionButton {
                                theme: island.theme
                                visible: island.notificationsAvailable
                                text: island.unreadCount > 0 ? qsTr("Inbox · %1").arg(island.unreadCount) : qsTr("Inbox")
                                onClicked: island.openNotifications()
                            }
                            ActionButton {
                                theme: island.theme
                                visible: island.agentCount >= 0
                                text: qsTr("Agents · %1").arg(island.agentCount)
                                onClicked: island.openAgents()
                            }
                        }
                    }
                }
            }
        }
    }
}
