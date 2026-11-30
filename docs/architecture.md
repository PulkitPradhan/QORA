# Wayland shell implementation plan

Quickshell owns layer surfaces, monitor events, workspace events and system service bindings. Rust is reserved for data collection and normalization where Qt has no equivalent. The first native interface is agent discovery using versioned JSON. A long-lived local IPC transport is deferred to the point where incremental updates require one.

## Work sequence

1. Add the standalone launcher and private compositor smoke test.
2. Implement validated configuration, design tokens, a keyboard and pointer island, and workspace controls.
3. Verify the input-transparent desktop frame and real notification delivery independently.
4. Add desktop-entry search, a workspace rail and native system controls through framework services.
5. Integrate read-only agent discovery and verify provider contracts before exposing metrics.
6. Run the smoke test, inspect runtime output, and record measurements with the test conditions.

## Why Qt Quick first

Qt Quick supplies antialiased shapes and animated geometry. Quickshell supplies layer-shell regions, monitor models and event-driven service bindings. Smithay Client Toolkit would need a separate renderer and more protocol integration. Iced and Slint would also need layer-shell and service integration. GTK4 has an external layer-shell library and would still require desktop service adapters. This evaluation was architectural, with no cross-framework resource benchmarks.

## Environment

The development host is Omarchy 4.5.0 with Hyprland 0.56.2, Quickshell 0.3.2 and Qt 6.12. The native output is 1920×1080 at scale 1. The RTX 5060 Laptop GPU reports 8151 MiB of memory and driver 615.78.08. The existing Quickshell instance owns desktop notifications.

## Upstream contracts

- [Quickshell layer surfaces and regions](https://quickshell.org/docs/v0.3.2/types/Quickshell.Wayland/PanelWindow/)
- [Quickshell compositor bindings](https://quickshell.org/docs/v0.3.2/types/Quickshell.Hyprland/Hyprland/)
- [Hyprland IPC](https://wiki.hypr.land/IPC/)
- [Quickshell notifications](https://quickshell.org/docs/v0.3.2/types/Quickshell.Services.Notifications/NotificationServer/)
- [Desktop Notifications Specification](https://specifications.freedesktop.org/notification-spec/latest/)
- [Apple Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/)
- [Caelestia source](https://github.com/caelestia-dots/shell)

Quickshell is a runtime dependency. The shell's visual components are original and use system typefaces. Project license text is provided at the repository root.
