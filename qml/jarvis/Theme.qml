import QtQuick
import "Palette.js" as Palette

QtObject {
    required property real viewportWidth
    readonly property real scale: Math.max(0.67, Math.min(2.2, viewportWidth / 1600)) * appConfig.scale
    readonly property var palette: Palette.palette(appConfig.themeName)
    readonly property color obsidian: appConfig.highContrast ? "#060608" : palette[0]
    readonly property color slate: appConfig.highContrast ? "#242428" : palette[1]
    readonly property color surface: appConfig.highContrast ? "#18181c" : palette[2]
    readonly property color line: appConfig.highContrast ? "#9c9ca9" : palette[3]
    readonly property color accent: appConfig.highContrast ? "#FFF28A" :
        appConfig.autoAccentColor || appConfig.useCustomAccent ? appConfig.highlightColor : palette[4]
    readonly property color glow: palette[5]
    readonly property color accentAlt: palette[6]
    readonly property color ice: "#F4F6FF"
    readonly property color muted: appConfig.highContrast ? "#FFFFFF" : palette[7]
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
