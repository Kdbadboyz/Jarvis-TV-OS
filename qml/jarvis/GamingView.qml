import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Column {
    id: view
    required property Theme theme
    signal navigate(string page)
    property var activeDevice: null
    property string selectedProvider: "moonlight"
    property bool selecting: false
    spacing: theme.px(20)

    readonly property var types: [
        {id: "moonlight", name: "Gaming PC", icon: "pc"},
        {id: "chiaki", name: "PlayStation", icon: "playstation"},
        {id: "xbox", name: "Xbox", icon: "xbox"},
        {id: "steam", name: "Steam", icon: "gaming"},
        {id: "retro", name: "Retro gaming", icon: "gaming"},
        {id: "cloud", name: "Xbox Cloud Gaming", icon: "network"},
        {id: "geforce", name: "GeForce NOW", icon: "gaming"}
    ]
    Component.onCompleted: {
        const id = gaming.takeSelectedDevice()
        const device = gaming.devices.find(item => item.id === id)
        if (device) Qt.callLater(view.present, device)
    }
    function typeFor(key) { return types.find(type => type.id === key) || types[0] }
    function providerFor(key) { return gaming.providers.find(provider => provider.id === key) }

    function present(device) {
        activeDevice = device
        selectedProvider = device ? device.provider : "moonlight"
        selecting = !device
        nameInput.text = device ? device.name : ""
        hostInput.text = device ? device.host : ""
        artInput.text = device && device.artwork ? decodeURIComponent(device.artwork.replace(/^file:\/\//, "")) : ""
        streamInput.text = "Desktop"
        macInput.text = device?.mac || ""
        resolutionInput.currentIndex = Math.max(0, ["", "1280x720", "1920x1080", "3840x2160"].indexOf(device?.resolution || ""))
        fpsInput.value = device?.fps || 0
        bitrateInput.value = device?.bitrate || 0
        deviceDialog.open()
    }

    PageTitle { theme: view.theme; width: parent.width; title: "Gaming Hub" }
    Row {
        width: parent.width
        spacing: view.theme.gap
        TvButton {
            theme: view.theme; compact: true; width: theme.px(175)
            symbol: "plus"; label: "Add device"
            onInvoked: view.present(null)
        }
        TvButton {
            theme: view.theme; compact: true; width: theme.px(196)
            symbol: "settings"; label: "Streaming setup"
            onInvoked: view.navigate("Providers")
        }
        TvButton {
            theme: view.theme; compact: true; label: "Discover"
            symbol: "network"
            onInvoked: gaming.discover()
        }
        TvButton {
            theme: view.theme; compact: true; label: "Disconnect"
            visible: gaming.sessionRunning
            onInvoked: gaming.disconnect()
        }
    }

    SectionLabel { theme: view.theme; text: "Your devices" }
    Grid {
        width: parent.width
        columns: 3
        spacing: view.theme.gap
        Repeater {
            model: gaming.devices.length ? gaming.devices : view.types.slice(0, 3)
            TvButton {
                required property var modelData
                readonly property bool isSaved: !!modelData.provider
                readonly property var deviceType: isSaved ? view.typeFor(modelData.provider) : modelData
                theme: view.theme; panel: true; largeTitle: true
                width: (view.width - 2 * view.theme.gap) / 3
                height: theme.px(246)
                color: activeFocus ? "#284761" : deviceType.id === "chiaki" ? "#202c50" : deviceType.id === "xbox" ? "#16392f" : "#172f43"
                artwork: isSaved && modelData.artwork ? modelData.artwork :
                    "../assets/devices/" + (["pc", "playstation", "xbox"].includes(deviceType.icon) ? deviceType.icon : "pc") + ".webp"
                artworkOpacity: 0.67
                branded: true
                label: modelData.name
                detail: isSaved ? modelData.availability : "Set up device"
                onInvoked: {
                    view.present(isSaved ? modelData : null)
                    if (!isSaved) {
                        view.selectedProvider = modelData.id
                        view.selecting = false
                        nameInput.forceActiveFocus()
                    }
                }
                JarvisIcon {
                    anchors.top: parent.top; anchors.right: parent.right
                    anchors.margins: theme.px(21)
                    width: theme.px(86); height: width
                    symbol: parent.deviceType.icon
                    ink: parent.deviceType.id === "xbox" ? theme.positive : theme.accent
                    opacity: 0.75
                }
            }
        }
    }
    Text {
        width: parent.width
        text: gaming.status || (gaming.devices.length ? "Select a saved device to edit its details or connect." :
            "No devices saved. Choose a device type to get started.")
        wrapMode: Text.WordWrap
        color: view.theme.muted
        font.pixelSize: view.theme.px(19)
    }

    TileGrid {
        width: parent.width; theme: view.theme
        visible: tiles.length > 0
        tiles: gaming.discovered.map(device => ({name: device.name, detail: device.host, host: device.host, symbol: "pc"}))
        onChosen: tile => {
            view.present(null)
            view.selecting = false
            view.selectedProvider = "moonlight"
            nameInput.text = tile.name
            hostInput.text = tile.host
            nameInput.forceActiveFocus()
        }
    }

    component FormField: TextField {
        color: view.theme.ice
        placeholderTextColor: view.theme.muted
        font.pixelSize: view.theme.px(19)
        background: Rectangle {
            color: view.theme.obsidian
            radius: view.theme.px(8)
            border.color: parent.activeFocus ? view.theme.accent : view.theme.line
        }
    }

    Dialog {
        id: deviceDialog
        title: view.activeDevice ? view.activeDevice.name : view.selecting ? "Choose a device type" : "Set up " + view.typeFor(view.selectedProvider).name
        modal: true
        anchors.centerIn: Overlay.overlay
        width: Math.min(Overlay.overlay.width * 0.88, view.theme.px(770))
        standardButtons: Dialog.Close
        padding: view.theme.px(18)
        palette.window: view.theme.slate
        palette.windowText: view.theme.ice
        palette.base: view.theme.obsidian
        palette.text: view.theme.ice
        palette.button: view.theme.surface
        palette.buttonText: view.theme.ice
        palette.highlight: view.theme.accent
        palette.highlightedText: view.theme.obsidian
        background: Rectangle { radius: view.theme.radius; color: view.theme.slate; border.color: view.theme.line }
        header: Label {
            text: deviceDialog.title
            padding: view.theme.px(18)
            color: view.theme.ice
            font.pixelSize: view.theme.px(28)
            font.weight: Font.DemiBold
        }
        onOpened: view.selecting ? firstType.itemAt(0).forceActiveFocus() : nameInput.forceActiveFocus()
        contentItem: ColumnLayout {
            spacing: view.theme.px(10)
            GridLayout {
                visible: view.selecting
                columns: 2
                Layout.fillWidth: true
                Repeater {
                    id: firstType
                    model: view.types
                    Button {
                        required property var modelData
                        Layout.fillWidth: true
                        text: modelData.name
                        font.pixelSize: view.theme.px(19)
                        onClicked: {
                            view.selectedProvider = modelData.id
                            view.selecting = false
                            nameInput.forceActiveFocus()
                        }
                    }
                }
            }
            ColumnLayout {
                visible: !view.selecting
                Layout.fillWidth: true
                Label {
                    Layout.fillWidth: true; wrapMode: Text.WordWrap
                    font.pixelSize: view.theme.px(17)
                    text: {
                        const provider = view.providerFor(view.selectedProvider)
                        return !provider || provider.planned ? "Streaming integration planned." :
                            provider.name + (provider.installed ? " is installed. Pair and adjust streaming in the client." : " is not installed.")
                    }
                }
                FormField { id: nameInput; Layout.fillWidth: true; placeholderText: "Device name"; KeyNavigation.down: hostInput }
                FormField { id: hostInput; Layout.fillWidth: true; placeholderText: "Hostname or IP address"; KeyNavigation.down: artInput }
                FormField { id: artInput; Layout.fillWidth: true; placeholderText: "Artwork file path (optional)"; KeyNavigation.down: streamInput }
                FormField { id: streamInput; Layout.fillWidth: true; placeholderText: "Sunshine stream name"; visible: view.selectedProvider === "moonlight" }
                FormField { id: macInput; Layout.fillWidth: true; placeholderText: "Optional MAC address for Wake-on-LAN" }
                RowLayout {
                    visible: view.selectedProvider === "moonlight"
                    ComboBox { id: resolutionInput; model: ["Client resolution", "1280x720", "1920x1080", "3840x2160"] }
                    Label { text: "FPS (0 = client)" }
                    SpinBox { id: fpsInput; from: 0; to: 120; editable: true }
                    Label { text: "kbps" }
                    SpinBox { id: bitrateInput; from: 0; to: 150000; stepSize: 1000; editable: true }
                }
                Flow {
                    Layout.fillWidth: true
                    Layout.preferredHeight: childrenRect.height
                    spacing: view.theme.px(8)
                    Button {
                        visible: !view.activeDevice
                        text: "Back"
                        onClicked: { view.selecting = true; firstType.itemAt(0).forceActiveFocus() }
                    }
                    Button {
                        text: "Save device"
                        enabled: nameInput.text.trim() !== ""
                        onClicked: {
                            const id = gaming.saveDevice(view.activeDevice ? view.activeDevice.id : "", nameInput.text,
                                                    view.selectedProvider, hostInput.text, artInput.text)
                        if (id) gaming.saveStreamPreferences(id, resolutionInput.currentIndex ? resolutionInput.currentText : "",
                                                             fpsInput.value, bitrateInput.value, macInput.text.trim())
                            deviceDialog.close()
                        }
                    }
                    Button {
                        visible: !!view.providerFor(view.selectedProvider)?.installed
                        text: "Open client"
                        onClicked: { gaming.openClient(view.selectedProvider); deviceDialog.close() }
                    }
                    Button {
                        visible: view.selectedProvider === "moonlight" && !!view.providerFor(view.selectedProvider)?.installed
                        enabled: hostInput.text.trim() !== "" && streamInput.text.trim() !== ""
                        text: "Connect"
                        onClicked: { gaming.connectMoonlight(hostInput.text, streamInput.text, view.activeDevice?.id || ""); deviceDialog.close() }
                    }
                    Button {
                        visible: view.selectedProvider === "moonlight" && !!view.providerFor(view.selectedProvider)?.installed
                        text: "Pair"
                        onClicked: { gaming.pair(hostInput.text); deviceDialog.close() }
                    }
                    Button {
                        visible: view.activeDevice !== null && view.selectedProvider === "moonlight"
                        text: "Check reachability"
                        onClicked: { gaming.verify(view.activeDevice.id); deviceDialog.close() }
                    }
                    Button {
                        visible: !!view.activeDevice?.mac
                        text: "Wake"
                        onClicked: { gaming.wake(view.activeDevice.id); deviceDialog.close() }
                    }
                    Button {
                        visible: ["cloud", "geforce"].includes(view.selectedProvider)
                        text: "Open in browser"
                        onClicked: {
                            entertainment.launch(view.selectedProvider === "cloud" ? "jarvis:xbox-cloud" : "jarvis:geforce")
                            deviceDialog.close()
                        }
                    }
                    Button {
                        visible: view.activeDevice !== null
                        text: "Remove"
                        onClicked: { gaming.removeDevice(view.activeDevice.id); deviceDialog.close() }
                    }
                }
            }
        }
    }
}
