#!/usr/bin/env python3
import os
import signal
import sys
from pathlib import Path

from PySide6.QtCore import QEvent, QMetaObject, QTimer, Qt, QUrl
from PySide6.QtGui import QGuiApplication, QKeyEvent
from PySide6.QtQml import QQmlApplicationEngine
from shiboken6 import delete

from backend.cameras import Cameras, SnapshotProvider
from backend.config import AppConfig
from backend.effects import Effects
from backend.hotkey import HomeKeyListener
from backend.icon_provider import IconProvider
from backend.launcher import AppLauncher
from backend.gaming import GamingHub
from backend.gamepad import Gamepad
from backend.entertainment import Entertainment
from backend.library import Library
from backend.roku import RokuRemote
from backend.home_assistant import HomeAssistant
from backend.models import discover_applications
from backend.system_status import SystemStatus
from backend.smart_home import HomeEvents, SmartHome
from backend.weather import WeatherProvider
from backend.x11 import activate_by_name


def main():
    os.environ.setdefault("QT_QUICK_CONTROLS_STYLE", "Basic")

    app = QGuiApplication(sys.argv)
    app.setApplicationName("LauncherTV")
    app.setOrganizationName("LauncherTV")

    engine = QQmlApplicationEngine()
    engine.addImageProvider("icons", IconProvider())

    config = AppConfig()
    all_apps = discover_applications()

    launcher = AppLauncher(x11_enabled=app.platformName() == "xcb")
    launcher.launched.connect(config.recordLaunch)
    entertainment = Entertainment(config, launcher)
    library = Library(all_apps, config, launcher, entertainment)
    gaming = GamingHub(config, launcher)
    roku = RokuRemote(config)
    home_assistant = HomeAssistant(app)
    snapshots = SnapshotProvider()
    engine.addImageProvider("ha-snapshot", snapshots)
    cameras = Cameras(home_assistant, snapshots, app)
    events = HomeEvents(home_assistant, app)
    smart_home = SmartHome(config, home_assistant, events, app)
    doorbell_images = SnapshotProvider()
    engine.addImageProvider("ha-doorbell", doorbell_images)
    doorbell_camera = Cameras(home_assistant, doorbell_images, app, provider_name="ha-doorbell")
    app.aboutToQuit.connect(events.stop)
    status = SystemStatus()
    effects = Effects(config)

    weather = WeatherProvider(config.weatherLocation)

    ctx = engine.rootContext()
    ctx.setContextProperty("appConfig", config)
    ctx.setContextProperty("library", library)
    ctx.setContextProperty("entertainment", entertainment)
    ctx.setContextProperty("gaming", gaming)
    ctx.setContextProperty("roku", roku)
    ctx.setContextProperty("homeAssistant", home_assistant)
    ctx.setContextProperty("cameras", cameras)
    ctx.setContextProperty("homeEvents", events)
    ctx.setContextProperty("smartHome", smart_home)
    ctx.setContextProperty("doorbellCamera", doorbell_camera)
    ctx.setContextProperty("systemStatus", status)
    ctx.setContextProperty("effects", effects)
    ctx.setContextProperty("appLauncher", launcher)
    ctx.setContextProperty("weather", weather)

    qml_path = Path(__file__).resolve().parent / "qml" / "main.qml"
    engine.load(QUrl.fromLocalFile(str(qml_path)))

    if not engine.rootObjects():
        sys.exit(1)

    root = engine.rootObjects()[0]

    def gamepad_key(key):
        if app.focusWindow() == root:
            for event_type in (QEvent.Type.KeyPress, QEvent.Type.KeyRelease):
                app.sendEvent(root, QKeyEvent(event_type, key, Qt.KeyboardModifier.NoModifier))

    if sys.platform.startswith("linux"):
        gamepad = Gamepad(app)
        gamepad.keyPressed.connect(gamepad_key)
        app.aboutToQuit.connect(gamepad.stop)

    if app.platformName() == "xcb":
        def return_home():
            QMetaObject.invokeMethod(engine.rootObjects()[0], "goHome")
            activate_by_name("LauncherTV")

        listener = HomeKeyListener(return_home, app)
        app.aboutToQuit.connect(listener.stop)
        listener.start(config.grabHomeKey)
        grab_home_key = config.grabHomeKey

        def on_config_changed():
            nonlocal grab_home_key
            if config.grabHomeKey != grab_home_key:
                grab_home_key = config.grabHomeKey
                listener.set_override(grab_home_key)

        config.configChanged.connect(on_config_changed)

        # Let Python dispatch termination signals while Qt owns the event loop.
        signal.signal(signal.SIGINT, lambda *_: app.quit())
        signal.signal(signal.SIGTERM, lambda *_: app.quit())
        signal_timer = QTimer(app)
        signal_timer.timeout.connect(lambda: None)
        signal_timer.start(250)

    exit_code = app.exec()
    delete(engine)
    sys.exit(exit_code)


if __name__ == "__main__":
    main()
