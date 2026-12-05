import QtQuick
import "Palette.js" as Palette

Column {
    id: view
    required property Theme theme
    property string preview: appConfig.themeName
    readonly property var colors: Palette.palette(preview)
    spacing: theme.px(18)
    PageTitle { theme: view.theme; width: parent.width; title: "Themes & contrast" }
    Rectangle {
        width: parent.width; height: view.theme.px(225); radius: view.theme.radius
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: view.colors[0] }
            GradientStop { position: 0.68; color: view.colors[5] }
            GradientStop { position: 1; color: view.colors[6] }
        }
        Column {
            anchors.centerIn: parent
            spacing: view.theme.px(14)
            Text { text: view.preview; color: "#ffffff"; font.pixelSize: view.theme.px(51); font.weight: Font.Bold }
            Row {
                spacing: view.theme.px(12)
                Repeater {
                    model: [view.colors[1], view.colors[4], view.colors[5], view.colors[6]]
                    Rectangle {
                        required property color modelData
                        width: view.theme.px(34); height: width; radius: width / 2; color: modelData
                        border.color: "#c0ffffff"
                    }
                }
            }
        }
    }
    Grid {
        width: parent.width; columns: 3; spacing: view.theme.gap
        Repeater {
            model: Palette.names
            TvButton {
                required property string modelData
                width: (view.width - 2 * view.theme.gap) / 3
                theme: view.theme; panel: true
                surfaceColor: Palette.palette(modelData)[1]
                height: theme.px(82)
                label: modelData
                detail: modelData === appConfig.themeName ? "Current theme" : ""
                selected: modelData === view.preview
                onInvoked: view.preview = modelData
            }
        }
    }
    Row {
        spacing: view.theme.gap
        TvButton {
            theme: view.theme; compact: true; width: theme.px(212); label: "Apply " + view.preview
            onInvoked: appConfig.themeName = view.preview
        }
        TvButton {
            theme: view.theme; compact: true; width: theme.px(245)
            label: appConfig.highContrast ? "High contrast: On" : "High contrast: Off"
            onInvoked: appConfig.highContrast = !appConfig.highContrast
        }
        TvButton {
            theme: view.theme; compact: true; width: theme.px(245)
            label: appConfig.useCustomAccent ? "Use theme accent" : "Use saved accent"
            onInvoked: appConfig.useCustomAccent = !appConfig.useCustomAccent
        }
    }
}
