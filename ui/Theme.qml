import QtQuick

QtObject {
    required property var settings
    property bool systemDark: true
    readonly property bool dark: settings.theme === "system" ? systemDark : settings.theme === "dark"
    readonly property real scale: settings.scale
    readonly property color surface: dark
        ? (settings.reducedTransparency ? "#21262d" : "#f021262d")
        : (settings.reducedTransparency ? "#f5f6f8" : "#f5f5f6f8")
    readonly property color raised: dark ? "#303842" : "#e5e9ee"
    readonly property color foreground: dark ? "#edf2f7" : "#1d2631"
    readonly property color secondary: dark ? "#abb7c6" : "#49576a"
    readonly property color accent: settings.accent || (dark ? "#81baf7" : "#235b9e")
    readonly property color border: dark ? "#424c58" : "#c1ccd8"
    readonly property color healthy: dark ? "#84d8ab" : "#266a48"
    readonly property color caution: dark ? "#f2c675" : "#875920"
    readonly property color critical: dark ? "#f1a2a1" : "#9b352e"
    readonly property real controlRadius: 12 * scale
    readonly property real panelRadius: 22 * scale
    readonly property int motionDuration: settings.reducedMotion ? 0 : 220
}
