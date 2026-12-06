import QtQuick

Column {
    id: view
    required property Theme theme
    property string selectedRoom: homeAssistant.rooms[0]?.id ?? ""
    readonly property var room: homeAssistant.rooms.find(item => item.id === selectedRoom) || homeAssistant.rooms[0]
    spacing: theme.px(18)


    PageTitle {
        theme: view.theme; width: parent.width
        title: "Room controls"; subtitle: "Home Assistant"
    }
    TvButton {
        visible: homeAssistant.configured
        theme: view.theme; compact: true; symbol: "update"
        label: "Refresh"
        onInvoked: homeAssistant.refresh()
    }
    Text {
        width: parent.width
        wrapMode: Text.WordWrap
        color: view.theme.muted; font.pixelSize: view.theme.px(18)
        visible: text !== ""
        text: !homeAssistant.configured ? "Set JARVIS_HA_URL and JARVIS_HA_TOKEN before starting Jarvis TV." :
            homeAssistant.status || (homeAssistant.busy ? "Updating room controls…" :
                (!view.room ? "No lights or scenes were found." : ""))
    }
    Flow {
        width: parent.width
        spacing: view.theme.gap
        Repeater {
            model: homeAssistant.rooms
            TvButton {
                required property var modelData
                theme: view.theme; compact: true
                width: theme.px(212)
                label: modelData.name
                focusKey: "room:" + modelData.id
                selected: modelData.id === view.room?.id
                onInvoked: view.selectedRoom = modelData.id
            }
        }
    }

    TvButton {
        visible: !!view.room
        theme: view.theme; compact: true; width: theme.px(215); symbol: "star"
        focusKey: "room-pin"
        label: smartHome.pinnedRooms.includes(view.room?.id) ? "Unpin room" : "Pin room"
        onInvoked: smartHome.toggleRoom(view.room.id)
    }
    SectionLabel {
        theme: view.theme; text: "Lights"
        visible: (view.room?.lights.length || 0) > 0
    }
    Repeater {
        model: view.room?.lights || []
        Row {
            id: lightRow
            required property var modelData
            readonly property var state: homeAssistant.entities[modelData.id]
            readonly property bool usable: homeAssistant.online && !!state?.available
            readonly property bool dimmable: !!state?.dimmable && !!state?.on && state.brightness >= 0
            width: view.width
            spacing: view.theme.gap
            TvButton {
                theme: view.theme; panel: true; symbol: "weather"
                width: Math.max(theme.px(210), lightRow.width - 2 * theme.px(112) - 2 * lightRow.spacing)
                height: theme.px(108)
                label: lightRow.modelData.name
                focusKey: lightRow.modelData.id
                enabled: lightRow.usable
                detail: !lightRow.usable ? "Unavailable" :
                    lightRow.state.on ? (lightRow.dimmable ? "On · " + lightRow.state.brightness + "%" : "On") : "Off"
                onInvoked: homeAssistant.toggle(lightRow.modelData.id)
            }
            TvButton {
                theme: view.theme; compact: true
                anchors.verticalCenter: parent.verticalCenter
                width: theme.px(112)
                label: "Dim −"
                focusKey: lightRow.modelData.id + ":dim"
                visible: !!lightRow.state?.dimmable
                enabled: lightRow.usable && lightRow.dimmable
                onInvoked: homeAssistant.dim(lightRow.modelData.id, -10)
            }
            TvButton {
                theme: view.theme; compact: true
                anchors.verticalCenter: parent.verticalCenter
                width: theme.px(112)
                label: "Brighten +"
                focusKey: lightRow.modelData.id + ":brighten"
                visible: !!lightRow.state?.dimmable
                enabled: lightRow.usable && lightRow.dimmable
                onInvoked: homeAssistant.dim(lightRow.modelData.id, 10)
            }
        }
    }

    SectionLabel {
        theme: view.theme; text: "Scenes"
        visible: (view.room?.scenes.length || 0) > 0
    }
    Flow {
        width: parent.width
        spacing: view.theme.gap
        Repeater {
            model: view.room?.scenes || []
            TvButton {
                required property var modelData
                theme: view.theme; panel: true; symbol: "media"
                width: theme.px(245)
                height: theme.px(105)
                focusKey: modelData.id
                label: modelData.name
                enabled: homeAssistant.online && !!homeAssistant.entities[modelData.id]?.available
                detail: enabled ? "Activate scene" : "Unavailable"
                onInvoked: homeAssistant.activateScene(modelData.id)
            }
        }
    }
}
