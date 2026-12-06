import QtQuick

Rectangle {
    id: notice
    required property Theme theme
    required property string cameraName
    signal viewCamera()
    signal dismiss()
    function focusActions() { viewButton.forceActiveFocus() }
    implicitHeight: content.implicitHeight + theme.px(30)
    radius: theme.radius
    color: theme.slate
    border.color: theme.accent

    Column {
        id: content
        anchors.left: parent.left; anchors.right: parent.right
        anchors.top: parent.top; anchors.margins: notice.theme.px(15)
        spacing: notice.theme.px(10)
        PageTitle { theme: notice.theme; width: parent.width; title: notice.cameraName; subtitle: "Doorbell" }
        Rectangle {
            width: parent.width
            height: notice.theme.px(176)
            color: notice.theme.obsidian
            radius: notice.theme.radius
            clip: true
            Image { anchors.fill: parent; source: doorbellCamera.snapshotUrl; cache: false; fillMode: Image.PreserveAspectFit }
            Text {
                visible: !doorbellCamera.snapshotUrl
                anchors.centerIn: parent; width: parent.width * 0.9
                wrapMode: Text.WordWrap; horizontalAlignment: Text.AlignHCenter
                color: notice.theme.ice; font.pixelSize: notice.theme.px(17)
                text: doorbellCamera.snapshotLoading ? "Loading snapshot…" : doorbellCamera.snapshotStatus || "No snapshot"
            }
        }
        Row {
            spacing: notice.theme.gap
            TvButton { id: viewButton; theme: notice.theme; compact: true; label: "View"; onInvoked: notice.viewCamera() }
            TvButton { theme: notice.theme; compact: true; label: "Dismiss"; onInvoked: notice.dismiss() }
        }
    }
}
