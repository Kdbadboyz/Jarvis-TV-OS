import QtQuick

Column {
    id: collection
    required property Theme theme
    signal configure()
    property bool immersive: false
    property bool showHistory: true
    spacing: theme.px(17)
    Repeater {
        model: [
            {name: library.resumeSupported ? "Recently opened · Resume with mpv" : "Recently opened", items: collection.showHistory ? library.recentlyOpened.slice(0, 8) : []},
            {name: "Movies", items: library.videos.filter(item => item.kind === "Movies")},
            {name: "TV shows", items: library.videos.filter(item => item.kind === "TV shows")},
            {name: "Music", items: library.videos.filter(item => item.kind === "Music")}
        ]
        Column {
            required property var modelData
            visible: modelData.items.length > 0
            width: collection.width; spacing: collection.theme.px(9)
            SectionLabel { theme: collection.theme; text: parent.modelData.name }
            TileGrid {
                width: parent.width; theme: collection.theme
                tiles: parent.modelData.items.map(item => ({
                    name: item.name, detail: item.kind, artwork: item.artwork, symbol: "media", path: item.path
                }))
                onChosen: tile => library.playVideo(tile.path)
            }
        }
    }
    Rectangle {
        visible: library.videos.length === 0
        width: parent.width
        height: collection.theme.px(collection.immersive ? 250 : 126)
        color: collection.theme.surface
        border.color: collection.theme.line
        radius: collection.theme.radius
        Row {
            anchors.left: parent.left; anchors.leftMargin: collection.theme.px(19)
            anchors.verticalCenter: parent.verticalCenter; spacing: collection.theme.px(15)
            JarvisIcon {
                width: collection.theme.px(41); height: width
                anchors.verticalCenter: parent.verticalCenter; symbol: "folder"; ink: collection.theme.accent
            }
            Column {
                width: collection.width * 0.62
                Text { text: "Local library"; color: collection.theme.ice; font.pixelSize: collection.theme.px(30); font.weight: Font.Bold }
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    text: library.mediaMessage
                    color: collection.theme.muted; font.pixelSize: collection.theme.px(17)
                }
            }
        }
        TvButton {
            anchors.right: parent.right; anchors.rightMargin: theme.px(18)
            anchors.verticalCenter: parent.verticalCenter
            theme: collection.theme; compact: true; symbol: "folder"; label: "Add folder"
            onInvoked: collection.configure()
        }
    }
}
