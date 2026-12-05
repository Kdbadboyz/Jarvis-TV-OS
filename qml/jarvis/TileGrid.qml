import QtQuick

Grid {
    id: grid
    required property Theme theme
    required property var tiles
    signal chosen(var tile)
    columns: Math.max(1, Math.floor((width + spacing) / (theme.px(255) + spacing)))
    spacing: theme.gap
    Repeater {
        model: grid.tiles
        TvButton {
            required property var modelData
            theme: grid.theme
            width: Math.floor((grid.width - (grid.columns - 1) * grid.spacing) / grid.columns)
            panel: true
            label: modelData.name
            detail: modelData.detail
            mark: modelData.mark || ""
            symbol: modelData.symbol || ""
            surfaceColor: modelData.color || theme.surface
            dimmed: modelData.dimmed || false
            artwork: modelData.artwork || ""
            onInvoked: grid.chosen(modelData)
        }
    }
}
