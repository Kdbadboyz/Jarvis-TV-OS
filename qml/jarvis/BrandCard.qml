import QtQuick

TvButton {
    id: card
    required property var app
    property bool landscape: true
    property bool showStatus: false
    label: app.name
    detail: showStatus ? app.detail || "" : ""
    icon: app.brandMark || app.icon_source || ""
    surfaceColor: app.color || theme.material
    branded: !!app.color
    landscapeArt: landscape
    symbol: icon ? "" : "apps"
}
