import QtQuick
import QtQuick.Window

Column {
    id: view
    required property Theme theme
    required property bool advanced
    signal navigate(string page)
    signal legacy()
    property string selection: ""
    spacing: theme.px(20)

    PageTitle {
        theme: view.theme; width: parent.width
        title: view.advanced ? "Advanced settings" : "Settings"
        subtitle: view.advanced ? "Device administration and diagnostics." : "Make this TV work the way you want."
    }
    TileGrid {
        width: parent.width; theme: view.theme
        tiles: view.advanced ? [
            {name: "Hardware information", detail: Qt.platform.os + " · " + Screen.width + " × " + Screen.height, id: "hardware"},
            {name: "Performance", detail: "Monitoring planned", id: "future"},
            {name: "Network configuration", detail: "Advanced networking planned", id: "future"},
            {name: "Services & processes", detail: "Service management planned", id: "future"},
            {name: "Streaming diagnostics", detail: "View installed client availability", id: "gaming"},
            {name: "System logs", detail: "Log viewer planned", id: "future"},
            {name: "Remote administration", detail: "Central management planned", id: "future"},
            {name: "Launcher controls", detail: "X11 Menu override and startup", id: "legacy"}
        ] : [
            {name: "Personalization", detail: "Layout, accent, favorites and motion", mark: "↗", id: "personal"},
            {name: "Network & internet", detail: "System integration planned", id: "future"},
            {name: "Display & audio", detail: "Launcher size and wallpaper", id: "legacy"},
            {name: "Controllers & accessories", detail: "Open the gaming client for setup", id: "gaming"},
            {name: "Profiles & preferences", detail: "This device's launcher settings", id: "legacy"},
            {name: "System updates", detail: "Managed updates planned", id: "future"},
            {name: "Advanced settings", detail: "Hardware and administration", id: "advanced"},
            {name: "Weather location", detail: "Automatic detection or a city", id: "legacy"}
        ]
        onChosen: tile => {
            switch (tile.id) {
            case "personal": view.navigate("Personalization"); break
            case "advanced": view.navigate("Advanced"); break
            case "legacy": view.legacy(); break
            case "gaming": view.navigate("Gaming"); break
            case "hardware": view.selection = tile.detail; break
            default: view.selection = tile.name + " is planned for a future release."
            }
        }
    }
    Text {
        width: parent.width; wrapMode: Text.WordWrap
        color: view.theme.muted; font.pixelSize: view.theme.px(17)
        text: view.selection
        visible: text !== ""
    }
}
