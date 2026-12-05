import QtQuick

Rectangle {
    id: control
    required property Theme theme
    required property string label
    property string detail: ""
    property string icon: ""
    property string artwork: ""
    property string mark: ""
    property bool selected: false
    property bool compact: false
    property bool panel: false
    property bool navigation: false
    readonly property bool tvControl: true
    signal invoked()

    implicitWidth: theme.px(panel ? 280 : 152)
    implicitHeight: theme.px(compact ? 50 : panel ? 114 : 128)
    radius: compact ? height / 2 : theme.radius
    color: activeFocus || pointer.containsMouse ? "#243a50" :
           selected ? "#213247" : navigation ? "transparent" : theme.surface
    border.color: activeFocus ? theme.accent : selected ? "#46637e" : navigation ? "transparent" : theme.line
    border.width: theme.px(activeFocus ? 2 : 1)
    scale: activeFocus && !compact && theme.motion ? 1.024 : 1
    z: activeFocus ? 2 : 0
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.description: detail
    Accessible.onPressAction: invoked()
    Behavior on color { ColorAnimation { duration: control.theme.motion } }
    Behavior on scale { NumberAnimation { duration: control.theme.motion; easing.type: Easing.OutCubic } }

    Image {
        anchors.fill: parent
        anchors.margins: control.theme.px(2)
        source: control.artwork
        visible: status === Image.Ready
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: control.theme.px(360)
        opacity: 0.28
    }

    Column {
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: control.theme.px(12)
        spacing: control.theme.px(5)
        Image {
            visible: !control.compact && control.icon !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            width: control.theme.px(42)
            height: width
            sourceSize.width: width
            sourceSize.height: height
            source: control.icon
            asynchronous: true
        }
        Text {
            width: parent.width
            horizontalAlignment: control.panel ? Text.AlignLeft : Text.AlignHCenter
            text: control.label
            color: control.activeFocus ? "#ffffff" : control.theme.ice
            font.family: control.theme.family
            font.pixelSize: control.theme.px(control.compact ? 17 : 18)
            font.weight: Font.DemiBold
            maximumLineCount: control.panel || control.compact ? 1 : 2
            wrapMode: Text.Wrap
            elide: Text.ElideRight
        }
        Text {
            visible: control.detail !== ""
            width: parent.width
            horizontalAlignment: control.panel ? Text.AlignLeft : Text.AlignHCenter
            text: control.detail
            color: control.theme.muted
            font.pixelSize: control.theme.px(14)
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            elide: Text.ElideRight
        }
    }

    Text {
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: control.theme.px(9)
        text: control.mark
        color: control.theme.accent
        font.pixelSize: control.theme.px(16)
    }
    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { control.forceActiveFocus(); control.invoked() }
    }
    Keys.onReturnPressed: invoked()
    Keys.onEnterPressed: invoked()
    Keys.onSpacePressed: invoked()
}
