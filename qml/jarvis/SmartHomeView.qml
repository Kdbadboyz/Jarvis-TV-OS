import QtQuick

Column {
    id: view
    required property Theme theme
    signal navigate(string page)
    signal openRoom(string roomId)
    spacing: theme.px(18)
    PageTitle { theme: view.theme; width: parent.width; title: "Smart Home"; subtitle: "Home Assistant" }
    Text {
        width: parent.width; wrapMode: Text.WordWrap
        color: view.theme.muted; font.pixelSize: view.theme.px(18)
        text: !homeAssistant.configured ? "Configure the connection in Settings → Home Assistant." :
            homeAssistant.status || (homeAssistant.online ? "Room state: " + homeEvents.state : "Loading room state…")
    }
    Flow {
        width: parent.width; spacing: view.theme.gap
        TvButton { theme: view.theme; panel: true; symbol: "home"; label: "Rooms"; onInvoked: view.navigate("Rooms") }
        TvButton { theme: view.theme; panel: true; symbol: "display"; label: "Cameras"; onInvoked: view.navigate("Cameras") }
    }
    SectionLabel {
        theme: view.theme; text: "Pinned rooms"
        visible: view.pinned.length > 0
    }
    readonly property var pinned: homeAssistant.rooms.filter(room => smartHome.pinnedRooms.includes(room.id))
    Flow {
        width: parent.width; spacing: view.theme.gap
        Repeater {
            model: view.pinned
            TvButton {
                required property var modelData
                theme: view.theme; panel: true; symbol: "home"
                focusKey: "pinned:" + modelData.id
                label: modelData.name
                detail: modelData.lights.length + " lights · " + modelData.scenes.length + " scenes"
                onInvoked: view.openRoom(modelData.id)
            }
        }
    }
}
