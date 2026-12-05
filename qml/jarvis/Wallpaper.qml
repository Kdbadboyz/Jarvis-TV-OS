import QtQuick

Item {
    id: background
    required property Theme theme
    required property string path
    required property real tint
    property bool front: true

    onPathChanged: {
        if (!path) {
            first.source = ""
            second.source = ""
            return
        }
        if (front) second.source = path
        else first.source = path
        front = !front
    }

    Image {
        id: first
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: Math.min(background.width, 3840)
        opacity: background.front ? 1 - background.tint : 0
        Behavior on opacity { NumberAnimation { duration: background.theme.motion ? 1000 : 0 } }
    }
    Image {
        id: second
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: Math.min(background.width, 3840)
        opacity: background.front ? 0 : 1 - background.tint
        Behavior on opacity { NumberAnimation { duration: background.theme.motion ? 1000 : 0 } }
    }
}
