"""Application catalog and isolated browser profiles. Authentication stays in Chromium."""
import shlex
import shutil
from pathlib import Path
from urllib.parse import urlsplit
from uuid import uuid4

from PySide6.QtCore import QObject, Property, QProcess, Signal, Slot

from .config import CONFIG_DIR, PROJECT_DIR

# Link destinations are official service entry points. Playback depends on the client and service.
SERVICES = (
    ("netflix", "Netflix", "Entertainment", "https://www.netflix.com/", "#9b1928", ""),
    ("youtube", "YouTube", "Entertainment", "https://www.youtube.com/tv", "#a82d36", ""),
    ("hulu", "Hulu", "Entertainment", "https://www.hulu.com/", "#146746", ""),
    ("disney", "Disney+", "Entertainment", "https://www.disneyplus.com/", "#185694", ""),
    ("prime", "Prime Video", "Entertainment", "https://www.primevideo.com/", "#135983", ""),
    ("max", "Max", "Entertainment", "https://www.hbomax.com/", "#2f40ae", ""),
    ("peacock", "Peacock", "Entertainment", "https://www.peacocktv.com/", "#5b437a", ""),
    ("paramount", "Paramount+", "Entertainment", "https://www.paramountplus.com/", "#2256aa", ""),
    ("apple", "Apple TV", "Entertainment", "https://tv.apple.com/", "#3c3b48", ""),
    ("spotify", "Spotify", "Music", "https://open.spotify.com/", "#18724a", ""),
    ("twitch", "Twitch", "Gaming", "https://www.twitch.tv/", "#6d3fab", ""),
    ("plex", "Plex", "Entertainment", "https://app.plex.tv/", "#815520", ""),
    ("jellyfin", "Jellyfin", "Entertainment", "", "#4a5997", "org.jellyfin.JellyfinDesktop"),
    ("kodi", "Kodi", "Entertainment", "", "#18678d", "tv.kodi.Kodi"),
    ("vlc", "VLC", "Utilities", "", "#905423", "org.videolan.VLC"),
    ("xbox-cloud", "Xbox Cloud Gaming", "Gaming", "https://www.xbox.com/play", "#267444", ""),
    ("geforce", "GeForce NOW", "Gaming", "https://play.geforcenow.com/", "#45652a", ""),
    ("retroarch", "RetroArch", "Gaming", "", "#543a80", "org.libretro.RetroArch"),
)


def web_address(value):
    try:
        parts = urlsplit(value.strip())
        return (parts.scheme in ("http", "https") and bool(parts.hostname)
                and not parts.username and not parts.password and not any(c.isspace() for c in value.strip()))
    except ValueError:
        return False


