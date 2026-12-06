import QtQuick
import QtQuick.Dialogs
import "Palette.js" as Palette

Column {
    id: view
    required property Theme theme
    signal accentSettings()
    property string preview: appConfig.themeName
    spacing: theme.px(17)
    PageTitle { theme: view.theme; width: parent.width; title: "Theme gallery"; subtitle: "Preview a theme in your current home layout." }

    Row {
        width: parent.width
        spacing: view.theme.gap
        Rectangle {
            id: screen
            width: (view.width - view.theme.gap) * 0.53
            height: width * 9 / 16
            color: previewTheme.obsidian; radius: view.theme.radius
            clip: true
            Theme { id: previewTheme; viewportWidth: 1440; nameOverride: view.preview }
            VisualScene {
                anchors.fill: parent; theme: previewTheme; animateAmbient: false
                layoutName: appConfig.homeLayout
                customWallpaper: appConfig.themeWallpapers[view.preview] ? "file://" + appConfig.themeWallpapers[view.preview] : ""
            }
            HomeView {
                x: screen.width * 0.04; y: screen.height * 0.045
                width: 1325
                theme: previewTheme; layoutName: appConfig.homeLayout
                scale: screen.width / 1440
                transformOrigin: Item.TopLeft
                enabled: false
            }
        }
        Column {
            width: (view.width - view.theme.gap) * 0.47
            anchors.verticalCenter: parent.verticalCenter
            spacing: view.theme.px(16)
            PageTitle { theme: view.theme; width: parent.width; title: view.preview; subtitle: appConfig.homeLayout }
            TvButton {
                theme: view.theme; compact: true; width: theme.px(216); label: "Apply " + view.preview
                onInvoked: { appConfig.timedThemes = false; appConfig.themeName = view.preview }
            }
            TvButton {
                theme: view.theme; compact: true; width: theme.px(252); label: "Set theme wallpaper"
                onInvoked: wallpaperPicker.open()
            }
            TvButton {
                theme: view.theme; compact: true; width: theme.px(252); label: "Use default wallpaper"
                visible: !!appConfig.themeWallpapers[view.preview]
                onInvoked: appConfig.setThemeWallpaper(view.preview, "")
            }
        }
    }
    Grid {
        width: parent.width; columns: 4; spacing: view.theme.gap
        Repeater {
            model: Palette.names
            TvButton {
                required property string modelData
                width: (view.width - 3 * view.theme.gap) / 4
                theme: view.theme; panel: true; branded: true
                surfaceColor: Palette.palette(modelData)[1]
                artwork: "../assets/previews/" + Palette.slug(modelData) + ".webp"
                artworkOpacity: 0.65
                artworkFit: Image.PreserveAspectFit
                height: theme.px(110)
                label: modelData
                detail: modelData === appConfig.themeName && !appConfig.timedThemes ? "Current theme" : ""
                selected: modelData === view.preview
                onInvoked: view.preview = modelData
            }
        }
    }
    Flow {
        width: parent.width; spacing: view.theme.gap
        Repeater {
            model: [
                ["Contrast", appConfig.highContrast], ["Automatic day/night", appConfig.timedThemes],
                ["Ambient light", appConfig.ambientEffects], ["Performance mode", appConfig.lowPerformance],
                ["Interface sounds", appConfig.interfaceSounds], ["Reduced motion", appConfig.reducedMotion]
            ]
            TvButton {
                required property int index
                required property var modelData
                theme: view.theme; compact: true; width: theme.px(250)
                label: modelData[0] + " · " + (modelData[1] ? "On" : "Off")
                onInvoked: {
                    switch (index) {
                    case 0: appConfig.highContrast = !appConfig.highContrast; break
                    case 1: appConfig.timedThemes = !appConfig.timedThemes; break
                    case 2: appConfig.ambientEffects = !appConfig.ambientEffects; break
                    case 3: appConfig.lowPerformance = !appConfig.lowPerformance; break
                    case 4: appConfig.interfaceSounds = !appConfig.interfaceSounds; break
                    case 5: appConfig.reducedMotion = !appConfig.reducedMotion; break
                    }
                }
            }
        }
        TvButton {
            theme: view.theme; compact: true; width: theme.px(250)
            label: appConfig.useCustomAccent ? "Use theme accent" : "Use saved accent"
            onInvoked: appConfig.useCustomAccent = !appConfig.useCustomAccent
        }
        TvButton {
            theme: view.theme; compact: true; width: theme.px(250); label: "Customize accent"
            onInvoked: view.accentSettings()
        }
    }
    FileDialog {
        id: wallpaperPicker
        title: "Choose a theme wallpaper"
        nameFilters: ["Images (*.png *.jpg *.jpeg *.webp)"]
        onAccepted: {
            const url = selectedFile.toString()
            if (url.startsWith("file://")) appConfig.setThemeWallpaper(view.preview, decodeURIComponent(url.slice(7)))
        }
    }
}
