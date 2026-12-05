import QtQuick
import "Palette.js" as Palette

Column {
    id: view
    required property Theme theme
    signal navigate(string page)
    signal legacy()
    property string preview: appConfig.homeLayout
    spacing: theme.px(19)

    PageTitle { theme: view.theme; width: parent.width; title: "Personalization"; subtitle: "Choose how this TV looks and feels." }
    TvButton {
        theme: view.theme; compact: true; width: theme.px(205)
        symbol: "paint"; label: "Theme gallery"
        onInvoked: view.navigate("Themes")
    }
    Row {
        width: parent.width
        spacing: view.theme.gap
        Repeater {
            model: ["Hybrid", "Cinema", "Horizon"]
            Column {
                required property string modelData
                width: (view.width - 2 * view.theme.gap) / 3
                spacing: view.theme.px(8)
                Rectangle {
                    id: frame
                    width: parent.width
                    height: width * 9 / 16
                    color: "#152337"
                    radius: view.theme.radius
                    clip: true
                    Image {
                        anchors.fill: parent
                        source: modelData === "Cinema" ? "../assets/cinema.webp" : modelData === "Hybrid" ? "../assets/alpine.webp" : ""
                        fillMode: Image.PreserveAspectCrop
                    }
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            GradientStop { position: 0; color: "#20233443" }
                            GradientStop { position: 1; color: "#ee080c14" }
                        }
                    }
                    HomeView {
                        theme: Theme { viewportWidth: 1600 }
                        width: 1510
                        scale: frame.width / 1600
                        x: frame.width * 0.028; y: frame.height * 0.05
                        transformOrigin: Item.TopLeft
                        layoutName: modelData
                        enabled: false
                    }
                    Rectangle {
                        anchors.fill: parent; color: "transparent"; radius: frame.radius
                        border.color: view.preview === modelData ? view.theme.accent : view.theme.line
                        border.width: view.theme.px(2)
                    }
                    MouseArea { anchors.fill: parent; onClicked: { view.preview = modelData; layoutChoice.forceActiveFocus() } }
                }
                TvButton {
                    id: layoutChoice
                    theme: view.theme; width: parent.width; compact: true
                    label: modelData + (appConfig.homeLayout === modelData ? "  ✓" : "")
                    selected: view.preview === modelData
                    onInvoked: view.preview = modelData
                }
            }
        }
    }
    TvButton {
        theme: view.theme
        width: parent.width; compact: true
        label: "Apply " + view.preview
        onInvoked: { appConfig.homeLayout = view.preview; view.navigate("Home") }
    }
    Row {
        width: parent.width
        spacing: view.theme.gap
        Repeater {
            model: [
                {name: "Accent & wallpaper", icon: "paint"},
                {name: "Temperature: °" + appConfig.temperatureUnit, icon: "weather"},
                {name: appConfig.clock24Hour ? "Clock: 24-hour" : "Clock: 12-hour", icon: "time"},
                {name: appConfig.reducedMotion ? "Motion: Reduced" : "Motion: Full", icon: "settings"},
                {name: "Edit favorites", icon: "star"}
            ]
            TvButton {
                required property int index
                required property var modelData
                theme: view.theme; panel: true
                width: (view.width - 4 * view.theme.gap) / 5
                height: theme.px(88)
                symbol: modelData.icon; label: modelData.name
                onInvoked: {
                    switch (index) {
                    case 0: view.legacy(); break
                    case 1: appConfig.temperatureUnit = appConfig.temperatureUnit === "C" ? "F" : "C"; break
                    case 2: appConfig.clock24Hour = !appConfig.clock24Hour; break
                    case 3: appConfig.reducedMotion = !appConfig.reducedMotion; break
                    case 4: view.navigate("Favorites"); break
                    }
                }
            }
        }
    }
    Row {
        spacing: view.theme.gap
        TvButton {
            theme: view.theme; compact: true; width: theme.px(255)
            label: appConfig.showRecents ? "Hybrid recents: On" : "Hybrid recents: Off"
            onInvoked: appConfig.showRecents = !appConfig.showRecents
        }
        TvButton {
            theme: view.theme; compact: true; width: theme.px(285)
            label: appConfig.hiddenWidgets.includes("system") ? "Horizon system widget: Off" : "Horizon system widget: On"
            onInvoked: appConfig.toggleWidget("system")
        }
    }
    TvButton {
        theme: view.theme; compact: true; width: theme.px(230)
        label: "Horizon widgets"
        onInvoked: view.navigate("Widgets")
    }
}
