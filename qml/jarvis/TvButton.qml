import QtQuick

Rectangle {
    id: control
    required property Theme theme
    required property string label
    property string detail: ""
    property string icon: ""
    property string symbol: ""
    property bool dimmed: false
    property color surfaceColor: theme.surface
    property string artwork: ""
    property string mark: ""
    property bool selected: false
    property bool compact: false
    property bool panel: false
    property bool largeTitle: false
    property bool navigation: false
    readonly property bool tvControl: true
    signal invoked()

    implicitWidth: theme.px(panel ? 280 : 164)
    implicitHeight: theme.px(compact ? 51 : panel ? 132 : 140)
    radius: compact ? height / 2 : theme.radius
    color: activeFocus || pointer.containsMouse ? Qt.tint(surfaceColor, Qt.alpha(theme.glow, 0.36)) :
           selected ? theme.slate : navigation ? "transparent" : surfaceColor
    border.color: activeFocus ? theme.accent : selected ? Qt.alpha(theme.accent, 0.65) : navigation ? "transparent" : theme.line
    border.width: theme.px(activeFocus ? 2 : 1)
    scale: activeFocus && !compact && theme.motion ? 1.045 : 1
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

    Rectangle {
        z: -1
        visible: !control.compact
        x: -control.theme.px(3)
        y: control.theme.px(5)
        width: control.width + control.theme.px(6)
        height: control.height + control.theme.px(2)
        radius: control.radius + control.theme.px(2)
        color: "#40000000"
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -control.theme.px(5)
        radius: control.radius
        visible: control.activeFocus && !control.compact
        color: "transparent"
        border.color: Qt.alpha(control.theme.accent, 0.22)
    }

    Row {
        visible: control.compact
        anchors.centerIn: parent
        spacing: control.theme.px(8)
        JarvisIcon {
            visible: control.symbol !== ""
            symbol: control.symbol
            width: control.theme.px(19); height: width
            ink: control.selected || control.activeFocus ? control.theme.accent : control.theme.muted
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: control.label
            color: control.dimmed ? control.theme.muted : control.theme.ice
            font.pixelSize: control.theme.px(18)
            font.weight: Font.DemiBold
        }
    }

    Column {
        visible: !control.compact
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: control.theme.px(16)
        spacing: control.theme.px(7)
        Image {
            visible: control.icon !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            width: control.theme.px(66)
            height: width
            sourceSize: Qt.size(Math.max(128, width), Math.max(128, width))
            source: control.icon
        }
        JarvisIcon {
            visible: control.symbol !== ""
            symbol: control.symbol
            width: control.theme.px(24); height: width
            ink: control.dimmed ? control.theme.muted : control.theme.accent
        }
        Text {
            width: parent.width
            horizontalAlignment: control.panel ? Text.AlignLeft : Text.AlignHCenter
            text: control.label
            color: control.dimmed ? control.theme.muted : control.theme.ice
            font.family: control.theme.family
            font.pixelSize: control.theme.px(control.largeTitle ? 32 : control.panel ? 21 : 19)
            font.weight: Font.DemiBold
            maximumLineCount: control.panel ? 1 : 2
            wrapMode: Text.Wrap
            elide: Text.ElideRight
        }
        Text {
            visible: control.detail !== ""
            width: parent.width
            horizontalAlignment: control.panel ? Text.AlignLeft : Text.AlignHCenter
            text: control.detail
            color: control.theme.muted
            font.pixelSize: control.theme.px(16)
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
