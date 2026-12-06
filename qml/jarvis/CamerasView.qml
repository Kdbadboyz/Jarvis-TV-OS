import QtQuick

Column {
    id: view
    required property Theme theme
    signal openCamera(string entity)
    spacing: theme.px(18)

    Component.onCompleted: cameras.refresh()

    PageTitle {
        theme: view.theme; width: parent.width
        title: "Cameras"; subtitle: "Home Assistant"
    }
    TvButton {
        visible: cameras.configured
        theme: view.theme; compact: true; symbol: "update"
        label: "Refresh"
        onInvoked: cameras.refresh()
    }
    Text {
        width: parent.width; wrapMode: Text.WordWrap
        color: view.theme.muted; font.pixelSize: view.theme.px(18)
        visible: text !== ""
        text: !cameras.configured ? "Set JARVIS_HA_URL and JARVIS_HA_TOKEN before starting Jarvis TV." :
            cameras.status || (cameras.loading ? "Loading cameras…" :
                cameras.items.length ? "" : "No camera entities were found.")
    }
    readonly property var groups: {
        const grouped = new Map()
        for (const camera of cameras.items) {
            if (!grouped.has(camera.room)) grouped.set(camera.room, [])
            grouped.get(camera.room).push(camera)
        }
        return Array.from(grouped, ([name, items]) => ({name, items}))
    }

    Repeater {
        model: view.groups
        Column {
            id: group
            required property var modelData
            width: view.width
            spacing: view.theme.px(10)
            SectionLabel { theme: view.theme; text: parent.modelData.name }
            Flow {
                width: parent.width; spacing: view.theme.gap
                Repeater {
                    model: group.modelData.items
                    TvButton {
                        required property var modelData
                        theme: view.theme; panel: true; symbol: "display"
                        width: Math.floor((view.width - 2 * view.theme.gap) / 3)
                        height: theme.px(130)
                        label: modelData.name
                        focusKey: modelData.id
                        detail: cameras.status ? "Status unverified" : modelData.availability
                        dimmed: !modelData.available || cameras.status !== ""
                        onInvoked: view.openCamera(modelData.id)
                    }
                }
            }
        }
    }
}
