import QtQuick

Column {
    id: home
    required property Theme theme
    required property string layoutName
    property date now: new Date()
    signal navigate(string page)
    signal mediaDetails(var entry)
    spacing: theme.px(23)

    Timer { interval: 15000; running: home.visible && home.enabled; repeat: true; onTriggered: home.now = new Date() }

    Item {
        visible: home.layoutName === "Hybrid"
        width: parent.width
        height: theme.px(294)
        Column {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: home.theme.px(4)
            Text {
                text: Qt.formatDate(home.now, "dddd, MMMM d")
                color: home.theme.ice
                font.pixelSize: home.theme.px(25)
                font.weight: Font.Medium
            }
            Text {
                text: home.theme.time(home.now)
                color: home.theme.ice
                font.pixelSize: home.theme.px(103)
                font.weight: Font.Light
            }
            Text {
                text: weather.icon + "  " + home.theme.temperature(weather.temperature) + "  " + weather.condition
                color: home.theme.ice
                font.pixelSize: home.theme.px(25)
                font.weight: Font.DemiBold
            }
            Text {
                text: [weather.location, weather.status].filter(item => item).join(" · ")
                width: home.width * 0.48
                elide: Text.ElideRight
                color: home.theme.muted
                font.pixelSize: home.theme.px(18)
            }
        }
        Column {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: home.theme.px(21)
            spacing: home.theme.px(9)
            width: parent.width * 0.43
            SectionLabel { theme: home.theme; text: "Five-day forecast" }
            ForecastStrip { theme: home.theme; width: parent.width }
        }
    }

    Item {
        visible: home.layoutName === "Cinema"
        width: parent.width
        height: home.theme.px(320)
        Column {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width * 0.62
            spacing: home.theme.px(12)
            Text {
                text: "Cinema"
                color: home.theme.ice
                font.pixelSize: home.theme.px(104)
                font.weight: Font.Black
                font.letterSpacing: -home.theme.px(3)
            }
            Text {
                width: parent.width
                text: library.videos.length ? "Your films and videos, on the big screen." : "Bring your own films and videos to the big screen."
                color: home.theme.muted
                font.pixelSize: home.theme.px(23)
                wrapMode: Text.WordWrap
            }
            TvButton {
                theme: home.theme; compact: true; symbol: "media"
                width: theme.px(195); label: "Browse Media"
                onInvoked: home.navigate("Media")
            }
        }
    }

    AppShelf {
        visible: home.layoutName === "Cinema"
        theme: home.theme; width: parent.width; title: "Streaming apps"
        apps: entertainment.catalog.filter(app => ["jarvis:netflix", "jarvis:youtube", "jarvis:prime", "jarvis:disney", "jarvis:plex"].includes(app.desktop_id))
    }
    MediaCollection {
        visible: home.layoutName === "Cinema"
        theme: home.theme; width: parent.width
        onConfigure: home.navigate("Media")
        onDetails: item => home.mediaDetails(item)
    }
    AppShelf {
        visible: home.layoutName === "Cinema" && library.media.length > 0
        theme: home.theme; width: parent.width; title: "Media apps"; apps: library.media
    }

    HorizonDashboard {
        visible: home.layoutName === "Horizon"
        theme: home.theme; width: parent.width; now: home.now
        onNavigate: page => home.navigate(page)
    }

    Column {
        visible: home.layoutName === "Hybrid"
        width: parent.width
        spacing: home.theme.px(13)
        AppShelf {
            visible: library.favorites.length > 0
            theme: home.theme; width: parent.width; title: "Favorites"; apps: library.favorites
        }
        SectionLabel { visible: library.favorites.length === 0; theme: home.theme; text: "Favorites" }
        TvButton {
            visible: library.favorites.length === 0
            width: parent.width; height: home.theme.px(122)
            theme: home.theme; panel: true; symbol: "star"
            label: "Add favorites"; detail: "Choose the apps you use most"
            onInvoked: home.navigate("Favorites")
        }
    }

    Row {
        visible: home.layoutName === "Hybrid"
        width: parent.width
        spacing: home.theme.gap
        Repeater {
            model: [
                {name: "Gaming", detail: "Your devices", icon: "gaming", tint: "#182b41"},
                {name: "Media", detail: "Your local library", icon: "media", tint: "#302133"},
                {name: "Apps", detail: "Browse installed apps", icon: "apps", tint: "#183036"},
                {name: "Personalization", detail: "Make this TV yours", icon: "paint", tint: "#242b40"}
            ]
            TvButton {
                required property var modelData
                theme: home.theme; panel: true
                width: (home.width - 3 * home.theme.gap) / 4
                height: theme.px(124)
                symbol: modelData.icon; label: modelData.name; detail: modelData.detail
                surfaceColor: Qt.tint(home.theme.surface, Qt.alpha(modelData.tint, 0.35))
                onInvoked: home.navigate(modelData.name)
            }
        }
    }
    AppShelf {
        visible: home.layoutName === "Hybrid" && appConfig.showRecents && library.recents.length > 0
        theme: home.theme; width: parent.width; title: "Recently opened apps"; apps: library.recents
    }
    Text {
        width: parent.width; wrapMode: Text.WordWrap
        text: entertainment.message
        visible: text !== ""
        color: home.theme.ice
        font.pixelSize: home.theme.px(17)
    }
}
