pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import "../components"

PanelWindow {
    id: rail

    required property var targetScreen
    required property var theme
    required property string layoutMode
    property real frameThickness: 0
    property var workspaces: []
    property var activeWorkspace: null

    readonly property bool vertical: layoutMode === "vertical"
    readonly property real buttonWidth: 48 * theme.scale
    readonly property real buttonHeight: 36 * theme.scale
    readonly property real gap: 4 * theme.scale
    readonly property real inset: frameThickness + 6 * theme.scale
    readonly property real length: workspaces.length
        * ((vertical ? buttonHeight : buttonWidth) + gap) + gap

    screen: targetScreen
    visible: workspaces.length > 0 && (vertical || layoutMode === "horizontal")
    anchors.left: vertical
    anchors.bottom: !vertical
    margins.left: vertical ? inset : 0
    margins.bottom: vertical ? 0 : inset
    implicitWidth: vertical ? Math.ceil(buttonWidth + gap * 2)
        : Math.ceil(Math.min(length, Math.max(1, targetScreen.width - inset * 2)))
    implicitHeight: vertical ? Math.ceil(Math.min(length, Math.max(1, targetScreen.height - inset * 2)))
        : Math.ceil(buttonHeight + gap * 2)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "shell-workspaces"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {
        item: chrome
        radius: rail.theme.panelRadius
    }

    Rectangle {
        id: chrome
        anchors.fill: parent
        color: rail.theme.surface
        radius: rail.theme.panelRadius
        border.color: rail.theme.border

        ListView {
            anchors.fill: parent
            anchors.margins: rail.gap
            orientation: rail.vertical ? ListView.Vertical : ListView.Horizontal
            spacing: rail.gap
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: rail.workspaces
            currentIndex: rail.workspaces.indexOf(rail.activeWorkspace)
            onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain)

            delegate: ActionButton {
                id: button
                required property var modelData
                readonly property bool occupied: (modelData.toplevels?.values.length ?? 0) > 0

                theme: rail.theme
                width: rail.buttonWidth
                height: rail.buttonHeight
                padding: 5 * rail.theme.scale
                text: modelData.name
                checked: modelData === rail.activeWorkspace
                Accessible.name: qsTr("Workspace %1").arg(modelData.name)
                Accessible.description: modelData.urgent ? qsTr("Needs attention")
                    : occupied ? qsTr("Contains windows") : qsTr("Empty")
                ToolTip.visible: hovered
                ToolTip.delay: 500
                ToolTip.text: Accessible.name
                onClicked: modelData.activate()

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 4 * rail.theme.scale
                    visible: button.occupied || button.modelData.urgent
                    width: (button.modelData.urgent ? 5 : 3) * rail.theme.scale
                    height: width
                    radius: width / 2
                    color: button.modelData.urgent ? rail.theme.caution : rail.theme.accent
                }
            }
        }
    }
}
