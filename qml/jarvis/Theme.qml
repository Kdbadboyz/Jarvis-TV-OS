import QtQuick

QtObject {
    required property real viewportWidth
    readonly property real scale: Math.max(0.67, Math.min(2.2, viewportWidth / 1600)) * appConfig.scale
    readonly property color obsidian: "#080C14"
    readonly property color slate: "#182434"
    readonly property color surface: "#141e2c"
    readonly property color line: "#2b3c4e"
    readonly property color ice: "#E1E9F4"
    readonly property color muted: "#adbed1"
    readonly property color accent: appConfig.highlightColor
    readonly property color positive: "#8ADBB6"
    readonly property int motion: appConfig.reducedMotion ? 0 : 210
    readonly property real gap: px(19)
    readonly property real radius: px(21)
    readonly property string family: "Sans Serif"

    function degrees(value) {
        return appConfig.temperatureUnit === "F" ? Math.round(value * 9 / 5 + 32) : value
    }
    function temperature(text) {
        const value = parseFloat(text)
        return isNaN(value) ? "—" : degrees(value) + "°" + appConfig.temperatureUnit
    }
    function time(date) {
        return Qt.formatTime(date, appConfig.clock24Hour ? "HH:mm" : "h:mm AP")
    }
    function px(value) { return Math.max(1, Math.round(value * scale)) }
}
