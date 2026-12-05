import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Column {
    id: view
    required property Theme theme
    property var activeDevice: null
    property string selectedProvider: ""
    spacing: theme.px(18)

    function present(device) {
        view.activeDevice = device
        selectedProvider = device ? device.provider : gaming.providers[0].id
        nameInput.text = device ? device.name : ""
        hostInput.text = device ? device.host : ""
        artInput.text = device && device.artwork ? decodeURIComponent(device.artwork.replace(/^file:\/\//, "")) : ""
        streamInput.text = "Desktop"
        providerInput.currentIndex = Math.max(0, gaming.providers.findIndex(p => p.id === selectedProvider))
        deviceDialog.open()
    }

    PageTitle {
        theme: view.theme; width: parent.width
        title: "Gaming Hub"
        subtitle: "Save your devices and launch an installed streaming client."
    }

    Rectangle {
        width: parent.width; height: view.theme.px(106)
        radius: view.theme.radius
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "#1e3852" }
            GradientStop { position: 1; color: "#141f30" }
        }
        RowLayout {
            anchors.fill: parent; anchors.margins: view.theme.px(17)
            Column {
                Layout.fillWidth: true
                spacing: view.theme.px(5)
                SectionLabel { theme: view.theme; text: "Your devices" }
                Text {
                    width: parent.width
                    text: gaming.status || (gaming.devices.length ? "Device availability is unverified." : "No devices added yet.")
                    elide: Text.ElideRight
                    color: view.theme.muted; font.pixelSize: view.theme.px(16)
                }
            }
            TvButton {
                theme: view.theme; compact: true; label: "Disconnect"
                visible: gaming.sessionRunning
                onInvoked: gaming.disconnect()
            }
            TvButton { theme: view.theme; compact: true; label: "Add device"; onInvoked: view.present(null) }
        }
    }

    TileGrid {
        visible: tiles.length > 0
        theme: view.theme; width: parent.width
        tiles: gaming.devices.map(device => ({
            name: device.name,
            detail: (device.host || "No host set") + " · Unverified",
            artwork: device.artwork,
            device: device
        }))
        onChosen: tile => view.present(tile.device)
    }

    SectionLabel { theme: view.theme; text: "Gaming providers" }
    TileGrid {
        theme: view.theme; width: parent.width
        tiles: gaming.providers.map(provider => ({
            name: provider.name,
            detail: provider.planned ? "Integration planned" :
                    provider.description + " · " + (provider.installed ? "Client available" : "Client not installed"),
            mark: provider.installed ? "↗" : "",
            provider: provider.id
        }))
        onChosen: tile => gaming.openClient(tile.provider)
    }

    component FormField: TextField {
        color: view.theme.ice
        placeholderTextColor: view.theme.muted
        font.pixelSize: view.theme.px(17)
        background: Rectangle {
            color: view.theme.obsidian
            radius: view.theme.px(7)
            border.color: parent.activeFocus ? view.theme.accent : view.theme.line
        }
    }

    Dialog {
        id: deviceDialog
        title: view.activeDevice ? "Gaming device" : "Add gaming device"
        modal: true
        anchors.centerIn: Overlay.overlay
        width: Math.min(Overlay.overlay.width * 0.88, view.theme.px(650))
        standardButtons: Dialog.Close
        padding: view.theme.px(16)
        palette.window: view.theme.slate
        palette.windowText: view.theme.ice
        palette.base: view.theme.obsidian
        palette.text: view.theme.ice
        palette.button: view.theme.surface
        palette.buttonText: view.theme.ice
        palette.highlight: view.theme.accent
        palette.highlightedText: view.theme.obsidian
        background: Rectangle {
            radius: view.theme.radius
            color: view.theme.slate
            border.color: view.theme.line
        }
        header: Label {
            text: deviceDialog.title
            padding: view.theme.px(16)
            color: view.theme.ice
            font.pixelSize: view.theme.px(23)
            font.weight: Font.DemiBold
        }
        onOpened: nameInput.forceActiveFocus()
        contentItem: ColumnLayout {
            spacing: view.theme.px(10)
            FormField { id: nameInput; Layout.fillWidth: true; placeholderText: "Device name"; KeyNavigation.down: providerInput }
            ComboBox {
                id: providerInput
                Layout.fillWidth: true
                model: gaming.providers
                textRole: "name"
                font.pixelSize: view.theme.px(17)
                Keys.onEscapePressed: deviceDialog.close()
                onActivated: view.selectedProvider = gaming.providers[currentIndex].id
            }
            FormField { id: hostInput; Layout.fillWidth: true; placeholderText: "Hostname or IP address"; KeyNavigation.down: artInput }
            FormField { id: artInput; Layout.fillWidth: true; placeholderText: "Artwork file path (optional)"; KeyNavigation.down: streamInput }
            FormField { id: streamInput; Layout.fillWidth: true; text: "Desktop"; visible: view.selectedProvider === "moonlight"; placeholderText: "Sunshine stream name"; KeyNavigation.down: saveDeviceButton }
            Label {
                Layout.fillWidth: true; wrapMode: Text.WordWrap
                text: "Pair devices and adjust controller or stream settings in the installed client."
            }
            Flow {
                Layout.fillWidth: true
                Layout.preferredHeight: childrenRect.height
                spacing: view.theme.px(8)
                Button {
                    id: saveDeviceButton
                    text: "Save device"
                    enabled: nameInput.text.trim() !== ""
                    onClicked: {
                        gaming.saveDevice(view.activeDevice ? view.activeDevice.id : "", nameInput.text,
                                          view.selectedProvider, hostInput.text, artInput.text)
                        deviceDialog.close()
                    }
                }
                Button {
                    text: "Open client"
                    onClicked: { gaming.openClient(view.selectedProvider); deviceDialog.close() }
                }
                Button {
                    visible: view.selectedProvider === "moonlight"
                    text: "Connect"
                    onClicked: { gaming.connectMoonlight(hostInput.text, streamInput.text); deviceDialog.close() }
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
