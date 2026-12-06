import QtQuick

Column {
    id: shelf
    required property Theme theme
    required property string title
    required property var apps
    property bool editing: false
    property int maxColumns: 7
    objectName: title
    spacing: theme.px(12)

    SectionLabel { theme: shelf.theme; text: shelf.title }
    Grid {
        width: parent.width
        columns: Math.max(1, Math.min(shelf.maxColumns, Math.floor((width + spacing) / (shelf.theme.px(183) + spacing))))
        spacing: shelf.theme.gap
        Repeater {
            model: shelf.apps
            TvButton {
                required property var modelData
                theme: shelf.theme
                width: Math.floor((shelf.width - (parent.columns - 1) * parent.spacing) / parent.columns)
                height: theme.px(152)
                focusKey: shelf.title + ":" + modelData.desktop_id
                label: modelData.name
                icon: modelData.brandMark || modelData.icon_source || ""
                branded: !!modelData.color
                landscapeArt: !!modelData.brandMark
                symbol: !icon ? "apps" : ""
                surfaceColor: modelData.color || theme.material
                mark: shelf.editing && library.favorites.some(app => app.desktop_id === modelData.desktop_id) ? "★" : ""
                opacity: appLauncher.loadingId === modelData.desktop_id ? 0.6 : 1
                onInvoked: shelf.editing ? library.toggleFavorite(modelData.desktop_id) : library.launch(modelData.desktop_id)
            }
        }
    }
    Text {
        visible: shelf.apps.length === 0
        text: "No apps here yet."
        color: shelf.theme.muted
        font.pixelSize: shelf.theme.px(18)
    }
}
