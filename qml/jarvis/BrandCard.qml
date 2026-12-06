import QtQuick

TvButton {
    id: card
    required property var app
    property bool landscape: true
    property bool showStatus: false
    focusKey: app.desktop_id || label
    label: app.name
    detail: showStatus ? app.detail || "" : ""
    icon: app.brandMark || app.icon_source || ""
    surfaceColor: app.color || theme.material
    branded: !!app.color
    landscapeArt: landscape && !!app.brandMark
    symbol: icon ? "" : "apps"
}
