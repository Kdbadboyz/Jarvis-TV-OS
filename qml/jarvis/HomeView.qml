import QtQuick

Column {
    id: home
    required property Theme theme
    required property string layoutName
    property date now: new Date()
    signal navigate(string page)
    spacing: theme.px(23)

    Timer {
        interval: 1000
        running: home.visible
        repeat: true
        onTriggered: home.now = new Date()
    }

    Rectangle {
        id: hero
        visible: home.layoutName !== "Horizon"
        width: parent.width
        height: home.theme.px(home.layoutName === "Cinema" ? 382 : 320)
        color: "#13243a"
        border.color: home.theme.line
        clip: true
        Image {
            anchors.fill: parent
            source: "../assets/alpine.webp"
            fillMode: Image.PreserveAspectCrop
            verticalAlignment: Image.AlignVCenter
            horizontalAlignment: Image.AlignRight
            sourceSize.width: Math.min(1920, hero.width)
            asynchronous: true
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "#f0080c14" }
                GradientStop { position: 0.49; color: "#99101b2a" }
                GradientStop { position: 1; color: "#10101b2a" }
            }
        }
        Column {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: home.theme.px(35)
            width: parent.width * 0.47
            spacing: home.theme.px(7)
            Text {
                width: parent.width
                text: home.layoutName === "Cinema" ? "CINEMA" : Qt.formatDate(home.now, "dddd, MMMM d").toUpperCase()
                color: home.theme.accent
                font.pixelSize: home.theme.px(16)
                font.weight: Font.DemiBold
                font.letterSpacing: home.theme.px(2)
                elide: Text.ElideRight
            }
            Text {
                width: parent.width
                text: home.layoutName === "Cinema" ? "Movie night" : Qt.formatTime(home.now, "h:mm AP")
                color: home.theme.ice
                font.pixelSize: home.theme.px(home.layoutName === "Cinema" ? 66 : 69)
                font.weight: Font.DemiBold
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: home.theme.px(28)
            }
            Text {
                width: parent.width
                text: home.layoutName === "Cinema" ? "Find your next watch in Media." :
                      weather.icon + "  " + weather.temperature + "  " + weather.condition +
                      (weather.location ? " · " + weather.location : "")
                color: home.theme.ice
                font.pixelSize: home.theme.px(20)
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }
            TvButton {
                theme: home.theme
                compact: true
                label: home.layoutName === "Cinema" ? "Browse Media" : "Browse Apps"
                onInvoked: home.navigate(home.layoutName === "Cinema" ? "Media" : "Apps")
            }
        }

        ForecastStrip {
            theme: home.theme
            visible: home.layoutName === "Hybrid" && days.length > 0
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            anchors.margins: home.theme.px(22)
            width: Math.min(implicitWidth, parent.width * 0.48)
        }
    }

    Column {
        visible: home.layoutName === "Horizon"
        width: parent.width
        spacing: home.theme.px(13)
        SectionLabel { theme: home.theme; text: "Your dashboard" }
        Row {
            width: parent.width
            spacing: home.theme.gap
            DashboardCard {
                theme: home.theme
                width: (parent.width - 2 * parent.spacing) / 3
                label: "Local time"; value: Qt.formatTime(home.now, "h:mm AP")
                detail: Qt.formatDate(home.now, "dddd, MMMM d")
            }
            DashboardCard {
                theme: home.theme
                width: (parent.width - 2 * parent.spacing) / 3
                label: weather.location || "Weather"; value: weather.temperature
                detail: weather.condition + " · Feels like " + weather.feelsLike
                valueColor: home.theme.accent
            }
            DashboardCard {
                theme: home.theme
                width: (parent.width - 2 * parent.spacing) / 3
                label: "Gaming"; value: gaming.devices.length + " saved"
                detail: "Availability unverified"
            }
        }
    }
    ForecastStrip {
        theme: home.theme
        dashboard: true
        visible: home.layoutName === "Horizon" && days.length > 0
        width: Math.min(implicitWidth, parent.width)
    }
    AppShelf {
        theme: home.theme
        width: parent.width
        title: home.layoutName === "Cinema" ? "Entertainment apps" : "Favorite apps"
        apps: home.layoutName === "Cinema" ? library.media : library.favorites
    }
    Row {
        spacing: home.theme.gap
        TvButton { theme: home.theme; compact: true; label: "Gaming Hub"; onInvoked: home.navigate("Gaming") }
        TvButton { theme: home.theme; compact: true; label: "Media"; onInvoked: home.navigate("Media") }
        TvButton { theme: home.theme; compact: true; label: "Personalize"; onInvoked: home.navigate("Personalization") }
    }
}
