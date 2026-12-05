import QtQuick

Column {
    id: dashboard
    required property Theme theme
    required property date now
    signal navigate(string page)
    spacing: theme.px(17)
    PageTitle { theme: dashboard.theme; width: parent.width; title: "Horizon"; subtitle: Qt.formatDate(dashboard.now, "dddd, MMMM d") }
    Flow {
        width: parent.width; spacing: dashboard.theme.gap
        Repeater {
            model: appConfig.horizonOrder.filter(key => !appConfig.hiddenWidgets.includes(key))
            Loader {
                required property string modelData
                width: modelData === "favorites" ? dashboard.width :
                    modelData === "weather" ? (dashboard.width - dashboard.theme.gap) * 0.64 :
                    (dashboard.width - dashboard.theme.gap) * 0.36
                sourceComponent: modelData === "weather" ? weatherWidget : modelData === "favorites" ? favoriteWidget : quickWidget
            }
        }
    }
    Component {
        id: weatherWidget
        Rectangle {
            implicitHeight: dashboard.theme.px(213)
            radius: dashboard.theme.radius; color: dashboard.theme.material; border.color: dashboard.theme.line
            Column {
                anchors.fill: parent; anchors.margins: dashboard.theme.px(16)
                spacing: dashboard.theme.px(8)
                Text {
                    width: parent.width; elide: Text.ElideRight
                    text: weather.icon + "  " + dashboard.theme.temperature(weather.temperature) + "  " + weather.location
                    color: dashboard.theme.ice; font.pixelSize: dashboard.theme.px(34); font.weight: Font.DemiBold
                }
                Text { text: weather.condition + " · Feels " + dashboard.theme.temperature(weather.feelsLike); color: dashboard.theme.muted; font.pixelSize: dashboard.theme.px(18) }
                ForecastStrip { theme: dashboard.theme; width: parent.width }
            }
        }
    }
    Component {
        id: favoriteWidget
        AppShelf { theme: dashboard.theme; title: "Favorites"; apps: library.favorites }
    }
    Component {
        id: quickWidget
        TvButton {
            readonly property string kind: parent.modelData
            theme: dashboard.theme; panel: true
            implicitHeight: theme.px(kind === "clock" ? 213 : 111)
            height: implicitHeight
            largeTitle: kind === "clock"
            symbol: kind === "clock" ? "home" : kind === "system" ? "settings" : kind
            label: kind === "clock" ? theme.time(dashboard.now) : kind === "gaming" ? (gaming.devices[0]?.name || "Gaming") :
                   kind === "media" ? "Media library" : "System information"
            detail: kind === "clock" ? "Local time" : kind === "gaming" ? (gaming.devices[0]?.availability || "No saved devices") :
                    kind === "media" ? library.videos.length + " indexed items" : "Hardware and metrics"
            onInvoked: {
                if (kind === "gaming" && gaming.devices.length) gaming.selectDevice(gaming.devices[0].id)
                dashboard.navigate(kind === "clock" ? "Personalization" : kind === "media" ? "Media" : kind === "gaming" ? "Gaming" : "Advanced")
            }
        }
    }
}
