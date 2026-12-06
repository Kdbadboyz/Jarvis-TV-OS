import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Column {
    id: panel
    required property Theme theme
    spacing: theme.px(18)
    PageTitle { theme: panel.theme; width: parent.width; title: "Home Assistant"; subtitle: "Connection and doorbell setup" }
    Text {
        width: parent.width; wrapMode: Text.WordWrap
        color: panel.theme.muted; font.pixelSize: panel.theme.px(18)
        text: homeAssistant.configured
            ? "Connection settings are loaded from the launcher environment."
            : "Set JARVIS_HA_URL and JARVIS_HA_TOKEN in the launcher environment, then restart Jarvis."
    }
    TvButton {
        theme: panel.theme; compact: true; width: theme.px(230)
        label: "Doorbell preferences"
        onInvoked: {
            trigger.text = smartHome.preferences.trigger || ""
            camera.text = smartHome.preferences.camera || ""
            enabledBox.checked = !!smartHome.preferences.enabled
            quietBox.checked = !!smartHome.preferences.quiet
            options.open()
        }
    }
    Text {
        width: parent.width; wrapMode: Text.WordWrap
        color: panel.theme.muted; font.pixelSize: panel.theme.px(18)
        text: smartHome.message || "Notifications appear inside Jarvis. Quiet mode suppresses them."
    }
    Text {
        visible: smartHome.preferences.enabled
        text: smartHome.preferences.quiet ? "Doorbell quiet mode" : "Doorbell connection: " + homeEvents.state
        color: panel.theme.muted; font.pixelSize: panel.theme.px(18)
    }
    Dialog {
        id: options
        anchors.centerIn: Overlay.overlay; modal: true
        width: Math.min(Overlay.overlay.width * 0.9, panel.theme.px(680))
        title: "Doorbell preferences"
        standardButtons: Dialog.Save | Dialog.Cancel
        onAccepted: smartHome.save(trigger.text, camera.text, enabledBox.checked, quietBox.checked)
        onOpened: trigger.forceActiveFocus()
        contentItem: ColumnLayout {
            Label { text: "Doorbell entity ID or event type" }
            TextField { id: trigger; Layout.fillWidth: true; placeholderText: "event.front_door_ding" }
            Label { text: "Camera entity ID" }
            TextField { id: camera; Layout.fillWidth: true; placeholderText: "camera.front_door" }
            CheckBox { id: enabledBox; text: "Enable doorbell notifications" }
            CheckBox { id: quietBox; text: "Quiet mode" }
        }
    }
}
