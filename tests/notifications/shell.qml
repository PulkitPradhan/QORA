import Quickshell
import Quickshell.Io
import "surfaces"

ShellRoot {
    Notifications {
        id: notifications
        targetScreen: Quickshell.screens[0] ?? null
        reducedMotion: true
    }

    IpcHandler {
        target: "notification-test"
        function unread(): int { return notifications.unreadCount; }
        function banners(): int { return notifications.popupCount; }
        function newestBanner(): string { return notifications.popups[0]?.summary ?? ""; }
        function historySize(): int { return notifications.history.length; }
        function toggleCenter(): void { notifications.toggleCenter(); }
        function invokeFirst(): void { notifications.popups[0]?.actions[0]?.invoke(); }
        function mute(): void { notifications.doNotDisturb = true; }
    }
}
