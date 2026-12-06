import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Column {
    id: view
    required property Theme theme
    property string selection: ""
    readonly property var device: roku.devices.find(item => item.address === selection) || roku.devices[0]
    spacing: theme.px(18)

    function editDevice(entry) {
        editor.previous = entry ? entry.address : ""
        deviceName.text = entry ? entry.name : ""
        address.text = entry ? entry.address : ""
        editor.open()
    }

    PageTitle {
        theme: view.theme; width: parent.width
        title: "Roku remote"
        subtitle: "Control a Roku TV on your local network."
    }
    Flow {
        width: parent.width; spacing: view.theme.gap
        Repeater {
            model: roku.devices
            TvButton {
                required property var modelData
                theme: view.theme; compact: true; width: theme.px(235)
                label: modelData.name
                focusKey: "roku:" + modelData.address
                selected: view.device?.address === modelData.address
                onInvoked: view.selection = modelData.address
            }
        }
        TvButton {
            theme: view.theme; compact: true; label: "Add Roku"; symbol: "plus"
            onInvoked: view.editDevice(null)
        }
        TvButton {
            theme: view.theme; compact: true; label: "Edit Roku"
            visible: !!view.device
            onInvoked: view.editDevice(view.device)
        }
        TvButton {
            theme: view.theme; compact: true; width: theme.px(205); label: "Check connection"
            visible: !!view.device
            onInvoked: roku.check(view.device.address)
        }
    }
    Text {
        width: parent.width
        text: roku.status || (view.device ? view.device.address :
            "Find the TV’s IP address under Settings › Network › About, then choose Add Roku.")
        color: view.theme.muted
        font.pixelSize: view.theme.px(18)
        wrapMode: Text.WordWrap
    }
    Grid {
        visible: !!view.device
        columns: 4; spacing: view.theme.gap
        Repeater {
            model: [
                ["Home", "Home"], ["Up", "Up"], ["Back", "Back"], ["Options", "Info"],
                ["Left", "Left"], ["OK", "Select"], ["Right", "Right"], ["Down", "Down"],
                ["Rewind", "Rev"], ["Play / Pause", "Play"], ["Fast forward", "Fwd"], ["Power off", "PowerOff"],
                ["Volume −", "VolumeDown"], ["Mute", "VolumeMute"], ["Volume +", "VolumeUp"],
                ["HDMI 1", "InputHDMI1"], ["HDMI 2", "InputHDMI2"], ["HDMI 3", "InputHDMI3"], ["HDMI 4", "InputHDMI4"]
            ]
            TvButton {
                required property var modelData
                theme: view.theme; compact: true; width: theme.px(205)
                label: modelData[0]
                onInvoked: roku.press(view.device.address, modelData[1])
            }
        }
    }
    Dialog {
        id: editor
        property string previous: ""
        parent: Overlay.overlay
        anchors.centerIn: parent
        modal: true
        width: view.theme.px(540)
        title: previous ? "Edit Roku" : "Add Roku"
        onOpened: deviceName.forceActiveFocus()

        contentItem: ColumnLayout {
            TextField {
                id: deviceName
                Layout.fillWidth: true
                placeholderText: "TV name"
                Accessible.name: placeholderText
                maximumLength: 48
                onAccepted: address.forceActiveFocus()
            }
            TextField {
                id: address
                Layout.fillWidth: true
                placeholderText: "TV IP address"
                Accessible.name: placeholderText
                maximumLength: 15
                onAccepted: saveButton.clicked()
            }
            Label {
                Layout.fillWidth: true
                text: roku.status
                wrapMode: Text.WordWrap
            }
            RowLayout {
                Button {
                    id: saveButton
                    text: "Save"
                    onClicked: {
                        const saved = roku.saveDevice(editor.previous, deviceName.text, address.text)
                        if (saved) {
                            view.selection = saved
                            editor.close()
                        }
                    }
                }
                Button { text: "Cancel"; onClicked: editor.close() }
                Button {
                    text: "Remove saved Roku"
                    visible: !!editor.previous
                    onClicked: { roku.removeDevice(editor.previous); editor.close() }
                }
            }
        }
    }
}
