"""Run with an isolated HOME, Qt offscreen screen config, and optional output directory."""
import os
from pathlib import Path
import sys
import traceback

from PySide6.QtCore import QCoreApplication, QMetaObject, QTimer, Qt
from PySide6.QtGui import QGuiApplication, QIcon
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtTest import QTest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import main

THEMES = ("Aurora", "Obsidian", "Ember", "Glacier", "Nebula", "Forest")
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
            assert (config.themeName, config.homeLayout, config.reducedMotion, config.highContrast) == ("Forest", "Horizon", True, True)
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
        if fixture:
            library.addSource(fixture)

        def key(*sequence):
            for value in sequence:
                QTest.keyClick(screen, value)
                QTest.qWait(65)

        def page(name):
            assert screen.property("page") == name, (screen.property("page"), name)

        def capture(name=None):
            QTest.qWait(190)
            image = screen.grabWindow()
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
                           ("Apps", "app-center"), ("Settings", "settings")):
            key(Qt.Key_Right, Qt.Key_Return)
            page(name)
            capture(shot)
        key(Qt.Key_Down, Qt.Key_Return, Qt.Key_Return)
        page("Personalization")
        key(Qt.Key_Return)
        page("Themes")
        capture("theme-picker")
        key(Qt.Key_Escape)
        page("Personalization")
        key(Qt.Key_Home)
        page("Home")
        screen.setProperty("page", "Media")
        capture("entertainment-media")
        config.homeLayout = "Cinema"
        key(Qt.Key_Home)
        capture("entertainment-streaming")
        config.reducedMotion = True
        config.highContrast = True
        config.themeName = "Forest"
        config.homeLayout = "Horizon"
        capture()
        catalog.manage("jarvis:netflix", "install")
        assert catalog.message
        print("Passed 18 theme/layout combinations plus directional, Home, Back, media and error checks:",
              screen.size())


main.QQmlApplicationEngine = TestEngine
main.main()
