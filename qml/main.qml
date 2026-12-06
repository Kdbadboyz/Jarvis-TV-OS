import QtQuick
import QtQuick.Controls
import QtQuick.Window
import QtQuick.Dialogs

import "components"
import "jarvis"

ApplicationWindow {
    id: root
    visible: true
    visibility: Window.FullScreen
    flags: Qt.FramelessWindowHint
    color: design.obsidian
    title: "LauncherTV"
    property string page: "Home"
    property string cameraEntity: ""
    property bool notificationCamera: false
    property string roomSelection: "-"
    property var doorbellOrigin: null
    property string appDetailKey: ""
    property string appFilter: "All"
    property string appQuery: ""
    property var mediaDetailItem: null
    property var history: []
    property var overlayOrigin: null
    property bool editingFavorites: false
    property var wallpapers: []
    property string cachedWallpaperFolder: ""
    property string lastAccentSource: ""
    property int wallpaperIndex: 0
    readonly property string wallpaper: appConfig.themeWallpapers[design.themeName]
                                        ? "file://" + appConfig.themeWallpapers[design.themeName]
                                        : appConfig.backgroundImage
                                        ? "file://" + appConfig.backgroundImage
                                        : wallpapers.length ? wallpapers[wallpaperIndex] : ""
    readonly property color sectionGlow: section === "Media" ? Qt.tint(design.glow, "#62bc5529") :
        section === "Gaming" ? Qt.tint(design.glow, "#63279f91") :
        section === "Apps" ? Qt.tint(design.glow, "#573b69c1") : design.glow
    readonly property string section: ["Personalization", "Advanced", "Themes", "Widgets", "Home Assistant setup"].includes(page) ? "Settings"
                                      : ["Rooms", "Cameras", "Camera detail"].includes(page) ? "Smart Home"
                                      : ["Favorites", "Application detail", "Roku"].includes(page) ? "Apps" : page === "Media detail" ? "Media" : page === "Providers" ? "Gaming" : page

    onSectionChanged: smartHome.setActive(section === "Smart Home")

    Theme { id: design; viewportWidth: root.width }

    function refreshWallpapers() {
        if (cachedWallpaperFolder === appConfig.backgroundFolder)
            return
        cachedWallpaperFolder = appConfig.backgroundFolder
        const updated = appConfig.backgroundImages()
        if (JSON.stringify(updated) !== JSON.stringify(wallpapers)) {
            wallpaperIndex = 0
            wallpapers = updated
        }
    }

    function updateAccent() {
        const source = appConfig.autoAccentColor ? wallpaper : ""
        if (source === lastAccentSource)
            return
        lastAccentSource = source
        if (source)
            appConfig.highlightColor = appConfig.colorFromImage(source)
    }

    onWallpaperChanged: updateAccent()
    Component.onCompleted: { refreshWallpapers(); updateAccent(); focusTab() }

    Connections {
        target: appConfig
        function onConfigChanged() { root.refreshWallpapers(); root.updateAccent() }
    }

    Timer {
        interval: appConfig.slideshowInterval * 1000
        running: root.active && !appConfig.backgroundImage && !appConfig.themeWallpapers[design.themeName] && root.wallpapers.length > 1
        repeat: true
        onTriggered: root.wallpaperIndex = (root.wallpaperIndex + 1) % root.wallpapers.length
    }

    VisualScene {
        anchors.fill: parent
        theme: design
        customWallpaper: root.wallpaper
        home: root.page === "Home"
        layoutName: appConfig.homeLayout
        sectionGlow: root.sectionGlow
        gaming: root.section === "Gaming"
    }

    function focusTab() {
        for (let i = 0; i < navigation.count; ++i) {
            const tab = navigation.itemAt(i)
            if (tab && tab.label === section) {
                tab.forceActiveFocus()
                return
            }
        }
    }

    function focusSnapshot() {
        const focused = activeFocusItem
        return {
            page: page, scroll: body.contentY, tab: !!focused?.navigation,
            key: focused?.tvControl ? focused.focusKey : ""
        }
    }

    function restoreFocus(saved) {
        if (saved.page !== page)
            return
        body.contentY = Math.min(maxScroll(), Math.max(0, saved.scroll))
        if (saved.tab) {
            const tabs = []
            collectControls(nav, tabs)
            const previous = tabs.find(tab => tab.focusKey === saved.key)
            if (previous) previous.forceActiveFocus()
            else focusTab()
        } else {
            focusContentAt(saved.key)
        }
    }

    function openLegacy() {
        overlayOrigin = focusSnapshot()
        legacySettings.visible = true
    }

    function go(destination, primary) {
        if (destination === page)
            return
        if (primary)
            editingFavorites = false
        else if (destination === "Favorites")
            editingFavorites = true
        history = primary ? [] : history.concat([focusSnapshot()])
        page = destination
        body.contentY = 0
        if (design.motion) pageFade.restart()
        effects.click()
        Qt.callLater(primary ? focusTab : focusContent)
    }

    function goHome() {
        overlayOrigin = null
        legacySettings.visible = false
        history = []
        go("Home", true)
        body.contentY = 0
        focusTab()
    }

    function goBack() {
        if (history.length) {
            const previous = history[history.length - 1]
            history = history.slice(0, -1)
            page = previous.page
            if (design.motion) pageFade.restart()
            Qt.callLater(restoreFocus, previous)
        } else if (page !== "Home") {
            goHome()
        } else {
            focusTab()
        }
    }

    function collectControls(item, controls) {
        if (!item.visible || !item.enabled)
            return
        if (item.tvControl) {
            controls.push(item)
            return
        }
        for (const child of item.children)
            collectControls(child, controls)
    }

    function maxScroll() {
        return Math.max(0, body.contentHeight - body.height)
    }

    function reveal(item) {
        const bounds = item.mapToItem(body.contentItem, 0, 0, item.width, item.height)
        const margin = design.px(14)
        let destination = body.contentY
        if (bounds.height + 2 * margin >= body.height || bounds.y - margin < body.contentY)
            destination = bounds.y - margin
        else if (bounds.y + bounds.height + margin > body.contentY + body.height)
            destination = bounds.y + bounds.height + margin - body.height
        const next = Math.max(0, Math.min(maxScroll(), destination))
        if (Math.abs(body.contentY - next) >= 1) {
            body.cancelFlick()
            body.contentY = next
        }
    }

    function focusContent() { focusContentAt("") }

    function focusContentAt(preferredKey) {
        const controls = []
        if (content.item)
            collectControls(content.item, controls)
        const next = preferredKey ? controls.find(control => control.focusKey === preferredKey) : controls[0]
        if (next || controls.length) {
            const target = next || controls[0]
            target.forceActiveFocus()
            reveal(target)
        } else {
            focusTab()
        }
    }

    function moveFocus(key) {
        if (doorbell.visible) {
            if ([Qt.Key_Back, Qt.Key_Escape, Qt.Key_Home].includes(key)) {
                smartHome.dismiss()
                return true
            }
            if ([Qt.Key_Left, Qt.Key_Right, Qt.Key_Tab, Qt.Key_Backtab].includes(key)) {
                const buttons = []
                collectControls(doorbell, buttons)
                const direction = key === Qt.Key_Left || key === Qt.Key_Backtab ? -1 : 1
                const index = buttons.indexOf(activeFocusItem)
                buttons[(index + direction + buttons.length) % buttons.length]?.forceActiveFocus()
                return true
            }
            if ([Qt.Key_Up, Qt.Key_Down].includes(key)) return true
        }
        if (key === Qt.Key_Home) { goHome(); return true }
        if (key === Qt.Key_Escape || key === Qt.Key_Back) { goBack(); return true }
        if (key === Qt.Key_PageDown || key === Qt.Key_PageUp) {
            body.cancelFlick()
            const direction = key === Qt.Key_PageDown ? 1 : -1
            body.contentY = Math.max(0, Math.min(maxScroll(), body.contentY + direction * body.height * 0.85))
            return true
        }

        const tabFocus = activeFocusItem && activeFocusItem.navigation
        const current = activeFocusItem
        if (tabFocus && key === Qt.Key_Down) { focusContent(); return true }
        if (tabFocus && key === Qt.Key_Up) return true

        let controls = []
        if (tabFocus)
            collectControls(nav, controls)
        else if (content.item)
            collectControls(content.item, controls)
        if (!current || !current.tvControl) {
            if (key === Qt.Key_Down) { focusContent(); return true }
            if (key === Qt.Key_Up) { focusTab(); return true }
            return false
        }
        if (![Qt.Key_Up, Qt.Key_Down, Qt.Key_Left, Qt.Key_Right, Qt.Key_Tab, Qt.Key_Backtab].includes(key))
            return false

        let best = null
        if (key === Qt.Key_Tab || key === Qt.Key_Backtab) {
            const direction = key === Qt.Key_Tab ? 1 : -1
            best = controls[controls.indexOf(current) + direction]
            if (!best)
                tabFocus && direction > 0 ? focusContent() : focusTab()
        } else {
            const origin = current.mapToItem(root.contentItem, current.width / 2, current.height / 2)
            const horizontal = key === Qt.Key_Left || key === Qt.Key_Right
            const direction = key === Qt.Key_Left || key === Qt.Key_Up ? -1 : 1
            let bestScore = Infinity
            for (const item of controls) {
                if (item === current)
                    continue
                const target = item.mapToItem(root.contentItem, item.width / 2, item.height / 2)
                const dx = target.x - origin.x
                const dy = target.y - origin.y
                const along = direction * (horizontal ? dx : dy)
                const centerDistance = Math.abs(horizontal ? dy : dx)
                const overlap = (horizontal ? item.height + current.height : item.width + current.width) / 2
                const across = Math.max(0, centerDistance - overlap)
                if (along <= design.px(5) || (horizontal && centerDistance > Math.min(current.height, item.height) * 0.45))
                    continue
                const score = along + across * 4 + centerDistance * 0.04
                if (score < bestScore) {
                    bestScore = score
                    best = item
                }
            }
            if (!best && key === Qt.Key_Up && !tabFocus)
                focusTab()
        }
        if (best) {
            best.forceActiveFocus()
            if (!tabFocus)
                reveal(best)
        }
        return true
    }

    Item {
        id: shell
        anchors.fill: parent
        Keys.onPressed: event => { event.accepted = root.moveFocus(event.key) }

        DoorbellNotice {
            id: doorbell
            z: 5
            theme: design
            anchors.right: parent.right; anchors.top: parent.top
            anchors.margins: design.px(24)
            width: Math.min(parent.width - design.px(48), design.px(430))
            height: implicitHeight
            visible: root.active && smartHome.notification !== "" && !legacySettings.visible
            cameraName: cameras.items.find(item => item.id === smartHome.notification)?.name ||
                        smartHome.notification.replace(/^camera\./, "").replace(/_/g, " ")
            onVisibleChanged: {
                if (visible) {
                    root.doorbellOrigin = root.focusSnapshot()
                    focusActions()
                } else if (root.doorbellOrigin) {
                    if (root.active) Qt.callLater(root.restoreFocus, root.doorbellOrigin)
                    root.doorbellOrigin = null
                }
            }
            onDismiss: smartHome.dismiss()
            onViewCamera: {
                const entity = smartHome.notification
                const origin = root.doorbellOrigin
                root.doorbellOrigin = null
                smartHome.dismiss()
                if (origin) root.restoreFocus(origin)
                root.cameraEntity = entity
                root.notificationCamera = true
                root.go("Camera detail", false)
            }
        }
        Connections {
            target: smartHome
            function onNotificationChanged() {
                if (smartHome.notification) {
                    cameras.refresh()
                    doorbellCamera.openNotificationCamera(smartHome.notification)
                } else doorbellCamera.closeCamera()
            }
        }

        Rectangle {
            id: header
            width: parent.width
            height: design.px(91)
            color: Qt.alpha(design.slate, root.page === "Home" ? 0.86 : 0.97)
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: design.line
            }
            Row {
                id: wordmark
                anchors.left: parent.left
                anchors.leftMargin: design.px(46)
                anchors.verticalCenter: parent.verticalCenter
                spacing: design.px(9)
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: design.px(11); height: width
                    rotation: 45; radius: design.px(2)
                    color: design.accent
                }
                Text {
                    text: "JARVIS"
                    color: design.ice
                    font.pixelSize: design.px(25)
                    font.weight: Font.Bold
                    font.letterSpacing: design.px(3)
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "TV"
                    color: design.accent
                    font.pixelSize: design.px(15)
                    font.weight: Font.DemiBold
                }
            }
            Row {
                id: nav
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                spacing: design.px(8)
                Repeater {
                    id: navigation
                    model: ["Home", "Gaming", "Media", "Apps", "Smart Home", "Settings"]
                    TvButton {
                        required property string modelData
                        theme: design
                        width: Math.min(design.px(modelData === "Smart Home" ? 168 : 140),
                            Math.max(design.px(86), (header.width - 2 * (wordmark.width + design.px(58)) - 5 * nav.spacing) / 6.2))
                            * (modelData === "Smart Home" ? 1.18 : 1)
                        height: design.px(48)
                        compact: true
                        navigation: true
                        selected: root.section === modelData
                        label: modelData
                        symbol: modelData === "Smart Home" ? "home" : modelData.toLowerCase()
                        onInvoked: root.go(modelData, true)
                    }
                }
            }
        }

        Flickable {
            id: body
            anchors.top: header.bottom
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            clip: true
            contentWidth: width
            contentHeight: content.y + content.height + design.px(34)
            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
                width: design.px(10)
                active: body.moving || body.contentY > 0
            }
            boundsBehavior: Flickable.StopAtBounds
            Loader {
                id: content
                NumberAnimation {
                    id: pageFade; target: content; property: "opacity"
                    from: 0.67; to: 1; duration: design.motion; easing.type: Easing.OutCubic
                }
                x: design.px(46)
                y: design.px(26)
                width: Math.max(1, body.width - 2 * x)
                sourceComponent: {
                    switch (root.page) {
                    case "Roku": return rokuPage
                    case "Smart Home": return smartHomePage
                    case "Home Assistant setup": return homeAssistantSetupPage
                    case "Rooms": return roomsPage
                    case "Cameras": return camerasPage
                    case "Camera detail": return cameraDetailPage
                    case "Gaming": return gamingPage
                    case "Providers": return providersPage
                    case "Media": return mediaPage
                    case "Application detail": return appDetailPage
                    case "Media detail": return mediaDetailPage
                    case "Apps":
                    case "Favorites": return appsPage
                    case "Settings": return settingsPage
                    case "Advanced": return advancedPage
                    case "Personalization": return personalizePage
                    case "Themes": return themesPage
                    case "Widgets": return widgetsPage
                    default: return homePage
                    }
                }
            }
        }
    }

    Component {
        id: homePage
        HomeView { theme: design; layoutName: appConfig.homeLayout; onNavigate: page => root.go(page, false); onMediaDetails: item => root.openMediaDetail(item) }
    }
    Component {
        id: camerasPage
        CamerasView {
            theme: design
            onOpenCamera: entity => { root.cameraEntity = entity; root.notificationCamera = false; root.go("Camera detail", false) }
        }
    }
    Component { id: cameraDetailPage; CameraDetail { theme: design; entity: root.cameraEntity; fromNotification: root.notificationCamera } }
    Component {
        id: smartHomePage
        SmartHomeView {
            theme: design
            onNavigate: page => { root.roomSelection = "-"; root.go(page, false) }
            onOpenRoom: roomId => { root.roomSelection = roomId; root.go("Rooms", false) }
        }
    }
    Component { id: homeAssistantSetupPage; HomeAssistantSetup { theme: design } }
    Component { id: roomsPage; RoomControls { theme: design; selectedRoom: root.roomSelection } }
    Component { id: rokuPage; RokuView { theme: design } }
    Component { id: gamingPage; GamingView { theme: design; onNavigate: page => root.go(page, false) } }
    FolderDialog {
        id: mediaFolderDialog
        title: "Choose a media folder"
        onAccepted: {
            const url = selectedFolder.toString()
            if (url.startsWith("file://"))
                library.addSource(decodeURIComponent(url.slice(7)))
        }
    }
    Dialog {
        id: serverDialog
        anchors.centerIn: Overlay.overlay; modal: true; width: design.px(540)
        title: "Add Plex or Jellyfin server"
        standardButtons: Dialog.Ok | Dialog.Cancel
        Column {
            width: parent.width; spacing: design.px(8)
            TextField { id: serverName; width: parent.width; placeholderText: "Server name" }
            TextField { id: serverUrl; width: parent.width; placeholderText: "HTTPS server address" }
        }
        onOpened: serverName.forceActiveFocus()
        onAccepted: entertainment.addServer(serverName.text, serverUrl.text)
    }

    Dialog {
        id: sourcesDialog
        anchors.centerIn: Overlay.overlay; modal: true; width: design.px(690)
        title: "Remove a folder from the index"
        standardButtons: Dialog.Cancel
        ScrollView {
            width: design.px(635); height: Math.min(design.px(365), sourcesList.implicitHeight)
            Column {
                id: sourcesList
                Repeater {
                    model: library.sources
                    Button {
                        required property string modelData
                        text: "Remove " + modelData
                        onClicked: { library.removeSource(modelData); sourcesDialog.close() }
                    }
                }
            }
        }
    }
    Component {
        id: mediaPage
        Column {
            spacing: design.px(22)
            PageTitle { theme: design; title: "Media"; subtitle: "Your videos and entertainment apps."; width: parent.width }
            Row {
                spacing: design.gap
                TvButton { theme: design; compact: true; label: "Add folder"; symbol: "folder"; onInvoked: mediaFolderDialog.open() }
                TvButton { theme: design; compact: true; label: library.scanning ? "Indexing…" : "Refresh"; enabled: !library.scanning; symbol: "update"; onInvoked: library.refreshVideos() }
                TvButton { theme: design; compact: true; width: theme.px(192); label: "Add media server"; onInvoked: serverDialog.open() }
                TvButton {
                    theme: design; compact: true; width: theme.px(192); label: "Manage folders"
                    visible: library.sources.length > 0
                    onInvoked: sourcesDialog.open()
                }
            }
            MediaCollection { theme: design; width: parent.width; immersive: true; onConfigure: mediaFolderDialog.open(); onDetails: item => root.openMediaDetail(item) }
            AppShelf {
                theme: design; width: parent.width; title: "Media services"
                apps: entertainment.catalog.filter(app => ["jarvis:plex", "jarvis:jellyfin", "jarvis:kodi", "jarvis:vlc"].includes(app.desktop_id) ||
                                                          app.group === "Media server")
            }
            Text {
                width: parent.width; wrapMode: Text.WordWrap; text: entertainment.message
                color: design.ice; font.pixelSize: design.px(17)
            }
            AppShelf { visible: library.media.length > 0; theme: design; width: parent.width; title: "Media apps"; apps: library.media }
        }
    }
    Component {
        id: providersPage
        Column {
            spacing: design.px(21)
            PageTitle { theme: design; width: parent.width; title: "Streaming setup"; subtitle: "Set up pairing, controllers and streaming in your installed client." }
            TileGrid {
                width: parent.width; theme: design
                tiles: gaming.providers.map(provider => ({
                    name: provider.name, detail: provider.browser ? "Browser application" : provider.description +
                        " · " + (provider.installed ? "Client available" : "Client not installed"),
                    symbol: "gaming", dimmed: !provider.installed, provider: provider.id, browser: provider.browser
                }))
                onChosen: tile => tile.browser ? entertainment.launch(tile.provider === "cloud" ? "jarvis:xbox-cloud" : "jarvis:geforce") : gaming.openClient(tile.provider)
            }
            Text { text: gaming.status; color: design.muted; font.pixelSize: design.px(17) }
        }
    }
    Component {
        id: appsPage
        AppCenter {
            theme: design; editing: root.editingFavorites
            onEditingChanged: root.editingFavorites = editing
            filter: root.appFilter
            query: root.appQuery
            onFilterChanged: root.appFilter = filter
            onQueryChanged: root.appQuery = query
            onRokuRequested: root.go("Roku", false)
            onDetails: key => { root.appDetailKey = key; root.go("Application detail", false) }
        }
    }
    Component {
        id: appDetailPage
        ApplicationDetail { theme: design; key: root.appDetailKey; onBack: root.goBack() }
    }
    Component {
        id: mediaDetailPage
        MediaDetail { theme: design; entry: root.mediaDetailItem }
    }
    function openMediaDetail(item) {
        mediaDetailItem = item
        library.loadMetadata(item.path)
        go("Media detail", false)
    }

    Component {
        id: settingsPage
        SettingsView {
            theme: design
            onNavigate: page => root.go(page, false)
            onLegacy: root.openLegacy()
        }
    }
    Component {
        id: advancedPage
        SystemDashboard {
            theme: design
            onNavigate: page => root.go(page, false)
            onLegacy: root.openLegacy()
        }
    }
    Component { id: widgetsPage; WidgetSettings { theme: design } }
    Component { id: themesPage; ThemeGallery { theme: design; onAccentSettings: root.openLegacy() } }
    Component {
        id: personalizePage
        PersonalizationView {
            theme: design
            onNavigate: page => root.go(page, false)
            onLegacy: root.openLegacy()
        }
    }

    SettingsPage {
        id: legacySettings
        anchors.fill: parent
        visible: false
        z: 5
        onVisibleChanged: {
            if (visible) forceActiveFocus()
            else if (root.overlayOrigin) {
                Qt.callLater(root.restoreFocus, root.overlayOrigin)
                root.overlayOrigin = null
            }
        }
    }

    Rectangle {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: design.px(18)
        width: Math.min(parent.width - design.px(48), message.implicitWidth + design.px(32))
        height: message.implicitHeight + design.px(20)
        radius: design.radius
        color: design.slate
        border.color: design.accent
        z: 10
        visible: appConfig.persistenceError !== ""
        Text {
            id: message
            anchors.centerIn: parent
            text: appConfig.persistenceError
            color: design.ice
            font.pixelSize: design.px(17)
        }
    }

    Timer { id: loadingTimeout; interval: 8000; onTriggered: appLauncher.clearLoading() }
    Connections {
        target: appLauncher
        function onSettingsRequested() { root.go("Settings", true) }
        function onLoadingChanged() { appLauncher.loadingId ? loadingTimeout.restart() : loadingTimeout.stop() }
    }
    onActiveChanged: { if (!active) appLauncher.clearLoading(); else library.refreshPlayback() }
}
