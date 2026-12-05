import QtQuick

Text {
    required property Theme theme
    color: theme.ice
    font.family: theme.family
    font.pixelSize: theme.px(25)
    font.weight: Font.DemiBold
}
