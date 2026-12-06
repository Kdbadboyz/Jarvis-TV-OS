import QtQuick
import QtQuick.Window

Column {
    id: dash
    required property Theme theme
    signal legacy()
    signal navigate(string page)
    property var metrics: ({})
    function readMetrics() { metrics = systemStatus.sample() }
    function number(value) { return typeof value === "number" ? value.toFixed(1) : "—" }
    function ratio(value, total) { return total && typeof value === "number" ? value / total : -1 }
    Component.onCompleted: readMetrics()
    Timer { interval: 2000; running: dash.visible && dash.Window.active; repeat: true; onTriggered: dash.readMetrics() }
    spacing: theme.px(20)
    PageTitle { theme: dash.theme; title: "Advanced settings"; subtitle: "System dashboard"; width: parent.width }
    Row {
        width: parent.width
        spacing: dash.theme.gap
        Repeater {
            model: [
                {name: "CPU load", icon: "chip", value: typeof dash.metrics.cpu === "number" ? dash.metrics.cpu + "%" : "Measuring", fraction: typeof dash.metrics.cpu === "number" ? dash.metrics.cpu / 100 : -1},
                {name: "Memory used", icon: "chip", value: dash.number(dash.metrics.ramUsed) + " GiB", fraction: dash.ratio(dash.metrics.ramUsed, dash.metrics.ramTotal)},
                {name: "Storage used", icon: "drive", value: dash.number(dash.metrics.diskUsed) + " GiB", fraction: dash.ratio(dash.metrics.diskUsed, dash.metrics.diskTotal)},
                {name: "Uptime", icon: "time", value: dash.metrics.uptime || "Unavailable", fraction: -1}
            ]
            Rectangle {
                required property var modelData
                width: (dash.width - 3 * dash.theme.gap) / 4
                height: dash.theme.px(158)
                radius: dash.theme.radius
                color: "#182a3d"; border.color: dash.theme.line
                Column {
                    anchors.fill: parent; anchors.margins: dash.theme.px(15)
                    spacing: dash.theme.px(6)
                    JarvisIcon { width: dash.theme.px(22); height: width; symbol: modelData.icon; ink: dash.theme.accent }
                    Text { text: modelData.name; font.pixelSize: dash.theme.px(16); color: dash.theme.muted }
                    Text { text: modelData.value; font.pixelSize: dash.theme.px(32); font.weight: Font.DemiBold; color: dash.theme.ice }
                    Rectangle {
                        visible: modelData.fraction >= 0
                        width: parent.width; height: dash.theme.px(4); radius: height / 2; color: "#40526a"
                        Rectangle { width: parent.width * Math.max(0, Math.min(1, modelData.fraction)); height: parent.height; radius: parent.radius; color: dash.theme.accent }
                    }
                }
            }
        }
    }
    SectionLabel { theme: dash.theme; text: "Hardware & operating system" }
    Rectangle {
        width: parent.width; height: details.implicitHeight + dash.theme.px(35)
        radius: dash.theme.radius; color: dash.theme.surface; border.color: dash.theme.line
        Column {
            id: details
            anchors.fill: parent; anchors.margins: dash.theme.px(17)
            spacing: dash.theme.px(9)
            Repeater {
                model: [
                    ["Processor", (dash.metrics.processor || "Unavailable") + (dash.metrics.cores ? " · " + dash.metrics.cores + " logical CPUs" : "")],
                    ["Memory / storage", dash.number(dash.metrics.ramTotal) + " GiB RAM  ·  " + dash.number(dash.metrics.diskTotal) + " GiB volume"],
                    ["System", (dash.metrics.os || "Linux") + "  ·  " + (dash.metrics.architecture || "") + "  ·  " + (dash.metrics.hardware || "Unavailable")],
                    ["Kernel", dash.metrics.kernel || "Unavailable"],
                    ["GPU / temperature", "Unavailable"]
                ]
                Row {
                    required property var modelData
                    width: details.width
                    Text { width: parent.width * 0.25; color: dash.theme.muted; text: modelData[0]; font.pixelSize: dash.theme.px(17) }
                    Text {
                        width: parent.width * 0.75; elide: Text.ElideRight
                        color: dash.theme.ice; text: modelData[1]; font.pixelSize: dash.theme.px(17)
                    }
                }
            }
        }
    }
    Row {
        spacing: dash.theme.gap
        TvButton { theme: dash.theme; compact: true; width: theme.px(218); label: "Launcher controls"; symbol: "settings"; onInvoked: dash.legacy() }
        TvButton { theme: dash.theme; compact: true; width: theme.px(218); label: "Streaming providers"; symbol: "gaming"; onInvoked: dash.navigate("Providers") }
    }
    Text {
        width: parent.width; wrapMode: Text.WordWrap
        text: "Network administration, services, logs and remote access are planned."
        color: dash.theme.muted; font.pixelSize: dash.theme.px(17)
    }
}
