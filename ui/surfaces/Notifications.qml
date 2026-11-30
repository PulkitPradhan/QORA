pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import "../components"

Scope {
    id: inbox

    required property var targetScreen
    property var theme: null
    property bool reducedMotion: false
    property bool suppressed: false
    property bool doNotDisturb: false
    property bool centerOpen: false
    property int topMargin: 56
    property int sideMargin: 16

    readonly property int unreadCount: entries.filter(entry => entry.unread && !entry.privateNotice).length
    readonly property int popupCount: popups.length
    readonly property var palette: theme ?? fallbackTheme
    readonly property int cardHeight: Math.round(122 * palette.scale)
    readonly property int cardGap: Math.round(8 * palette.scale)
    readonly property int panelWidth: Math.min(370 * palette.scale, Math.max(1, (targetScreen?.width ?? 402) - sideMargin * 2))
    readonly property int motionDuration: reducedMotion ? 0 : (theme?.motionDuration ?? 180)

    property list<Notice> entries: []
    readonly property list<Notice> popups: {
        if (suppressed || centerOpen)
            return [];
        const available = entries.filter(entry => entry.notification && (!doNotDisturb || entry.critical));
        return available.filter(entry => entry.critical)
                        .concat(available.filter(entry => !entry.critical)).slice(0, 3);
    }
    readonly property list<Notice> history: entries.filter(entry => !entry.privateNotice)

    function toggleCenter(): void {
        centerOpen = !centerOpen && !suppressed;
    }

    onCenterOpenChanged: {
        if (centerOpen) {
            for (const entry of entries)
                entry.unread = false;
        }
    }

    function remove(entry: Notice): void {
        entries = entries.filter(existing => existing !== entry);
        if (entry.notification)
            entry.notification.dismiss();
        entry.destroy();
    }

    onSuppressedChanged: {
        if (suppressed)
            centerOpen = false;
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
        enabled: inbox.centerOpen || inbox.popupCount > 0
    }

    QtObject {
        id: fallbackTheme
        readonly property real scale: 1
        readonly property color surface: "#ed202329"
        readonly property color raised: "#343943"
        readonly property color foreground: "#f0f1f3"
        readonly property color secondary: "#a7afbc"
        readonly property color accent: "#bad1a5"
        readonly property color border: "#39505a68"
        readonly property real panelRadius: 20
        readonly property real controlRadius: 8
    }

    NotificationServer {
        actionsSupported: true
        imageSupported: true
        keepOnReload: false

        onNotification: notification => {
            notification.tracked = true;
            const entry = noticeFactory.createObject(inbox, {
                notification,
                unread: !inbox.centerOpen
            });
            inbox.entries = [entry, ...inbox.entries];
            if (inbox.entries.length > 64) {
                // Prefer discarding a finished item, then an ordinary active one.
                const evictionOrder = inbox.entries.slice().reverse();
                const evicted = evictionOrder.find(item => !item.notification)
                    ?? evictionOrder.find(item => !item.critical) ?? evictionOrder[0];
                if (evicted.notification)
                    evicted.notification.expire();
                if (inbox.entries.includes(evicted)) {
                    inbox.entries = inbox.entries.filter(item => item !== evicted);
                    evicted.destroy();
                }
            }
        }
    }

    component Notice: QtObject {
        id: entry

        required property Notification notification
        property bool unread: true
        readonly property date arrival: new Date()
        readonly property bool privateNotice: notification?.transient ?? snapshot.transient
        readonly property bool critical: notification ? notification.urgency === NotificationUrgency.Critical : snapshot.critical
        readonly property string app: notification?.appName.slice(0, 256) ?? snapshot.app
        readonly property string summary: notification?.summary.slice(0, 1024) ?? snapshot.summary
        readonly property string body: notification?.body.slice(0, 3072) ?? snapshot.body
        readonly property string icon: notification?.appIcon.slice(0, 4096) ?? snapshot.icon
        readonly property string image: notification?.image ?? ""
        readonly property var actions: notification?.actions ?? []
        property var snapshot: ({ app: "", summary: "", body: "", icon: "", transient: false, critical: false })
        readonly property bool hovered: first.hoveredEntry === entry
                                        || second.hoveredEntry === entry
                                        || third.hoveredEntry === entry
        property real deadline: 0
        property int remaining: 0

        function schedule(): void {
            if (!notification)
                return;
            // Quickshell 0.3.2 passes through the D-Bus timeout in milliseconds.
            const timeout = notification.expireTimeout;
            remaining = critical || timeout === 0 ? 0 : (timeout < 0 ? 5000 : Math.max(1, Math.round(timeout)));
            startClock();
        }

        function startClock(): void {
            expiry.stop();
            if (remaining > 0 && !hovered) {
                deadline = Date.now() + remaining;
                expiry.interval = remaining;
                expiry.start();
            }
        }

        onHoveredChanged: {
            if (hovered && expiry.running) {
                remaining = Math.max(1, deadline - Date.now());
                expiry.stop();
            } else if (!hovered) {
                startClock();
            }
        }

        Component.onCompleted: schedule()

        property Timer expiry: Timer {
            onTriggered: entry.notification?.expire()
        }

        property Connections changes: Connections {
            target: entry.notification

            function onExpireTimeoutChanged() { Qt.callLater(entry.schedule); }
            function onUrgencyChanged() { Qt.callLater(entry.schedule); }
            function onSummaryChanged() { Qt.callLater(entry.schedule); }
            function onBodyChanged() { Qt.callLater(entry.schedule); }
            function onClosed() {
                entry.expiry.stop();
                entry.remaining = 0;
                entry.snapshot = {
                    app: entry.app,
                    summary: entry.summary,
                    body: entry.body,
                    icon: entry.icon,
                    transient: entry.privateNotice,
                    critical: entry.critical
                };
                entry.notification = null;
                if (entry.privateNotice) {
                    inbox.entries = inbox.entries.filter(item => item !== entry);
                    entry.destroy();
                }
            }
        }
    }

    Component {
        id: noticeFactory
        Notice {}
    }

    PanelWindow {
        id: banners

        screen: inbox.targetScreen
        color: "transparent"
        focusable: false
        visible: inbox.targetScreen !== null && !inbox.suppressed && !inbox.centerOpen
                 && (first.displayed || second.displayed || third.displayed)
        anchors { top: true; right: true }
        margins { top: inbox.topMargin; right: inbox.sideMargin }
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: inbox.panelWidth
        implicitHeight: third.displayed ? third.y + third.height
                      : second.displayed ? second.y + second.height : first.height
        WlrLayershell.namespace: "qora-notifications"
        WlrLayershell.layer: WlrLayer.Top

        mask: Region {
            CardRegion { card: first }
            CardRegion { card: second }
            CardRegion { card: third }
        }

        PopupCard { id: first; slot: 0 }
        PopupCard { id: second; slot: 1 }
        PopupCard { id: third; slot: 2 }
    }

    component CardRegion: Region {
        required property PopupCard card
        x: Math.ceil(card.x)
        y: card.y
        width: card.current && card.opacity > 0 ? Math.max(0, card.width - x) : 0
        height: card.height
        radius: card.radius
    }

    component PopupCard: NotificationCard {
        id: banner

        required property int slot
        readonly property Notice current: inbox.popups[slot] ?? null
        readonly property Notice hoveredEntry: pointer.hovered ? current : null
        property Notice displayed: null
        theme: inbox.palette
        now: clock.date
        width: inbox.panelWidth
        height: inbox.cardHeight
        y: slot * (inbox.cardHeight + inbox.cardGap)
        visible: displayed !== null
        entry: displayed
        interactive: current !== null
        onDismissed: current?.notification?.dismiss()

        onCurrentChanged: {
            if (current) {
                const wasEmpty = displayed === null;
                fadeOut.stop();
                displayed = current;
                if (wasEmpty && inbox.motionDuration > 0)
                    slideIn.restart();
                else {
                    slideIn.stop();
                    opacity = 1;
                    x = 0;
                }
            } else if (displayed && inbox.motionDuration > 0 && !inbox.suppressed && !inbox.centerOpen) {
                slideIn.stop();
                fadeOut.restart();
            } else {
                slideIn.stop();
                fadeOut.stop();
                displayed = null;
                x = 0;
                opacity = 1;
            }
        }

        HoverHandler { id: pointer }

        ParallelAnimation {
            id: slideIn
            NumberAnimation {
                target: banner
                property: "opacity"
                from: 0
                to: 1
                duration: inbox.motionDuration
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: banner
                property: "x"
                from: 14
                to: 0
                duration: inbox.motionDuration
                easing.type: Easing.OutCubic
            }
        }

        NumberAnimation {
            id: fadeOut
            target: banner
            property: "opacity"
            to: 0
            duration: inbox.motionDuration
            onFinished: banner.displayed = null
        }
    }

    PanelWindow {
        id: center

        screen: inbox.targetScreen
        color: "transparent"
        visible: inbox.targetScreen !== null && inbox.centerOpen
        anchors { top: true; right: true }
        margins { top: inbox.topMargin; right: inbox.sideMargin }
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: inbox.panelWidth
        implicitHeight: Math.max(150, Math.min(560, (inbox.targetScreen?.height ?? 676) - inbox.topMargin - inbox.sideMargin))
        WlrLayershell.namespace: "qora-notification-center"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        mask: Region { item: panel; radius: inbox.palette.panelRadius }

        Rectangle {
            id: panel
            anchors.fill: parent
            radius: inbox.palette.panelRadius
            color: inbox.palette.surface
            border.color: inbox.palette.border
            Keys.onEscapePressed: inbox.toggleCenter()

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12 * inbox.palette.scale
                spacing: 10 * inbox.palette.scale

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: qsTr("Notifications")
                        elide: Text.ElideRight
                        color: inbox.palette.foreground
                        font.pixelSize: 17 * inbox.palette.scale
                        font.weight: Font.DemiBold
                    }

                    ActionButton {
                        id: closeCenter
                        theme: inbox.palette
                        text: qsTr("Close")
                        onClicked: inbox.toggleCenter()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true

                    ActionButton {
                        theme: inbox.palette
                        text: checked ? qsTr("Do Not Disturb on") : qsTr("Do Not Disturb off")
                        checkable: true
                        checked: inbox.doNotDisturb
                        onToggled: inbox.doNotDisturb = checked
                        Layout.fillWidth: true
                    }

                    ActionButton {
                        theme: inbox.palette
                        text: qsTr("Clear all")
                        enabled: inbox.history.length > 0
                        onClicked: {
                            for (const entry of inbox.history.slice())
                                inbox.remove(entry);
                        }
                    }
                }

                Text {
                    visible: inbox.history.length === 0
                    text: qsTr("No notifications")
                    color: inbox.palette.secondary
                    Layout.alignment: Qt.AlignHCenter
                }

                ListView {
                    id: historyList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    model: center.visible ? inbox.history : []
                    clip: true
                    spacing: 8
                    ScrollBar.vertical: ScrollBar {}

                    delegate: NotificationCard {
                        id: historyCard
                        required property Notice modelData
                        entry: modelData
                        theme: inbox.palette
                        now: clock.date
                        width: historyList.width - 8
                        height: inbox.cardHeight
                        onDismissed: inbox.remove(historyCard.modelData)
                    }
                }
            }
        }

        onVisibleChanged: {
            if (visible)
                closeCenter.forceActiveFocus();
        }
    }
}
