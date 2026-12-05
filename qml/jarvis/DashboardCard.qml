import QtQuick

Rectangle {
    id: card
    required property Theme theme
    required property string label
    required property string value
    property string detail: ""
    property color valueColor: theme.ice
    height: theme.px(132)
    radius: theme.radius
    color: theme.surface
    border.color: theme.line

    Column {
        anchors.fill: parent
        anchors.margins: card.theme.px(16)
        spacing: card.theme.px(5)
        Text {
            text: card.label.toUpperCase()
            color: card.theme.muted
            font.pixelSize: card.theme.px(13)
            font.letterSpacing: card.theme.px(1.5)
        }
        Text {
            width: parent.width
            text: card.value
            color: card.valueColor
            font.pixelSize: card.theme.px(35)
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            text: card.detail
            color: card.theme.muted
            font.pixelSize: card.theme.px(15)
            elide: Text.ElideRight
        }
    }
}
