import QtQuick

Column {
    id: view
    required property Theme theme
    required property string entity
    property bool fromNotification: false
    spacing: theme.px(16)

    Component.onCompleted: fromNotification ? cameras.openNotificationCamera(entity) : cameras.openCamera(entity)
    Component.onDestruction: cameras.closeCamera()

    PageTitle {
        theme: view.theme; width: parent.width
        title: cameras.selected.name || view.entity.replace(/^camera\./, "").replace(/_/g, " ")
        subtitle: [cameras.selected.room, cameras.live ? "Live · MJPEG" : "Snapshot"].filter(value => value).join(" · ")
    }
    Row {
        spacing: view.theme.gap
        TvButton {
            theme: view.theme; compact: true; symbol: "update"; width: theme.px(220)
            label: "Refresh snapshot"
            visible: !cameras.live && !cameras.liveLoading
            onInvoked: cameras.refreshSnapshot()
        }
        TvButton {
            theme: view.theme; compact: true; symbol: "media"; width: theme.px(200)
            label: cameras.live || cameras.liveLoading ? "Stop live view" : "Try live view"
            visible: cameras.selected.available || cameras.live || cameras.liveLoading
            onInvoked: cameras.live || cameras.liveLoading ? cameras.stopLive() : cameras.startLive()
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
            text: cameras.liveLoading ? "Connecting to live view…" : cameras.snapshotLoading ? "Loading snapshot…" :
                (cameras.snapshotUrl ? "" : (cameras.snapshotStatus || "No snapshot"))
            color: view.theme.ice
            font.pixelSize: view.theme.px(22)
        }
    }
    Text {
        visible: text !== ""
        width: parent.width; wrapMode: Text.WordWrap
        color: view.theme.muted; font.pixelSize: view.theme.px(17)
        text: cameras.snapshotUrl && cameras.snapshotStatus ? cameras.snapshotStatus :
              cameras.selected.streamAdvertised && !cameras.live ? "Home Assistant advertises streaming. Jarvis can try the MJPEG endpoint." : ""
    }
}
