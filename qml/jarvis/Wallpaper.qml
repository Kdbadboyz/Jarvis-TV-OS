import QtQuick

Item {
    id: background
    required property Theme theme
    required property string path
    required property real tint
    property int active: 0

    function prepare() {
        if (!path) {
            first.source = ""
            second.source = ""
            return
        }
        const displayed = active === 0 ? first : second
        const target = 1 - active
        const loading = target === 1 ? second : first
        if (displayed.source.toString() === path && displayed.status === Image.Ready) {
            loading.source = ""
        } else {
            loading.source = path
            if (loading.status === Image.Ready)
                active = target
        }
    }

    onPathChanged: prepare()

    Image {
        id: first
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: Math.min(background.width, appConfig.lowPerformance ? 1280 : 3840)
        opacity: background.active === 0 ? 1 - background.tint : 0
        onStatusChanged: {
            if (status === Image.Ready && source.toString() === background.path)
                background.active = 0
        }
        Behavior on opacity { NumberAnimation { duration: background.theme.motion ? 620 : 0 } }
    }
    Image {
        id: second
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: Math.min(background.width, appConfig.lowPerformance ? 1280 : 3840)
        opacity: background.active === 1 ? 1 - background.tint : 0
        onStatusChanged: {
            if (status === Image.Ready && source.toString() === background.path)
                background.active = 1
        }
        Behavior on opacity { NumberAnimation { duration: background.theme.motion ? 620 : 0 } }
    }
}
