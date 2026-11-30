pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import Quickshell.Widgets
import "../components"

PanelWindow {
    id: panel
    required property var targetScreen
    required property var theme
    required property var discovery
    property string page: ""
    property string configError: ""
    readonly property var sink: Pipewire.defaultAudioSink
    signal dismissed

    screen: targetScreen
    visible: !!page && !!targetScreen
    implicitWidth: Math.max(1, Math.min(520 * theme.scale, (targetScreen?.width ?? 520) - 24))
    implicitHeight: Math.max(1, Math.min((page === "controls" ? 290 : 410) * theme.scale,
        (targetScreen?.height ?? 500) - 36))
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors.top: true
    margins.top: Math.round(68 * theme.scale)
    WlrLayershell.namespace: "shell-utility"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    mask: Region { item: body; radius: panel.theme.panelRadius }

    PwObjectTracker {
        objects: panel.visible && panel.page === "controls" && panel.sink ? [panel.sink] : []
    }

    Rectangle {
        id: body
        anchors.fill: parent
        radius: panel.theme.panelRadius
        color: panel.theme.surface
        border.color: panel.theme.border
        border.width: 1
        focus: true
        Keys.onEscapePressed: panel.dismissed()

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18 * panel.theme.scale
            spacing: 12 * panel.theme.scale
            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: panel.page === "controls" ? qsTr("Sound")
                        : panel.page === "agents" ? qsTr("Agents") : qsTr("Applications")
                    color: panel.theme.foreground
                    font.pixelSize: 20 * panel.theme.scale
                    font.weight: Font.DemiBold
                }
                ActionButton {
                    theme: panel.theme
                    text: qsTr("Close")
                    onClicked: panel.dismissed()
                }
            }
            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                active: panel.visible
                sourceComponent: panel.page === "controls" ? controls
                    : panel.page === "agents" ? agentList : appList
            }
        }
    }

    Component {
        id: appList
        Item {
            id: launcher
            readonly property var results: {
                const words = search.text.toLocaleLowerCase().trim().split(/\s+/).filter(Boolean)
                return DesktopEntries.applications.values
                    .filter(app => !app.noDisplay && words.every(word =>
                        (app.name + " " + app.genericName + " " + app.id).toLocaleLowerCase().includes(word)))
                    .sort((a, b) => a.name.localeCompare(b.name))
            }
            function launch(entry) {
                if (entry) {
                    entry.execute()
                    panel.dismissed()
                }
            }
            Component.onCompleted: search.forceActiveFocus()

            ColumnLayout {
                anchors.fill: parent
                spacing: 9 * panel.theme.scale
                TextField {
                    id: search
                    Layout.fillWidth: true
                    Layout.preferredHeight: 44 * panel.theme.scale
                    placeholderText: qsTr("Search installed applications")
                    Accessible.name: placeholderText
                    color: panel.theme.foreground
                    placeholderTextColor: panel.theme.secondary
                    selectionColor: panel.theme.accent
                    selectedTextColor: panel.theme.raised
                    leftPadding: 12 * panel.theme.scale
                    font.pixelSize: 15 * panel.theme.scale
                    background: Rectangle {
                        radius: panel.theme.controlRadius
                        color: panel.theme.raised
                        border.color: search.activeFocus ? panel.theme.accent : panel.theme.border
                    }
                    onTextChanged: apps.currentIndex = 0
                    onAccepted: launcher.launch(launcher.results[apps.currentIndex])
                    Keys.onDownPressed: apps.currentIndex = Math.min(apps.count - 1, apps.currentIndex + 1)
                    Keys.onUpPressed: apps.currentIndex = Math.max(0, apps.currentIndex - 1)
                }
                ListView {
                    id: apps
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: launcher.results
                    spacing: 3
                    ScrollBar.vertical: ScrollBar {}
                    delegate: ItemDelegate {
                        id: item
                        required property var modelData
                        required property int index
                        width: apps.width
                        height: 42 * panel.theme.scale
                        hoverEnabled: true
                        textFormat: Text.PlainText
                        text: agentRow.modelData.name
                        highlighted: index === apps.currentIndex
                        onClicked: launcher.launch(modelData)
                        background: Rectangle {
                            radius: panel.theme.controlRadius
                            color: item.highlighted || item.hovered ? panel.theme.raised : "transparent"
                            border.width: item.visualFocus ? 1 : 0
                            border.color: panel.theme.accent
                        }
                        contentItem: RowLayout {
                            spacing: 10 * panel.theme.scale
                            IconImage {
                                Layout.preferredWidth: 23 * panel.theme.scale
                                Layout.preferredHeight: Layout.preferredWidth
                                source: Quickshell.iconPath(item.modelData.icon, true)
                            }
                            Text {
                                Layout.fillWidth: true
                                text: item.text
                                color: panel.theme.foreground
                                elide: Text.ElideRight
                                font.pixelSize: 13 * panel.theme.scale
                            }
                        }
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: apps.count === 0
                        text: qsTr("No matching applications")
                        color: panel.theme.secondary
                    }
                }
            }
        }
    }

    Component {
        id: controls
        ColumnLayout {
            spacing: 9 * panel.theme.scale

            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    textFormat: Text.PlainText
                    text: panel.sink?.description || qsTr("Audio output unavailable")
                    color: panel.theme.foreground
                    elide: Text.ElideRight
                    font.pixelSize: 14 * panel.theme.scale
                }
                ActionButton {
                    theme: panel.theme
                    enabled: !!panel.sink?.audio
                    text: panel.sink?.audio?.muted ? qsTr("Unmute") : qsTr("Mute")
                    onClicked: panel.sink.audio.muted = !panel.sink.audio.muted
                }
            }
            Slider {
                Layout.fillWidth: true
                from: 0
                to: 1
                value: panel.sink?.audio?.volume ?? 0
                enabled: !!panel.sink?.audio
                Accessible.name: qsTr("Output volume")
                onMoved: panel.sink.audio.volume = value
            }
            Text {
                Layout.fillWidth: true
                visible: panel.configError !== ""
                text: panel.configError
                color: panel.theme.caution
                wrapMode: Text.WordWrap
            }
            Item { Layout.fillHeight: true }
        }
    }

    Component {
        id: agentList
        ColumnLayout {
            RowLayout {
                Layout.fillWidth: true
                Text {
                    Layout.fillWidth: true
                    text: panel.discovery.state === "ready" ? qsTr("Local installation")
                        : panel.discovery.state === "loading" ? qsTr("Checking installed tools…")
                        : qsTr("Discovery unavailable")
                    color: panel.theme.secondary
                    font.pixelSize: 13 * panel.theme.scale
                }
                ActionButton {
                    theme: panel.theme
                    text: qsTr("Refresh")
                    enabled: !!panel.discovery.executable && panel.discovery.state !== "loading"
                    onClicked: panel.discovery.refresh()
                }
            }
            ListView {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: panel.discovery.agents
                ScrollBar.vertical: ScrollBar {}
                delegate: RowLayout {
                    id: agentRow
                    required property var modelData
                    width: ListView.view.width - 8
                    height: 30 * panel.theme.scale
                    Text {
                        Layout.fillWidth: true
                        textFormat: Text.PlainText
                        text: agentRow.modelData.name
                        color: panel.theme.foreground
                        elide: Text.ElideRight
                    }
                    Text {
                        text: agentRow.modelData.installation === "detected" ? qsTr("Installed · Quota unavailable")
                            : agentRow.modelData.installation === "not_applicable" ? qsTr("Remote · Quota unavailable")
                            : qsTr("Not detected")
                        color: panel.theme.secondary
                    }
                }
            }
        }
    }
}
