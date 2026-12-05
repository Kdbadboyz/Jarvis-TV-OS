from PySide6.QtCore import QObject, Property, Signal, Slot

from .models import CATEGORY_PRIORITY, _categorize, get_most_used_apps


class Library(QObject):
    favoritesChanged = Signal()

    def __init__(self, apps, config, launcher):
        super().__init__()
        self._apps = apps
        self._config = config
        self._launcher = launcher
        self._groups = {}
        for app in sorted(apps.values(), key=lambda item: item["name"].casefold()):
            self._groups.setdefault(_categorize(app["categories"]), []).append(app)
        launcher.launched.connect(lambda _: self.favoritesChanged.emit())

    @Property("QVariantList", constant=True)
    def groups(self):
        names = [name for name in CATEGORY_PRIORITY if name in self._groups]
        names.extend(sorted(self._groups.keys() - set(names)))
        return [{"title": name, "apps": self._groups[name]} for name in names]

    @Property("QVariantList", constant=True)
    def media(self):
        return self._groups.get("Media", [])

    @Property("QVariantList", notify=favoritesChanged)
    def favorites(self):
        ids = self._config.favorite_ids()
        if ids is None:
            return get_most_used_apps(self._apps, self._config)
        return [self._apps[key] for key in ids if key in self._apps]

    @Slot(str)
    def toggleFavorite(self, key):
        if key not in self._apps:
            return
        ids = [app["desktop_id"] for app in self.favorites]
        if key in ids:
            ids.remove(key)
        else:
            ids.append(key)
        self._config.set_favorites(ids)
        self.favoritesChanged.emit()

    @Slot(str)
    def launch(self, key):
        app = self._apps.get(key)
        if app:
            self._launcher.launch(app["exec_cmd"], key, app.get("wm_class", ""))
