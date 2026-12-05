import QtQuick

Column {
    id: panel
    required property Theme theme
    readonly property var names: ({weather: "Weather", clock: "Clock", gaming: "Gaming devices", media: "Media", favorites: "Favorites", system: "System information"})
    spacing: theme.px(13)
    PageTitle { theme: panel.theme; width: parent.width; title: "Horizon widgets" }
    Repeater {
        model: appConfig.horizonOrder
        Row {
            required property string modelData
            width: parent.width; spacing: panel.theme.gap
            TvButton {
                theme: panel.theme; compact: true; width: theme.px(355)
                label: panel.names[parent.modelData] + (appConfig.hiddenWidgets.includes(parent.modelData) ? " · Off" : " · On")
                onInvoked: appConfig.toggleWidget(parent.modelData)
            }
            TvButton { theme: panel.theme; compact: true; label: "Move earlier"; onInvoked: appConfig.moveWidget(parent.modelData, -1) }
            TvButton { theme: panel.theme; compact: true; label: "Move later"; onInvoked: appConfig.moveWidget(parent.modelData, 1) }
        }
    }
}
