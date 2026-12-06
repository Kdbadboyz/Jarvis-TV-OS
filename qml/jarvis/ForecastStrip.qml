import QtQuick

Row {
    id: strip
    required property Theme theme
    readonly property var days: JSON.parse(weather.forecastJson || "[]")
    spacing: theme.px(10)
    height: theme.px(100)
    visible: days.length > 0
    Repeater {
        model: strip.days
        Rectangle {
            required property var modelData
            width: (strip.width - 4 * strip.spacing) / 5
            height: strip.height
            radius: strip.theme.px(14)
            color: strip.theme.material
            border.color: strip.theme.line
            Column {
                anchors.centerIn: parent
                spacing: strip.theme.px(2)
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.abbr; color: strip.theme.ice; font.pixelSize: strip.theme.px(16); font.weight: Font.DemiBold }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.icon; font.pixelSize: strip.theme.px(23) }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: (modelData.max === null ? "—" : strip.theme.degrees(modelData.max) + "°") + " / " + (modelData.min === null ? "—" : strip.theme.degrees(modelData.min) + "°"); color: strip.theme.ice; font.pixelSize: strip.theme.px(17) }
                Text { anchors.horizontalCenter: parent.horizontalCenter; width: parent.parent.width - strip.theme.px(8); horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: modelData.chance === null ? "—" : modelData.chance + "% " + modelData.precipitation; color: strip.theme.muted; font.pixelSize: strip.theme.px(13) }
            }
        }
    }
}
