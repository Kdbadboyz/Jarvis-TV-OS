import QtQuick
import QtQuick.Controls

Column {
    id: view
    required property Theme theme
    required property string key
    signal back()
    readonly property var entry: entertainment.catalog.find(app => app.desktop_id === key)
    property string operation: ""
    spacing: theme.px(23)

    Row {
        width: parent.width
        spacing: view.theme.gap
        BrandCard {
            theme: view.theme; app: view.entry || {name: "App unavailable"}
            width: parent.width * 0.35; height: view.theme.px(275)
            enabled: false
        }
        Column {
            width: parent.width * 0.60
            anchors.verticalCenter: parent.verticalCenter
            spacing: view.theme.px(14)
            PageTitle {
                theme: view.theme; width: parent.width
                title: view.entry?.name || "App unavailable"
                subtitle: view.entry?.detail || ""
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap
                color: view.theme.muted; font.pixelSize: view.theme.px(20)
                text: view.entry?.url ? "Opens in a dedicated browser profile. The provider handles sign-in and playback."
                     : view.entry?.installed ? "Installed on this device."
                     : "This app needs a supported native client. Check the installation actions below."
            }
        }
    }
    Flow {
        width: parent.width
        spacing: view.theme.gap
        TvButton {
            theme: view.theme; compact: true; symbol: "media"
            label: "Open app"; enabled: !!view.entry?.available
            onInvoked: entertainment.launch(view.key)
        }
        TvButton {
            theme: view.theme; compact: true; symbol: "star"; width: theme.px(218)
            label: library.favorites.some(app => app.desktop_id === view.key) ? "Remove favorite" : "Add to favorites"
            enabled: !!view.entry
            onInvoked: library.toggleFavorite(view.key)
        }
        Repeater {
            model: ["install", "update", "uninstall", "remove shortcut"]
            TvButton {
                required property string modelData
                theme: view.theme; compact: true; width: theme.px(186)
                label: modelData[0].toUpperCase() + modelData.slice(1)
                visible: modelData === "install" ? !!view.entry?.canInstall :
                    modelData === "remove shortcut" ? view.entry?.group === "Custom shortcuts" : !!view.entry?.managed
                enabled: !entertainment.busy
                onInvoked: { view.operation = modelData; confirm.open() }
            }
        }
    }
    Text {
        width: parent.width; wrapMode: Text.WordWrap; color: view.theme.muted
        font.pixelSize: view.theme.px(20)
        text: entertainment.message
    }
    Dialog {
        id: confirm
        anchors.centerIn: Overlay.overlay; modal: true
        title: "Confirm " + view.operation
        standardButtons: Dialog.Ok | Dialog.Cancel
        Label { text: view.entry?.name || "" }
        onAccepted: {
            if (view.operation === "remove shortcut") {
                entertainment.removeShortcut(view.key)
                view.back()
            } else entertainment.manage(view.key, view.operation)
        }
    }
}
