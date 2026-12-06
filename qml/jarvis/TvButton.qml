import QtQuick

Rectangle {
    id: control
    required property Theme theme
    required property string label
    property string detail: ""
    property string focusKey: label
    property string icon: ""
    property string symbol: ""
    property bool dimmed: false
    property color surfaceColor: theme.material
    property string artwork: ""
    property string mark: ""
    property bool selected: false
    property bool compact: false
    property bool panel: false
    property bool branded: false
    property bool landscapeArt: false
    property real artworkOpacity: 0.28
    property int artworkFit: Image.PreserveAspectCrop
    readonly property color ink: branded ? "#fffaff" : theme.ice
    property bool largeTitle: false
    property bool navigation: false
    readonly property bool tvControl: true
    signal invoked()

    implicitWidth: theme.px(panel ? 280 : 164)
    implicitHeight: theme.px(compact ? 51 : panel ? 132 : 140)
    radius: navigation ? theme.navigationRadius : compact ? height / 2 : theme.radius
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
    Behavior on border.color { ColorAnimation { duration: control.theme.motion } }
    Behavior on scale { NumberAnimation { duration: control.theme.motion; easing.type: Easing.OutCubic } }

    Image {
        anchors.fill: parent
        anchors.margins: control.theme.px(2)
        source: control.artwork
        visible: status === Image.Ready
        fillMode: control.artworkFit
        asynchronous: true
        sourceSize.width: control.theme.px(360)
        opacity: control.artworkOpacity
    }

    Rectangle {
        anchors.fill: parent
        radius: control.radius
        visible: control.artwork !== "" && control.artworkOpacity > 0.45
        gradient: Gradient {
            GradientStop { position: 0; color: "#05000000" }
            GradientStop { position: 0.55; color: "#32000000" }
            GradientStop { position: 1; color: "#a6000000" }
        }
    }

    Rectangle {
        z: -1
        visible: !control.compact
        x: -control.theme.px(3)
        y: control.theme.px(5)
        width: control.width + control.theme.px(6)
        height: control.height + control.theme.px(2)
        radius: control.radius + control.theme.px(2)
        color: control.theme.shadow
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
            width: Math.min(implicitWidth, Math.max(1, control.width - control.theme.px(control.symbol ? 51 : 20)))
            elide: Text.ElideRight
            text: control.label
            color: control.dimmed ? control.theme.muted : control.ink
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
            id: appImage
            visible: status === Image.Ready && control.icon !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            width: control.theme.px(control.landscapeArt ? 104 : 68)
            height: control.theme.px(control.landscapeArt ? 64 : 68)
            fillMode: Image.PreserveAspectFit
            sourceSize: Qt.size(Math.max(128, width), Math.max(128, width))
            source: control.icon
        }
        JarvisIcon {
            visible: (control.symbol !== "" || appImage.status === Image.Error) && !appImage.visible
            anchors.horizontalCenter: !control.panel ? parent.horizontalCenter : undefined
            symbol: control.symbol || "apps"
            width: control.theme.px(24); height: width
            ink: control.dimmed ? control.theme.muted : control.theme.accent
        }
        Text {
            width: parent.width
            horizontalAlignment: control.panel ? Text.AlignLeft : Text.AlignHCenter
            text: control.label
            color: control.dimmed ? control.theme.muted : control.ink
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
            color: control.branded ? "#f0e6fa" : control.theme.muted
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