class Entertainment(QObject):
    changed = Signal()
    launched = Signal(str)

    def __init__(self, config, launcher):
        super().__init__()
        self.config = config
        self.launcher = launcher
        launcher.launchFailed.connect(self._launch_failed)
        self._message = ""
        self._installed = set()
        self._installed_ready = False
        self._remote_ready = False
        self._browser = next((path for name in ("google-chrome-stable", "google-chrome", "chromium", "chromium-browser")
                              if (path := shutil.which(name))), "")
        self._flatpak = shutil.which("flatpak")
        self._transaction = QProcess(self)
        self._transaction.setProcessChannelMode(QProcess.ProcessChannelMode.MergedChannels)
        self._transaction.finished.connect(self._finish)
        self._transaction.errorOccurred.connect(self._process_error)
        self._inspection = QProcess(self)
        self._inspection.finished.connect(self._inspect)
        self._remote = QProcess(self)
        self._remote.finished.connect(self._inspect_remote)
        self.refresh()

    @Property(str, notify=changed)
    def message(self):
        return self._message

    @Property(bool, notify=changed)
    def busy(self):
        return self._transaction.state() != QProcess.ProcessState.NotRunning

    def report(self, message):
        self._message = message
        self.changed.emit()

    @Slot()
    def refresh(self):
        if self._flatpak and self._inspection.state() == QProcess.ProcessState.NotRunning:
            self._inspection.start(self._flatpak, ["list", "--user", "--app", "--columns=application"])
        if self._flatpak and self._remote.state() == QProcess.ProcessState.NotRunning:
            self._remote.start(self._flatpak, ["remotes", "--user", "--columns=name,url"])

    def _inspect(self, code, _):
        self._installed_ready = code == 0
        self._installed = set(bytes(self._inspection.readAllStandardOutput()).decode().split()) if not code else set()
        self.changed.emit()

    def _inspect_remote(self, code, _):
        rows = [line.split() for line in bytes(self._remote.readAllStandardOutput()).decode().splitlines()]
        urls = {"https://dl.flathub.org/repo", "https://flathub.org/repo"}
        self._remote_ready = code == 0 and any(
            len(row) >= 2 and row[0] == "flathub" and row[1].rstrip("/") in urls for row in rows
        )
        self.changed.emit()

    @Property("QVariantList", notify=changed)
    def catalog(self):
        result = []
        shortcuts = [(item["id"], item["name"], item.get("group", "Custom shortcuts"), item["url"], "#344b78", "")
                     for item in self.config.entries("customShortcuts")]
        for key, label, group, url, color, package in (*SERVICES, *shortcuts):
            native = shutil.which(key) if package and key in ("vlc", "kodi", "retroarch") else None
            installed = package in self._installed
            art = PROJECT_DIR / "qml" / "assets" / "brands" / (key + ".png")
            result.append({
                "desktop_id": "jarvis:" + key, "name": label, "group": group, "url": url,
                "icon_source": "", "brandMark": art.as_uri() if art.is_file() else "", "color": color, "package": package,
                "available": bool(url and self._browser or installed or native),
                "installed": installed or bool(native),
                "managed": installed,
                "canInstall": bool(package and self._remote_ready and self._installed_ready and not installed and not native),
                "detail": ("Browser shortcut" if self._browser else "Compatible browser required") if url else
                          ("Installed" if installed or native else "Install from Flathub" if self._remote_ready else "Client unavailable"),
            })
        return result

    def entry(self, key):
        return next((entry for entry in self.catalog if entry["desktop_id"] == key), None)

    @Slot(str)
    def launch(self, key):
        entry = self.entry(key)
        if not entry or not entry["available"]:
            self.report("This app needs a compatible browser or installed client.")
            return
        if entry["url"]:
            profile = CONFIG_DIR / "browser" / key.removeprefix("jarvis:")
            try:
                profile.mkdir(parents=True, exist_ok=True, mode=0o700)
                profile.chmod(0o700)
            except OSError as error:
                self.report("Cannot open the app profile: " + str(error))
                return
            command = [self._browser, "--user-data-dir=" + str(profile), "--no-first-run",
                       "--start-fullscreen", "--app=" + entry["url"]]
        elif entry["managed"]:
            command = [self._flatpak, "run", entry["package"]]
        else:
            command = [shutil.which(key.removeprefix("jarvis:"))]
        if not self.launcher.launch_command(shlex.join(command), key):
            self.report("The application could not start.")
            return
        self.launched.emit(key)
        self.report("Opened " + entry["name"] + ". Sign-in and playback are handled by the app.")

    @Slot(str, str)
    def addShortcut(self, name, url):
        self._save_shortcut(name, url, "Custom shortcuts")

    @Slot(str, str)
    def addServer(self, name, url):
        self._save_shortcut(name, url, "Media server")

    def _save_shortcut(self, name, url, group):
        if not name.strip() or not web_address(url):
            self.report("Enter a name and an HTTP or HTTPS address without credentials.")
            return
        entries = self.config.entries("customShortcuts")
        self.config.save_entries("customShortcuts", entries + [
            {"id": uuid4().hex, "name": name.strip(), "url": url.strip(), "group": group}
        ])
        self.report("Shortcut saved.")

    @Slot(str)
    def removeShortcut(self, key):
        matches = [item for item in self.config.entries("customShortcuts") if "jarvis:" + item["id"] != key]
        self.config.save_entries("customShortcuts", matches)
        self.report("Shortcut removed.")

    @Slot(str, str)
    def manage(self, key, action):
        entry = self.entry(key)
        if not entry or not self._flatpak or self.busy:
            self.report("Package management is unavailable or already running.")
            return
        package = entry["package"]
        if action == "install" and entry["canInstall"]:
            args = ["install", "--user", "--noninteractive", "flathub", package]
        elif action in ("update", "uninstall") and entry["managed"]:
            args = [action, "--user", "--noninteractive", package]
        else:
            self.report("This action is unavailable for the selected application.")
            return
        self._transaction.start(self._flatpak, args)
        self.report(action.capitalize() + " in progress…")

    @Slot(str, str)
    def _launch_failed(self, key, message):
        if key.startswith("jarvis:"):
            self.report(message)

    def _finish(self, code, _):
        output = bytes(self._transaction.readAllStandardOutput()).decode(errors="replace").strip().splitlines()
        self.report("Package operation completed." if not code else "Package operation failed. " + (output[-1] if output else "Check Flatpak."))
        self.refresh()

    def _process_error(self, _):
        self.report("Could not start Flatpak: " + self._transaction.errorString())
