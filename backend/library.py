import shlex
import shutil
import threading
from pathlib import Path

from PySide6.QtCore import QObject, Property, Signal, Slot

from .media import probe_media, resume_position, scan_sources
from .models import CATEGORY_PRIORITY, _categorize


class Library(QObject):
    favoritesChanged = Signal()
    videosChanged = Signal()
    metadataChanged = Signal()
    metadataFinished = Signal(str, dict)
    scanFinished = Signal(int, list, list, bool)

    def __init__(self, apps, config, launcher, entertainment):
        super().__init__()
        self._apps = dict(apps)
        self.entertainment = entertainment
        entertainment.changed.connect(self.favoritesChanged)
        self._config = config
        self._launcher = launcher
        self._groups = {}
        self._videos = []
        self._metadata = {}
        self._detail_path = ""
        self.metadataFinished.connect(self._apply_metadata)
        self._generation = 0
        self._scan_running = False
        self.scanFinished.connect(self._apply_scan)
        self._source = None
        self._media_message = ""
        self.refreshVideos()
        config.configChanged.connect(self._update_source)
        for app in sorted(apps.values(), key=lambda item: item["name"].casefold()):
            entry = dict(app)
            entry["name"] = {
                "gimp": "GIMP", "chromium": "Chromium", "designer-qt5": "Qt Designer",
                "assistant-qt5": "Qt Assistant", "display-im7.q16": "ImageMagick",
            }.get(app["desktop_id"], app["name"].partition(" (")[0])
            self._groups.setdefault(_categorize(app["categories"]), []).append(entry)
            self._apps[entry["desktop_id"]] = entry
        launcher.launched.connect(lambda _: self.favoritesChanged.emit())

    @Property("QVariantList", constant=True)
    def groups(self):
        names = [name for name in CATEGORY_PRIORITY if name in self._groups]
        names.extend(sorted(self._groups.keys() - set(names)))
        return [{"title": name, "apps": self._groups[name]} for name in names]

    @Property("QVariantList", constant=True)
    def media(self):
        return self._groups.get("Media", [])

    def _get_apps(self, keys):
        result = []
        for key in keys:
            item = self._apps.get(key) or self.entertainment.entry(key)
            if item:
                result.append(item)
        return result

    @Property("QVariantList", notify=favoritesChanged)
    def recents(self):
        return self._get_apps(self._config.entries("appHistory")[:8])

    @Property("QVariantList", notify=favoritesChanged)
    def favorites(self):
        ids = self._config.favorite_ids()
        if ids is None:
            return []
        return self._get_apps(ids)

    @Slot(str)
    def toggleFavorite(self, key):
        if key not in self._apps and not self.entertainment.entry(key):
            return
        ids = [app["desktop_id"] for app in self.favorites]
        if key in ids:
            ids.remove(key)
        else:
            ids.append(key)
        self._config.set_favorites(ids)
        self.favoritesChanged.emit()

    @Slot(str, int)
    def moveFavorite(self, key, direction):
        ids = [app["desktop_id"] for app in self.favorites]
        if key not in ids or direction not in (-1, 1):
            return
        source = ids.index(key)
        target = source + direction
        if 0 <= target < len(ids):
            ids[source], ids[target] = ids[target], ids[source]
            self._config.set_favorites(ids)
            self.favoritesChanged.emit()

    def _update_source(self):
        if self._source != self.sources:
            self.refreshVideos()

    @Property("QVariantList", notify=videosChanged)
    def sources(self):
        existing = self._config.mediaFolder
        return list(dict.fromkeys(([existing] if existing else []) + self._config.entries("mediaSources")))

    @Slot(str)
    def addSource(self, path):
        folder = Path(path).expanduser()
        if not path.strip() or not folder.is_absolute():
            return
        value = str(folder)
        if value not in self.sources:
            self._config.save_entries("mediaSources", self._config.entries("mediaSources") + [value])

    @Slot(str)
    def removeSource(self, path):
        if self._config.mediaFolder == path:
            self._config.mediaFolder = ""
        self._config.save_entries("mediaSources", [item for item in self._config.entries("mediaSources") if item != path])

    @Property("QVariantList", notify=videosChanged)
    def videos(self):
        return self._videos

    @Property("QVariantList", notify=videosChanged)
    def recentlyOpened(self):
        by_path = {entry["path"]: entry for entry in self._videos}
        return [dict(by_path[path], resume=resume_position(path) if self.resumeSupported else 0)
                for path in self._config.entries("mediaHistory") if path in by_path]

    @Property(str, notify=videosChanged)
    def mediaMessage(self):
        return self._media_message

    @Property(bool, notify=videosChanged)
    def scanning(self):
        return self._scan_running

    @Property(bool, constant=True)
    def resumeSupported(self):
        return bool(shutil.which("mpv"))

    @Slot()
    def refreshVideos(self):
        sources = self.sources
        if self._scan_running and sources == self._source:
            return
        self._source = sources
        self._generation += 1
        generation = self._generation
        if not self._source:
            self._apply_scan(generation, [], [], False)
            return

        self._scan_running = True
        self._media_message = "Indexing media folders…"
        self.videosChanged.emit()

        def worker():
            entries, errors, truncated = scan_sources(sources)
            self.scanFinished.emit(generation, entries, errors, truncated)

        threading.Thread(target=worker, daemon=True).start()

    def _apply_scan(self, generation, entries, errors, truncated):
        if generation != self._generation:
            return
        self._scan_running = False
        self._videos = entries
        if errors:
            self._media_message = f"{len(set(errors))} path(s) could not be read. Check that the storage is mounted."
        elif truncated:
            self._media_message = "Showing the first 600 indexed items."
        elif self.sources:
            self._media_message = "" if entries else "No supported media files in these folders."
        else:
            self._media_message = "Add a folder from local, USB or mounted network storage."
        self.videosChanged.emit()

    @Property("QVariantMap", notify=metadataChanged)
    def metadata(self):
        return self._metadata

    @Slot(str)
    def loadMetadata(self, path):
        self._detail_path = path
        self._metadata = {}
        self.metadataChanged.emit()
        if not any(item["path"] == path for item in self._videos):
            return

        def worker():
            self.metadataFinished.emit(path, probe_media(path))

        threading.Thread(target=worker, daemon=True).start()

    def _apply_metadata(self, path, values):
        if path == self._detail_path:
            self._metadata = values
            self.metadataChanged.emit()

    @Slot()
    def refreshPlayback(self):
        self.videosChanged.emit()

    @Slot(str)
    def playVideo(self, path):
        if not any(video["path"] == path for video in self._videos):
            return
        player = shutil.which("mpv")
        opener = shutil.which("xdg-open")
        if not player and not opener:
            self._media_message = "Install mpv or configure a desktop media player."
            self.videosChanged.emit()
            return
        args = [player, "--fullscreen", "--save-position-on-quit", "--", path] if player else [opener, path]
        if self._launcher.launch_command(shlex.join(args), "__media"):
            history = self._config.entries("mediaHistory")
            self._config.save_entries("mediaHistory", ([path] + [item for item in history if item != path])[:24])
        else:
            self._media_message = "Could not start the media player."
        self.videosChanged.emit()

    @Slot(str)
    def launch(self, key):
        app = self._apps.get(key)
        if key.startswith("jarvis:"):
            self.entertainment.launch(key)
        elif app:
            self._launcher.launch(app["exec_cmd"], key, app.get("wm_class", ""))
