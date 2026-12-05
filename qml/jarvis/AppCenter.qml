import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Column {
    id: center
    required property Theme theme
    property bool advanced: false
    property bool editing: false
    property string filter: "All"
    property string query: ""
    property string operation: ""
    property string picked: ""
    readonly property var current: entertainment.catalog.find(app => app.desktop_id === picked)
    spacing: theme.px(16)

    PageTitle {
        theme: center.theme; width: parent.width
        title: center.editing ? "Edit favorites" : "App Center"
        subtitle: "Streaming shortcuts, installed apps and available clients."
    }
    Row {
        spacing: center.theme.gap
        TvButton {
            theme: center.theme; compact: true; symbol: "apps"; width: theme.px(216)
            label: center.advanced ? "Hide desktop apps" : "Show desktop apps"
            onInvoked: center.advanced = !center.advanced
        }
        TvButton {
            theme: center.theme; compact: true; symbol: "plus"; width: theme.px(195)
            label: "Add shortcut"
            onInvoked: { shortcutName.text = ""; shortcutUrl.text = ""; shortcut.open() }
        }
        TvButton {
            theme: center.theme; compact: true; symbol: "star"; width: theme.px(220)
            label: "Reorder favorites"
            visible: center.editing && library.favorites.length > 1
            onInvoked: orderDialog.open()
        }
        TvButton {
            theme: center.theme; compact: true; symbol: "star"; width: theme.px(195)
            label: center.editing ? "Done editing" : "Edit favorites"
            onInvoked: center.editing = !center.editing
        }
    }
    Row {
        width: parent.width; spacing: theme.px(8)
        Repeater {
            model: ["All", "Installed", "Available", "Entertainment", "Gaming", "Music", "Utilities", "Internet"]
            TvButton {
                required property string modelData
                width: (center.width - 7 * center.theme.px(8)) / 8
                theme: center.theme; compact: true; label: modelData
                selected: center.filter === modelData
                onInvoked: center.filter = modelData
            }
        }
    }
    TvButton {
        theme: center.theme; compact: true; width: theme.px(270)
        label: center.query ? "Search: " + center.query : "Search applications"
        onInvoked: { searchInput.text = center.query; searchDialog.open() }
    }

    TileGrid {
        width: parent.width; theme: center.theme; columns: 5
        tiles: entertainment.catalog.filter(app => {
            const matches = center.filter === "All" || center.filter === app.group ||
                (center.filter === "Installed" && app.installed) ||
                (center.filter === "Available" && (app.available || app.canInstall))
            return matches && app.name.toLowerCase().includes(center.query.toLowerCase())
        }).map(app => ({name: app.name, detail: app.detail, color: app.color, symbol: app.group === "Gaming" ? "gaming" : "media",
                        mark: library.favorites.some(fav => fav.desktop_id === app.desktop_id) ? "★" : "",
                        key: app.desktop_id}))
        onChosen: tile => { center.picked = tile.key; details.open() }
    }

    Repeater {
        model: library.groups.filter(group => center.advanced || ["Media", "Games", "Internet", "Utilities"].includes(group.title))
            .filter(group => center.filter === "All" || center.filter === "Installed" ||
                    ({Media: "Entertainment", Games: "Gaming"}[group.title] || group.title) === center.filter)
        AppShelf {
            required property var modelData
            theme: center.theme; width: center.width
            title: modelData.title
            apps: modelData.apps.filter(app => app.name.toLowerCase().includes(center.query.toLowerCase()))
            editing: center.editing
            visible: apps.length > 0
        }
    }
    Text {
        text: entertainment.message
        color: center.theme.ice; font.pixelSize: center.theme.px(18)
        width: parent.width; wrapMode: Text.WordWrap
    }

    Dialog {
        id: orderDialog
        anchors.centerIn: Overlay.overlay; modal: true; width: center.theme.px(570)
        title: "Reorder favorites"
        standardButtons: Dialog.Close
        property string selected: ""
        onOpened: { selected = library.favorites[0]?.desktop_id || ""; ordered.forceActiveFocus() }
        contentItem: ColumnLayout {
            ComboBox {
                id: ordered
                Layout.fillWidth: true
                model: library.favorites
                textRole: "name"; valueRole: "desktop_id"
                currentIndex: Math.max(0, library.favorites.findIndex(app => app.desktop_id === orderDialog.selected))
                onActivated: orderDialog.selected = currentValue
            }
            RowLayout {
                Button { text: "Move earlier"; onClicked: library.moveFavorite(orderDialog.selected, -1) }
                Button { text: "Move later"; onClicked: library.moveFavorite(orderDialog.selected, 1) }
            }
        }
    }

    Dialog {
        id: details
        anchors.centerIn: Overlay.overlay; modal: true; width: center.theme.px(620)
        title: center.current?.name || "Application"
        standardButtons: Dialog.Close
        contentItem: ColumnLayout {
            Label { text: center.current?.detail || "" }
            Button {
                text: "Open app"; enabled: !!center.current?.available
                onClicked: { entertainment.launch(center.picked); details.close() }
            }
            Button {
                text: "Toggle favorite"
                onClicked: library.toggleFavorite(center.picked)
            }
            RowLayout {
                Button { text: "Move favorite earlier"; onClicked: library.moveFavorite(center.picked, -1) }
                Button { text: "Move favorite later"; onClicked: library.moveFavorite(center.picked, 1) }
            }
            RowLayout {
                Repeater {
                    model: ["install", "update", "uninstall"]
                    Button {
                        required property string modelData
                        text: modelData
                        visible: modelData === "install" ? !!center.current?.canInstall : !!center.current?.managed
                        enabled: !entertainment.busy
                        onClicked: { center.operation = modelData; confirm.open() }
                    }
                }
            }
            Button {
                visible: center.current?.group === "Custom shortcuts"
                text: "Remove shortcut"
                onClicked: { center.operation = "remove shortcut"; confirm.open() }
            }
        }
    }
    Dialog {
        id: confirm
        anchors.centerIn: Overlay.overlay; modal: true
        title: "Confirm " + center.operation
        standardButtons: Dialog.Ok | Dialog.Cancel
        Label { text: center.current?.name || "" }
        onAccepted: {
            if (center.operation === "remove shortcut") entertainment.removeShortcut(center.picked)
            else entertainment.manage(center.picked, center.operation)
            details.close()
        }
    }
    Dialog {
        id: searchDialog
        anchors.centerIn: Overlay.overlay; modal: true; width: center.theme.px(490)
        title: "Search applications"; standardButtons: Dialog.Ok | Dialog.Cancel
        TextField { id: searchInput; width: parent.width; placeholderText: "Application name"; onAccepted: searchDialog.accept() }
        onOpened: searchInput.forceActiveFocus()
        onAccepted: center.query = searchInput.text.trim()
    }
    Dialog {
        id: shortcut
        anchors.centerIn: Overlay.overlay; modal: true; width: center.theme.px(590)
        title: "Add a browser shortcut"; standardButtons: Dialog.Ok | Dialog.Cancel
        ColumnLayout {
            width: parent.width
            TextField { id: shortcutName; Layout.fillWidth: true; placeholderText: "Name" }
            TextField { id: shortcutUrl; Layout.fillWidth: true; placeholderText: "https://…" }
        }
        onOpened: shortcutName.forceActiveFocus()
        onAccepted: entertainment.addShortcut(shortcutName.text, shortcutUrl.text)
    }
}
