import QtQuick
import "Palette.js" as Palette

QtObject {
    required property real viewportWidth
    readonly property real scale: Math.max(0.67, Math.min(2.2, viewportWidth / 1600)) * appConfig.scale
    property string nameOverride: ""
    property int hour: new Date().getHours()
    property Timer schedule: Timer {
        interval: 60000
        running: appConfig.timedThemes
        repeat: true
        onTriggered: parentTheme.hour = new Date().getHours()
    }
    id: parentTheme
    readonly property string themeName: nameOverride || (appConfig.timedThemes
        ? (hour >= 7 && hour < 19 ? "Pearl" : "Obsidian") : appConfig.themeName)
    readonly property bool light: themeName === "Pearl" && !appConfig.highContrast
    readonly property var palette: Palette.palette(themeName)
    readonly property url defaultWallpaper: Qt.resolvedUrl("../assets/wallpapers/" + Palette.slug(themeName) + ".webp")
    readonly property color material: Qt.alpha(surface, appConfig.highContrast || appConfig.lowPerformance ? 1 : palette[10])
    readonly property color shadow: Qt.alpha("#01020a", palette[11])
    readonly property color topVeil: palette[12]
    readonly property color bottomVeil: palette[13]
    readonly property real navigationRadius: px(palette[14] ? 28 : palette[9])
    readonly property color obsidian: appConfig.highContrast ? "#060608" : palette[0]
    readonly property color slate: appConfig.highContrast ? "#242428" : palette[1]
    readonly property color surface: appConfig.highContrast ? "#18181c" : palette[2]
    readonly property color line: appConfig.highContrast ? "#9c9ca9" : palette[3]
    readonly property color accent: appConfig.highContrast ? "#FFF28A" :
        appConfig.autoAccentColor || appConfig.useCustomAccent ? appConfig.highlightColor : palette[4]
    readonly property color glow: palette[5]
    readonly property color accentAlt: palette[6]
    readonly property color ice: appConfig.highContrast ? "#FFFFFF" : palette[7]
    readonly property color muted: appConfig.highContrast ? "#FFFFFF" : palette[8]
    readonly property color positive: light ? "#216345" : "#a7efc4"
    readonly property int motion: appConfig.reducedMotion || appConfig.lowPerformance ? 0 : 230
    readonly property real gap: px(19)
    readonly property real radius: px(palette[9])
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
