import QtQuick

Column {
    id: collection
    required property Theme theme
    signal configure()
    property bool immersive: false
    spacing: theme.px(15)
    SectionLabel { theme: collection.theme; text: "Local library" }
    Rectangle {
        visible: library.videos.length === 0
        width: parent.width
        height: collection.theme.px(collection.immersive ? 313 : 134)
        clip: true
        radius: collection.theme.radius
        border.color: collection.theme.line
        color: "#dd121d2c"
        Image {
            anchors.fill: parent
            visible: collection.immersive
            source: visible ? "../assets/cinema.webp" : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: Math.min(collection.width, 1500)
            opacity: 0.29
        }
        Row {
            anchors.left: parent.left
            anchors.leftMargin: collection.theme.px(23)
            anchors.verticalCenter: parent.verticalCenter
            spacing: collection.theme.px(18)
            JarvisIcon {
                width: collection.theme.px(43); height: width
                anchors.verticalCenter: parent.verticalCenter
                symbol: "media"; ink: collection.theme.accent
            }
            Column {
                width: collection.width * 0.66
                spacing: collection.theme.px(4)
                Text {
                    text: appConfig.mediaFolder ? "No videos to show" : "Add your media library"
                    color: collection.theme.ice
                    font.pixelSize: collection.theme.px(collection.immersive ? 41 : 23)
                    font.weight: Font.DemiBold
                }
                Text {
                    width: parent.width
                    text: library.mediaMessage
                    color: collection.theme.muted
                    wrapMode: Text.WordWrap
                    font.pixelSize: collection.theme.px(17)
                }
            }
        }
        TvButton {
            anchors.right: parent.right; anchors.rightMargin: theme.px(20)
            anchors.verticalCenter: parent.verticalCenter
            theme: collection.theme; compact: true; symbol: "folder"; label: "Choose folder"
            width: theme.px(190)
            onInvoked: collection.configure()
        }
    }
    TileGrid {
        width: parent.width
        visible: tiles.length > 0
        theme: collection.theme
        tiles: library.videos.map(video => ({
            name: video.name, detail: "", artwork: video.artwork, symbol: "media", path: video.path
        }))
        onChosen: tile => library.playVideo(tile.path)
    }
}
