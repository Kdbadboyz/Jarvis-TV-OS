import QtQuick

Column {
    id: view
    required property Theme theme
    signal navigate(string page)
    signal legacy()
    property int selected: 0
    spacing: theme.px(19)
    readonly property var categories: [
        {name: "Personalization", icon: "paint", detail: "Choose a home layout, set the accent and wallpaper, or adjust the clock and weather display.", action: "Open Personalization", target: "Personalization"},
        {name: "Display & audio", icon: "display", detail: "Adjust launcher size and wallpaper. System audio controls are planned.", action: "Launcher display controls", target: "legacy"},
        {name: "Network & internet", icon: "network", detail: "System network configuration is planned."},
        {name: "Controllers", icon: "gaming", detail: "Pair devices and configure controllers in your installed gaming client.", action: "Open Gaming Hub", target: "Gaming"},
        {name: "Device preferences", icon: "person", detail: "Configure startup, the X11 Home key, or your weather location on this device.", action: "Launcher preferences", target: "legacy"},
        {name: "Room controls", icon: "home", detail: "Control lights and scenes assigned to Home Assistant areas.", action: "Open room controls", target: "Rooms"},
        {name: "Cameras", icon: "display", detail: "Browse Home Assistant cameras and request still images.", action: "Open Cameras", target: "Cameras"},
        {name: "System updates", icon: "update", detail: "Managed operating system updates are planned."},
        {name: "Advanced", icon: "chip", detail: "View hardware, live system metrics, and administration tools.", action: "Open Advanced settings", target: "Advanced"}
    ]
    readonly property var current: categories[selected]

    PageTitle { theme: view.theme; width: parent.width; title: "Settings" }
    Row {
        width: parent.width
        spacing: view.theme.gap
        Column {
            width: parent.width * 0.30
            spacing: view.theme.px(7)
            Repeater {
                model: view.categories
                TvButton {
                    required property int index
                    required property var modelData
                    width: parent.width
                    height: theme.px(70)
                    theme: view.theme
                    compact: true
                    symbol: modelData.icon
                    label: modelData.name
                    selected: index === view.selected
                    dimmed: !modelData.action
                    onActiveFocusChanged: { if (activeFocus) view.selected = index }
                    onInvoked: {
                        view.selected = index
                        if (modelData.action) openAction.forceActiveFocus()
                    }
                }
            }
        }
        Rectangle {
            width: parent.width * 0.70 - parent.spacing
            height: view.theme.px(510)
            radius: view.theme.radius
            color: "#162538"
            border.color: view.theme.line
            Column {
                anchors.left: parent.left; anchors.right: parent.right
                anchors.top: parent.top; anchors.margins: view.theme.px(34)
                spacing: view.theme.px(20)
                JarvisIcon { width: view.theme.px(54); height: width; symbol: view.current.icon; ink: view.theme.accent }
                PageTitle { theme: view.theme; width: parent.width; title: view.current.name; subtitle: view.current.detail }
                TvButton {
                    id: openAction
                    visible: !!view.current.action
                    theme: view.theme; compact: true
                    label: view.current.action || ""
                    width: theme.px(260)
                    onInvoked: view.current.target === "legacy" ? view.legacy() : view.navigate(view.current.target)
                }
                Text {
                    visible: !view.current.action
                    text: "Planned"
                    color: view.theme.muted
                    font.pixelSize: view.theme.px(18)
                }
            }
        }
    }
}
