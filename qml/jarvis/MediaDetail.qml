import QtQuick

Column {
    id: view
    required property Theme theme
    required property var entry
    readonly property var info: library.metadata
    spacing: theme.px(24)
    function minutes(value) {
        return Math.floor(value / 60) + ":" + String(Math.floor(value % 60)).padStart(2, "0")
    }

    Row {
        width: parent.width; spacing: view.theme.gap * 2
        Rectangle {
            width: parent.width * 0.38; height: view.theme.px(395)
            radius: view.theme.radius; color: view.theme.slate; clip: true
            Image {
                anchors.fill: parent; source: view.entry?.artwork || ""
                fillMode: Image.PreserveAspectCrop; asynchronous: true
            }
            JarvisIcon {
                anchors.centerIn: parent; visible: !view.entry?.artwork
                width: view.theme.px(100); height: width
                ink: view.theme.accent; symbol: "media"
            }
        }
        Column {
            width: parent.width * 0.55
            anchors.verticalCenter: parent.verticalCenter
            spacing: view.theme.px(18)
            PageTitle {
                theme: view.theme; width: parent.width
                title: view.info.title || view.entry?.name || "Media unavailable"
                subtitle: [view.entry?.kind, view.info.duration ? view.minutes(view.info.duration) : "",
                           view.info.resolution, view.info.date].filter(value => value).join("  ·  ")
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                visible: !!text
                color: view.theme.muted; font.pixelSize: view.theme.px(19)
                text: [view.info.artist, view.info.album, view.info.genre].filter(value => value).join("  ·  ")
            }
            Rectangle {
                visible: view.info.duration > 0 && view.info.resume > 0
                width: parent.width; height: view.theme.px(6); radius: height / 2; color: view.theme.line
                Rectangle {
                    width: parent.width * Math.min(1, (view.info.resume || 0) / (view.info.duration || 1))
                    height: parent.height; radius: parent.radius; color: view.theme.accent
                }
            }
            TvButton {
                theme: view.theme; compact: true; symbol: "media"
                width: theme.px(218)
                label: view.info.resume > 0 && library.resumeSupported ? "Resume · " + view.minutes(view.info.resume) : "Play"
                enabled: !!view.entry?.path
                onInvoked: library.playVideo(view.entry.path)
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                text: library.mediaMessage; color: view.theme.muted; font.pixelSize: view.theme.px(17)
            }
        }
    }
}
