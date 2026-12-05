import QtQuick

Column {
    id: view
    required property Theme theme
    signal navigate(string page)
    signal legacy()
    property string preview: appConfig.homeLayout
    spacing: theme.px(20)

    PageTitle {
        theme: view.theme; width: parent.width
        title: "Personalization"
        subtitle: "Preview a home style and apply it to this TV."
    }
    Row {
        width: parent.width
        spacing: view.theme.gap
        Repeater {
            model: [
                {name: "Hybrid", detail: "Clock, live weather and favorites"},
                {name: "Cinema", detail: "Immersive artwork and entertainment"},
                {name: "Horizon", detail: "A modular dashboard"}
            ]
            TvButton {
                required property var modelData
                theme: view.theme
                width: (view.width - 2 * view.theme.gap) / 3
                height: theme.px(98)
                panel: true
                label: modelData.name
                detail: modelData.detail
                selected: view.preview === modelData.name
                mark: appConfig.homeLayout === modelData.name ? "✓" : ""
                onInvoked: view.preview = modelData.name
            }
        }
    }
    Rectangle {
        id: previewFrame
        width: parent.width
        height: view.theme.px(218)
        radius: view.theme.radius
        clip: true
        color: "#0a111d"
        border.color: view.theme.line
        HomeView {
            theme: Theme { viewportWidth: previewFrame.width * 0.45 }
            x: view.theme.px(13)
            y: x
            width: previewFrame.width * 1.51
            transformOrigin: Item.TopLeft
            scale: 0.65
            layoutName: view.preview
            enabled: false
        }
    }
    TvButton {
        theme: view.theme; compact: true
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width
        label: "Apply " + view.preview
        selected: appConfig.homeLayout === view.preview
        onInvoked: { appConfig.homeLayout = view.preview; view.navigate("Home") }
    }
    Row {
        spacing: view.theme.gap
        TvButton {
            theme: view.theme; compact: true; width: theme.px(208)
            label: "Motion: " + (appConfig.reducedMotion ? "Reduced" : "Full")
            onInvoked: appConfig.reducedMotion = !appConfig.reducedMotion
        }
        TvButton {
            theme: view.theme; compact: true; width: theme.px(194)
            label: "Wallpapers & accent"
            onInvoked: view.legacy()
        }
        TvButton {
            theme: view.theme; compact: true
            label: "Edit favorites"
            onInvoked: view.navigate("Favorites")
        }
    }
}
