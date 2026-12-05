import QtQuick

Column {
    id: titleBlock
    required property Theme theme
    required property string title
    property string subtitle: ""
    spacing: theme.px(6)
    Text {
        text: titleBlock.title
        color: titleBlock.theme.ice
        font.family: titleBlock.theme.family
        font.pixelSize: titleBlock.theme.px(47)
        font.weight: Font.DemiBold
    }
    Text {
        width: parent.width
        visible: titleBlock.subtitle.length > 0
        text: titleBlock.subtitle
        color: titleBlock.theme.muted
        font.pixelSize: titleBlock.theme.px(18)
        wrapMode: Text.WordWrap
    }
}
