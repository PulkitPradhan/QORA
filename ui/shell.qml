pragma ComponentBehavior: Bound
//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "WorkspaceOrder.js" as Workspaces
import "surfaces"

ShellRoot {
    id: shell
    readonly property var config: configuration.current
    readonly property string configError: configuration.errorMessage
    property string page: ""
    property var islandItem: null
    readonly property bool notificationsEnabled: Quickshell.env("QORA_NOTIFICATIONS") === "1"
    readonly property var selectedScreen: {
        const screens = Quickshell.screens
        const explicit = screens.find(output => output.name === shell.config.monitor)
        const focused = screens.find(output => output.name === Hyprland.focusedMonitor?.name)
        return explicit || focused || screens[0] || null
    }
    readonly property var monitor: selectedScreen ? Hyprland.monitorFor(selectedScreen) : null
    readonly property var activeWorkspace: monitor?.activeWorkspace ?? null
    readonly property var workspaces: Workspaces.regular(Hyprland.workspaces.values, monitor)
    readonly property var battery: UPower.displayDevice
    readonly property real batteryLevel: battery?.ready && battery.isPresent && battery.isLaptopBattery
        ? battery.percentage : -1
    readonly property bool selectedFullscreen: fullscreen(monitor)
    readonly property var player: Mpris.players.values.find(item => item.isPlaying) ?? Mpris.players.values[0] ?? null

    function fullscreen(output) {
        const specialName = output?.lastIpcObject?.specialWorkspace?.name
        const workspace = specialName ? Hyprland.workspaces.values.find(item => item.name === specialName) : null
        return workspace?.hasFullscreen ?? output?.activeWorkspace?.hasFullscreen ?? false
    }

    function changeWorkspace(direction) {
        Workspaces.neighbor(workspaces, activeWorkspace, direction)?.activate()
    }

    function togglePage(requested) {
        if (!selectedScreen || selectedFullscreen)
            return
        islandItem?.dismiss()
        if (notificationService.item) notificationService.item.centerOpen = false
        page = page === requested ? "" : requested
    }

    function toggleNotifications() {
        if (!notificationService.item)
            return
        page = ""
        islandItem?.dismiss()
        notificationService.item.toggleCenter()
    }

    onSelectedFullscreenChanged: if (selectedFullscreen) page = ""

    ShellConfig { id: configuration }

    Theme {
        id: shellTheme
        settings: shell.config
        systemDark: Application.styleHints.colorScheme !== Qt.Light
    }

    SystemClock { id: clock; precision: SystemClock.Minutes }
    AgentDiscovery { id: agentDiscovery }

    Variants {
        model: Quickshell.screens
        DesktopFrame {
            required property var modelData
            targetScreen: modelData
            frameRadius: shell.config.frameRadius
            frameThickness: shell.config.frameThickness
            frameColor: shell.config.frameColor
            visible: shell.config.frameThickness > 0 && !shell.fullscreen(Hyprland.monitorFor(modelData))
        }
    }

    Variants {
        model: Quickshell.screens
        WorkspaceRail {
            required property var modelData
            readonly property var output: Hyprland.monitorFor(modelData)
            targetScreen: modelData
            theme: shellTheme
            layoutMode: shell.config.workspaceLayout
            frameThickness: shell.config.frameThickness
            workspaces: Workspaces.regular(Hyprland.workspaces.values, output)
            activeWorkspace: output?.activeWorkspace ?? null
            visible: workspaces.length > 0 && !shell.fullscreen(output)
                && (layoutMode === "vertical" || layoutMode === "horizontal")
        }
    }

    Island {
        id: island
        targetScreen: shell.selectedScreen
        visible: !!shell.selectedScreen && !shell.selectedFullscreen
        theme: shellTheme
        settings: shell.config
        workspaceName: shell.activeWorkspace?.name ?? ""
        timeText: clock.date.toLocaleTimeString(Qt.locale(), Locale.ShortFormat)
        batteryLevel: shell.batteryLevel
        charging: shell.battery?.state === UPowerDeviceState.Charging
        canNavigate: shell.workspaces.length > 1
        player: shell.player
        agentCount: agentDiscovery.detectedCount
        notificationsAvailable: !!notificationService.item
        unreadCount: notificationService.item?.unreadCount ?? 0
        Component.onCompleted: shell.islandItem = island
        onNavigate: direction => shell.changeWorkspace(direction)
        onOpenLauncher: shell.togglePage("launcher")
        onOpenControls: shell.togglePage("controls")
        onOpenAgents: shell.togglePage("agents")
        onOpenNotifications: shell.toggleNotifications()
    }

    UtilityPanel {
        targetScreen: shell.selectedScreen
        theme: shellTheme
        discovery: agentDiscovery
        page: shell.page
        configError: shell.configError
        onDismissed: shell.page = ""
    }

    LazyLoader {
        id: notificationService
        active: shell.notificationsEnabled
        Notifications {
            targetScreen: shell.selectedScreen
            theme: shellTheme
            reducedMotion: shell.config.reducedMotion
            suppressed: shell.selectedFullscreen
            topMargin: Math.ceil((shell.selectedScreen?.width ?? 0) < 1120 * shellTheme.scale && island.expanded
                ? island.expandedHeight + 16 : island.compactHeight + 16)
            sideMargin: Math.max(16, shell.config.frameThickness + 8)
        }
    }

    IpcHandler {
        target: "shell"
        function island(): void {
            if (!shell.selectedFullscreen && shell.selectedScreen) {
                shell.page = ""
                if (notificationService.item) notificationService.item.centerOpen = false
                shell.islandItem.toggleKeyboard()
            }
        }
        function launcher(): void { shell.togglePage("launcher") }
        function controls(): void { shell.togglePage("controls") }
        function agents(): void { shell.togglePage("agents") }
        function inbox(): void { shell.toggleNotifications() }
        function workspace(direction: int): void {
            if (direction === -1 || direction === 1)
                shell.changeWorkspace(direction)
        }
        function state(): string {
            return JSON.stringify({
                screen: shell.selectedScreen?.name ?? "",
                workspace: shell.activeWorkspace?.name ?? "",
                battery: shell.batteryLevel < 0 ? null : shell.batteryLevel,
                expanded: shell.islandItem?.expanded ?? false,
                fullscreen: shell.selectedFullscreen,
                page: shell.page,
                agents: agentDiscovery.detectedCount,
                unreadNotifications: notificationService.item?.unreadCount ?? null,
                popups: notificationService.item?.popupCount ?? null,
                configError: shell.configError
            })
        }
    }
}
