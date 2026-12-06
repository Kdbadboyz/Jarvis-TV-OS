import QtQuick
import QtQuick.Window

Item {
    id: scene
    required property Theme theme
    property string customWallpaper: ""
    property string layoutName: "Hybrid"
    property bool home: true
    property bool gaming: false
    property bool animateAmbient: true
    property color sectionGlow: theme.glow

    Wallpaper {
        anchors.fill: parent
        theme: scene.theme
        path: scene.customWallpaper || scene.theme.defaultWallpaper.toString()
        tint: scene.customWallpaper ? appConfig.backgroundTint : 0
    }
    Image {
        anchors.fill: parent
        source: scene.home && scene.layoutName === "Cinema" && !scene.customWallpaper
                ? "../assets/cinema.webp" : ""
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: Math.min(1920, width)
        asynchronous: true
        opacity: scene.theme.light ? 0.20 : 0.70
    }
    Image {
        anchors.fill: parent
        source: scene.gaming ? "../assets/devices/studio.webp" : ""
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: Math.min(1600, width)
        asynchronous: true
        opacity: 0.30
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha(scene.theme.obsidian, scene.home ? 0.86 : 0.91) }
            GradientStop { position: 0.5; color: Qt.alpha(scene.theme.obsidian, scene.home ? 0.33 : 0.77) }
            GradientStop { position: 1; color: Qt.alpha(scene.theme.obsidian, scene.home ? 0.07 : 0.61) }
        }
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0; color: scene.home ? scene.theme.topVeil : Qt.alpha(scene.sectionGlow, 0.24) }
            GradientStop { position: 0.34; color: "transparent" }
            GradientStop { position: 0.91; color: scene.theme.bottomVeil }
            GradientStop { position: 1; color: scene.theme.obsidian }
        }
    }
    Rectangle {
        anchors.fill: parent
        visible: scene.animateAmbient && appConfig.ambientEffects && scene.theme.motion > 0
                 && scene.Window.active
        color: scene.sectionGlow
        opacity: 0.035
        SequentialAnimation on opacity {
            running: parent.visible
            loops: Animation.Infinite
            NumberAnimation { to: 0.12; duration: 5500; easing.type: Easing.InOutSine }
            NumberAnimation { to: 0.035; duration: 5500; easing.type: Easing.InOutSine }
        }
    }
    Rectangle { anchors.fill: parent; visible: appConfig.highContrast; color: "#bd050507" }
}
