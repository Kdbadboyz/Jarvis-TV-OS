import QtQuick

Column {
    id: collection
    required property Theme theme
    signal configure()
    signal details(var entry)
    property bool immersive: false
    property bool showHistory: true
    spacing: theme.px(17)
    Repeater {
        model: [
            {name: "Continue watching", items: collection.showHistory ? library.recentlyOpened.filter(item => item.resume > 0).slice(0, 8) : []},
            {name: "Recently opened", items: collection.showHistory ? library.recentlyOpened.filter(item => !item.resume).slice(0, 8) : []},
            {name: "Movies", items: library.videos.filter(item => item.kind === "Movies")},
            {name: "TV shows", items: library.videos.filter(item => item.kind === "TV shows")},
            {name: "Music", items: library.videos.filter(item => item.kind === "Music")}
        ]
        Column {
            required property var modelData
            visible: modelData.items.length > 0
            width: collection.width; spacing: collection.theme.px(9)
            SectionLabel { theme: collection.theme; text: parent.modelData.name }
            Grid {
                id: shelf
                width: parent.width; spacing: collection.theme.gap
                readonly property string kind: parent.modelData.items[0]?.kind || "Movies"
                readonly property real tileWidth: collection.theme.px(kind === "Movies" ? 152 : kind === "Music" ? 168 : 254)
                columns: Math.max(1, Math.floor((width + spacing) / (tileWidth + spacing)))
                Repeater {
                    model: shelf.parent.modelData.items
                    TvButton {
                        required property var modelData
                        theme: collection.theme; panel: true
                        width: shelf.tileWidth
                        height: collection.theme.px(modelData.kind === "Movies" ? 228 : modelData.kind === "Music" ? 168 : 146)
                        artwork: modelData.artwork
                        artworkOpacity: modelData.artwork ? 0.54 : 0
                        branded: !!modelData.artwork
                        surfaceColor: modelData.artwork ? "#121622" : theme.material
                        symbol: "media"
                        label: modelData.name
                        detail: modelData.resume ? "Resume at " + Math.floor(modelData.resume / 60) + ":" +
                            String(Math.floor(modelData.resume % 60)).padStart(2, "0") : modelData.kind
                        onInvoked: collection.details(modelData)
                    }
                }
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
