import QtQuick

Item {
    id: strip
    required property Theme theme
    property bool dashboard: false
    readonly property var days: JSON.parse(weather.forecastJson || "[]")
    implicitWidth: theme.px(dashboard ? 630 : 392)
    implicitHeight: theme.px(dashboard ? 137 : 84)
    visible: days.length > 0

    Row {
        id: tiles
        width: parent.width
        spacing: strip.theme.px(7)
        Repeater {
            model: strip.days
            Rectangle {
                required property var modelData
                width: (strip.width - 4 * tiles.spacing) / 5
                height: strip.theme.px(strip.dashboard ? 100 : 84)
                radius: strip.theme.px(10)
                color: strip.dashboard ? strip.theme.surface : "#dc142135"
                Column {
                    anchors.centerIn: parent
                    spacing: strip.theme.px(2)
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.abbr; color: strip.theme.ice; font.pixelSize: strip.theme.px(13) }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.icon; font.pixelSize: strip.theme.px(18) }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.min + "° / " + modelData.max + "°"; color: strip.theme.ice; font.pixelSize: strip.theme.px(13) }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.rain + "%"; color: strip.theme.muted; font.pixelSize: strip.theme.px(12) }
                }
            }
        }
    }

    Canvas {
        id: trend
        visible: strip.dashboard
        anchors.top: tiles.bottom
        anchors.topMargin: strip.theme.px(5)
        width: parent.width
        height: strip.theme.px(30)
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            const highs = strip.days.map(day => day.max)
            if (highs.length < 2)
                return
            const low = Math.min(...highs), high = Math.max(...highs)
            const segment = width / highs.length
            ctx.beginPath()
            ctx.lineWidth = strip.theme.px(2)
            ctx.strokeStyle = strip.theme.accent
            for (let i = 0; i < highs.length; ++i) {
                const x = (i + 0.5) * segment
                const y = height * (0.83 - 0.66 * (highs[i] - low) / Math.max(1, high - low))
                if (i === 0) ctx.moveTo(x, y)
                else ctx.lineTo(x, y)
            }
            ctx.stroke()
        }
    }
    onDaysChanged: trend.requestPaint()
}
