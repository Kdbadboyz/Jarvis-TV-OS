import shlex
from pathlib import Path

from PySide6.QtCore import QObject, Property, Signal, Slot

from .models import CATEGORY_PRIORITY, _categorize


class Library(QObject):
    favoritesChanged = Signal()
    videosChanged = Signal()

    def __init__(self, apps, config, launcher, entertainment):
        super().__init__()
        self._apps = dict(apps)
        self.entertainment = entertainment
        entertainment.changed.connect(self.favoritesChanged)
        self._config = config
        self._launcher = launcher
        self._groups = {}
        self._videos = []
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
        if self._source != self._config.mediaFolder:
            self.refreshVideos()

    @Property("QVariantList", notify=videosChanged)
    def videos(self):
        return self._videos

    @Property(str, notify=videosChanged)
    def mediaMessage(self):
        return self._media_message

    @Slot()
    def refreshVideos(self):
        self._source = self._config.mediaFolder
        self._videos = []
        self._media_message = "Choose a local folder to see your videos here."
        if self._source:
            try:
                folder = Path(self._source).expanduser()
                files = sorted(folder.iterdir(), key=lambda item: item.name.casefold())
                video_types = {".mp4", ".mkv", ".mov", ".avi", ".webm", ".m4v"}
                for item in files:
                    if not item.is_file() or item.suffix.lower() not in video_types:
                        continue
                    art = next((cover for ext in (".jpg", ".png", ".webp")
                                if (cover := item.with_suffix(ext)).is_file()), None)
                    self._videos.append({"name": item.stem, "path": str(item.resolve()),
                                         "artwork": art.resolve().as_uri() if art else ""})
                self._media_message = "" if self._videos else "This folder has no supported video files."
            except OSError:
                self._media_message = "The selected folder could not be read."
        self.videosChanged.emit()

    @Slot(str)
    def playVideo(self, path):
        if any(video["path"] == path for video in self._videos):
            self._launcher.launch("xdg-open " + shlex.quote(path), "__media")

    @Slot(str)
    def launch(self, key):
        app = self._apps.get(key)
        if key.startswith("jarvis:"):
            self.entertainment.launch(key)
        elif app:
            self._launcher.launch(app["exec_cmd"], key, app.get("wm_class", ""))
