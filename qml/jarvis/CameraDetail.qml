import QtQuick

Column {
    id: view
    required property Theme theme
    required property string entity
    spacing: theme.px(16)

    Component.onCompleted: cameras.openCamera(entity)
    Component.onDestruction: cameras.closeCamera()

    PageTitle {
        theme: view.theme; width: parent.width
        title: cameras.selected.name || "Camera"
        subtitle: [cameras.selected.room, "Snapshot"].filter(value => value).join(" · ")
    }
    Row {
        spacing: view.theme.gap
        TvButton {
            theme: view.theme; compact: true; symbol: "update"; width: theme.px(220)
            label: "Refresh snapshot"
            onInvoked: cameras.refreshSnapshot()
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(1, view.width - view.theme.px(245))
            wrapMode: Text.WordWrap
            color: view.theme.muted; font.pixelSize: view.theme.px(17)
            text: cameras.selected.streamAdvertised
                ? "Home Assistant advertises streaming. Jarvis displays still images here."
                : "On-demand still image."
        }
    }
    Rectangle {
        width: Math.min(view.width, height * 16 / 9)
        height: Math.min(view.width * 9 / 16, view.theme.px(540))
        radius: view.theme.radius
        clip: true
        color: view.theme.obsidian
        border.color: view.theme.line
        Image {
            anchors.fill: parent
            anchors.margins: view.theme.px(2)
            fillMode: Image.PreserveAspectFit
            cache: false
            source: cameras.snapshotUrl
        }
        Text {
            anchors.centerIn: parent
            width: parent.width * 0.85
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            visible: text !== ""
            text: cameras.snapshotLoading ? "Loading snapshot…" :
                cameras.snapshotStatus || (cameras.snapshotUrl ? "" : "No snapshot")
            color: view.theme.ice
            font.pixelSize: view.theme.px(22)
        }
    }
}
