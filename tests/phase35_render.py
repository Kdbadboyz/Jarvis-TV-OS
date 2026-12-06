"""Run with an isolated HOME, Qt offscreen screen config, and optional output directory."""
import os
from pathlib import Path
import sys
import traceback
from time import perf_counter
from statistics import median

from PySide6.QtCore import QCoreApplication, QMetaObject, QTimer, Qt
from PySide6.QtGui import QGuiApplication, QIcon
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtTest import QTest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import main

THEMES = ("Aurora", "Obsidian", "Ember", "Glacier", "Nebula", "Forest", "Cyberpunk", "Pearl")
LAYOUTS = ("Hybrid", "Cinema", "Horizon")


class TestEngine(QQmlApplicationEngine):
    def load(self, url):
        QIcon.setThemeSearchPaths(["/usr/share/icons", "/usr/share/pixmaps"])
        QIcon.setThemeName("Adwaita")
        QIcon.setFallbackThemeName("hicolor")
        super().load(url)
        if self.rootObjects():
            QTimer.singleShot(250, self.run)

    def run(self):
        try:
            self.verify()
        except Exception:
            traceback.print_exc()
            QCoreApplication.exit(1)
        else:
            QCoreApplication.quit()

    def verify(self):
        screen = self.rootObjects()[0]
        ctx = self.rootContext()
        config = ctx.contextProperty("appConfig")
        library = ctx.contextProperty("library")
        gaming = ctx.contextProperty("gaming")
        catalog = ctx.contextProperty("entertainment")
        weather = ctx.contextProperty("weather")
        fixture = os.environ.get("JARVIS_MEDIA_FIXTURE")
        output = os.environ.get("JARVIS_SCREENSHOTS")

        if os.environ.get("JARVIS_RESTART"):
            assert (config.themeName, config.homeLayout, config.reducedMotion, config.highContrast) == ("Pearl", "Horizon", True, True)
            assert config.horizonOrder[0] == "clock" and "media" in config.hiddenWidgets
            assert config.themeWallpapers["Pearl"] == str(Path(__file__).resolve().parents[1] / "qml/assets/wallpapers/pearl.webp")
            assert library.favorites[0]["desktop_id"] == "jarvis:youtube"
            assert gaming.devices[0]["name"] == "Fixture · Living room PC"
            assert fixture in library.sources
            assert catalog.entry("jarvis:netflix")["name"] == "Netflix"
            print("Verified persisted theme, layout, favorites, motion, contrast, devices and media sources")
            return

        assert config.themeName == "Aurora"
        assert not library.favorites
        library.toggleFavorite("jarvis:netflix")
        library.toggleFavorite("jarvis:youtube")
        library.moveFavorite("jarvis:youtube", -1)
        catalog.addShortcut("Fixture · browser session", "https://example.invalid/")
        config.recordLaunch(catalog.catalog[-1]["desktop_id"])
        library.favoritesChanged.emit()
        catalog.report("")
        gaming.saveDevice("", "Fixture · Living room PC", "moonlight", "192.0.2.10", "")
        gaming.saveDevice("", "Fixture · PlayStation", "chiaki", "", "")
        gaming.saveDevice("", "Fixture · Xbox", "xbox", "", "")
        if fixture:
            library.addSource(fixture)

        def key(*sequence):
            for value in sequence:
                QTest.keyClick(screen, value)
                QTest.qWait(65)

        def page(name):
            assert screen.property("page") == name, (screen.property("page"), name)

        readings = []
        def capture(name=None):
            QTest.qWait(340 if not name else 650)
            begin = perf_counter()
            image = screen.grabWindow()
            readings.append((perf_counter() - begin) * 1000)
            assert image.size() == screen.size() == QGuiApplication.primaryScreen().size()
            if name and output:
                assert image.save(str(Path(output) / (name + ".png")))

        for _ in range(44):
            if weather.temperature != "--°C" and not library.scanning:
                break
            QTest.qWait(220)
        assert weather.temperature != "--°C", weather.condition
        assert not library.scanning
        if fixture:
            assert {item["kind"] for item in library.videos} == {"Movies", "TV shows", "Music"}
        print(f"Live weather: {weather.location} {weather.temperature}")

        config.reducedMotion = True
        for theme in THEMES:
            config.themeName = theme
            for layout in LAYOUTS:
                config.homeLayout = layout
                capture("theme-" + theme.lower() if layout == "Hybrid" else None)
        config.themeName = "Aurora"
        for layout in LAYOUTS:
            config.homeLayout = layout
            capture("home-" + layout.lower())
        key(Qt.Key_Home)
        active = screen.activeFocusItem()
        assert active.hasActiveFocus() and active.property("label") == "Home"
        for name, shot in (("Gaming", "gaming-fixtures"), ("Media", "media-fixtures"),
                           ("Apps", "app-center"), ("Smart Home", "smart-home"), ("Settings", "settings")):
            key(Qt.Key_Right, Qt.Key_Return)
            page(name)
            capture(shot)
            if name == "Smart Home":
                key(Qt.Key_Down, Qt.Key_Return)
                page("Rooms")
                key(Qt.Key_Escape)
                page("Smart Home")
                origin = screen.activeFocusItem()
                smart_home = ctx.contextProperty("smartHome")
                events = ctx.contextProperty("homeEvents")
                smart_home.save("fixture_doorbell", "camera.porch", True, False)
                events.eventReceived.emit("fixture_doorbell", {})
                QTest.qWait(65)
                assert screen.activeFocusItem().property("label") == "View"
                key(Qt.Key_Right)
                assert screen.activeFocusItem().property("label") == "Dismiss"
                key(Qt.Key_Return)
                assert not smart_home.notification
                assert screen.activeFocusItem() == origin
                smart_home.save("", "", False, False)
                key(Qt.Key_Up)
        key(Qt.Key_Down, Qt.Key_Return, Qt.Key_Return)
        page("Personalization")
        key(Qt.Key_Return)
        page("Themes")
        capture("theme-gallery")
        # Select another visual treatment then confirm the active setting does not change.
        key(Qt.Key_Down)
        assert config.themeName == "Aurora"
        key(Qt.Key_Escape)
        page("Personalization")
        key(Qt.Key_Home)
        page("Home")
        screen.setProperty("appDetailKey", "jarvis:netflix")
        screen.setProperty("page", "Application detail")
        QMetaObject.invokeMethod(screen, "focusContent")
        capture("application-detail")
        assert catalog.entry("jarvis:netflix")["brandMark"]

        if fixture:
            item = next(x for x in library.videos if x["kind"] == "Movies")
            screen.setProperty("mediaDetailItem", item)
            screen.setProperty("page", "Media detail")
            library.loadMetadata(item["path"])
            for _ in range(110):
                if library.metadata.get("duration"):
                    break
                QTest.qWait(60)
            if __import__("shutil").which("ffprobe"):
                assert library.metadata["duration"] > 0
            capture("media-detail")
        config.homeLayout = "Cinema"
        key(Qt.Key_Home)
        capture("entertainment-streaming")
        config.themeName = "Pearl"
        config.homeLayout = "Hybrid"
        capture("light-mode")
        config.highContrast = True
        capture("high-contrast")
        config.homeLayout = "Horizon"
        config.moveWidget("clock", -1)
        config.toggleWidget("media")
        assert config.horizonOrder[0] == "clock" and "media" in config.hiddenWidgets
        config.setThemeWallpaper("Pearl", str(Path(__file__).resolve().parents[1] / "qml/assets/wallpapers/pearl.webp"))
        catalog.manage("jarvis:netflix", "install")
        assert catalog.message
        print("Passed 24 theme/layout combinations, directional/Home/Back, app/media details, widget preferences and error checks:",
              screen.size())
        print(f"Median Qt offscreen software grab: {median(readings):.1f} ms ({len(readings)} captures)")


main.QQmlApplicationEngine = TestEngine
main.main()
