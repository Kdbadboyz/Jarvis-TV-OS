import json
import logging
import os
import tempfile
import sys
from pathlib import Path

from PySide6.QtCore import QObject, Signal, Slot, Property, QUrl, QSize
from PySide6.QtGui import QImageReader, QColor

log = logging.getLogger(__name__)

CONFIG_DIR = Path.home() / ".config" / "LauncherTV"
CONFIG_FILE = CONFIG_DIR / "config.json"
AUTOSTART_DIR = Path.home() / ".config" / "autostart"
AUTOSTART_FILE = AUTOSTART_DIR / "launchertv.desktop"
PROJECT_DIR = Path(__file__).resolve().parent.parent

DEFAULTS = {
    "scale": 1.0,
    "highlightColor": "#70CAFF",
    "homeLayout": "Hybrid",
    "themeName": "Aurora",
    "highContrast": False,
    "useCustomAccent": False,
    "customShortcuts": [],
    "mediaSources": [],
    "mediaHistory": [],
    "appHistory": [],
    "showSystemWidget": False,
    "showRecents": True,
    "reducedMotion": False,
    "temperatureUnit": "C",
    "clock24Hour": False,
    "mediaFolder": "",
    "favoriteIds": None,
    "gamingDevices": [],
    "rokuDevices": [],
    "autoAccentColor": False,
    "backgroundTint": 0.75,
    "backgroundImage": "",
    "backgroundFolder": "",
    "slideshowInterval": 60,
    "weatherLocation": "",
    "grabHomeKey": True,
    "launchCounts": {},
}


class AppConfig(QObject):
    configChanged = Signal()
    persistenceChanged = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._data = {**DEFAULTS, "launchCounts": {}, "gamingDevices": []}
        self._persistence_error = ""
        self._load()

    # ── persistence ──────────────────────────────────────────────

    def _load(self):
        try:
            with CONFIG_FILE.open(encoding="utf-8") as file:
                stored = json.load(file)
            if not isinstance(stored, dict):
                raise ValueError("Expected a settings object")
            for key, value in stored.items():
                default = DEFAULTS.get(key)
                if default is not None and not isinstance(
                    value, (int, float) if isinstance(default, float) else type(default)
                ):
                    continue
                self._data[key] = value
        except FileNotFoundError:
            pass
        except (OSError, ValueError) as exc:
            log.warning("Unable to load launcher settings: %s", exc)
            self._persistence_error = "Could not read saved settings. Defaults are in use."

    @Property(str, notify=persistenceChanged)
    def persistenceError(self):
        return self._persistence_error

    def _report_persistence(self, message):
        if message != self._persistence_error:
            self._persistence_error = message
            self.persistenceChanged.emit()

    def _save(self):
        temporary = None
        try:
            CONFIG_DIR.mkdir(parents=True, exist_ok=True)
            with tempfile.NamedTemporaryFile(mode="w", dir=CONFIG_DIR, encoding="utf-8", delete=False) as file:
                temporary = Path(file.name)
                json.dump(self._data, file, indent=2)
            temporary.replace(CONFIG_FILE)
            temporary = None
        except (OSError, ValueError) as exc:
            log.warning("Unable to save launcher settings: %s", exc)
            self._report_persistence("Could not save settings. Changes apply for this session.")
        else:
            self._report_persistence("")
        finally:
            if temporary:
                try:
                    temporary.unlink(missing_ok=True)
                except OSError:
                    log.debug("Unable to clean up temporary settings file %s", temporary)

    def _set(self, key, value):
        if self._data.get(key) != value:
            self._data[key] = value
            self._save()
            self.configChanged.emit()

    # ── QML properties (all share configChanged for simplicity) ──

    def _get_home_layout(self):
        value = self._data.get("homeLayout")
        return value if value in ("Hybrid", "Cinema", "Horizon") else "Hybrid"

    def _set_home_layout(self, value):
        if value in ("Hybrid", "Cinema", "Horizon"):
            self._set("homeLayout", value)

    homeLayout = Property(str, _get_home_layout, _set_home_layout, notify=configChanged)

    def _get_reduced_motion(self):
        return bool(self._data.get("reducedMotion", False))

    def _set_reduced_motion(self, value):
        self._set("reducedMotion", value)

    reducedMotion = Property(bool, _get_reduced_motion, _set_reduced_motion, notify=configChanged)

    @Property(str, notify=configChanged)
    def temperatureUnit(self):
        return "F" if self._data.get("temperatureUnit") == "F" else "C"

    @temperatureUnit.setter
    def temperatureUnit(self, value):
        if value in ("C", "F"):
            self._set("temperatureUnit", value)

    @Property(bool, notify=configChanged)
    def clock24Hour(self):
        return bool(self._data.get("clock24Hour"))

    @clock24Hour.setter
    def clock24Hour(self, value):
        self._set("clock24Hour", bool(value))

    @Property(str, notify=configChanged)
    def mediaFolder(self):
        return self._data.get("mediaFolder", "")

    @mediaFolder.setter
    def mediaFolder(self, value):
        self._set("mediaFolder", value)

    @Property(str, notify=configChanged)
    def themeName(self):
        return str(self._data.get("themeName", "Aurora"))

    @themeName.setter
    def themeName(self, value):
        self._set("themeName", value)

    @Property(bool, notify=configChanged)
    def highContrast(self):
        return bool(self._data.get("highContrast", False))

    @highContrast.setter
    def highContrast(self, value):
        self._set("highContrast", value)

    @Property(bool, notify=configChanged)
    def useCustomAccent(self):
        return bool(self._data.get("useCustomAccent", False))

    @useCustomAccent.setter
    def useCustomAccent(self, value):
        self._set("useCustomAccent", value)

    @Property(bool, notify=configChanged)
    def showSystemWidget(self):
        return bool(self._data.get("showSystemWidget", False))

    @showSystemWidget.setter
    def showSystemWidget(self, value):
        self._set("showSystemWidget", value)

    @Property(bool, notify=configChanged)
    def showRecents(self):
        return bool(self._data.get("showRecents", True))

    @showRecents.setter
    def showRecents(self, value):
        self._set("showRecents", value)

    def entries(self, key):
        return self._data.get(key, [])

    def save_entries(self, key, entries):
        self._set(key, entries)

    @Property(bool, notify=configChanged)
    def timedThemes(self):
        return bool(self._data.get("timedThemes", False))

    @timedThemes.setter
    def timedThemes(self, value):
        self._set("timedThemes", bool(value))

    @Property(bool, notify=configChanged)
    def interfaceSounds(self):
        return bool(self._data.get("interfaceSounds", False))

    @interfaceSounds.setter
    def interfaceSounds(self, value):
        self._set("interfaceSounds", bool(value))

    @Property(bool, notify=configChanged)
    def ambientEffects(self):
        return bool(self._data.get("ambientEffects", False))

    @ambientEffects.setter
    def ambientEffects(self, value):
        self._set("ambientEffects", bool(value))

    @Property(bool, notify=configChanged)
    def lowPerformance(self):
        return bool(self._data.get("lowPerformance", False))

    @lowPerformance.setter
    def lowPerformance(self, value):
        self._set("lowPerformance", bool(value))

    @Property("QVariantList", notify=configChanged)
    def horizonOrder(self):
        order = ["weather", "clock", "gaming", "media", "favorites", "system"]
        saved = self._data.get("horizonOrder", [])
        return list(dict.fromkeys([key for key in saved if key in order] + order))

    @Property("QVariantList", notify=configChanged)
    def hiddenWidgets(self):
        return self._data.get("hiddenWidgets", [] if self.showSystemWidget else ["system"])

    @Slot(str)
    def toggleWidget(self, key):
        if key not in self.horizonOrder:
            return
        hidden = list(self.hiddenWidgets)
        if key in hidden:
            hidden.remove(key)
        else:
            hidden.append(key)
        self._set("hiddenWidgets", hidden)

    @Slot(str, int)
    def moveWidget(self, key, step):
        order = self.horizonOrder
        if key not in order or step not in (-1, 1):
            return
        old = order.index(key)
        new = old + step
        if 0 <= new < len(order):
            order[old], order[new] = order[new], order[old]
            self._set("horizonOrder", order)

    @Property("QVariantMap", notify=configChanged)
    def themeWallpapers(self):
        return self._data.get("themeWallpapers", {})

    @Slot(str, str)
    def setThemeWallpaper(self, name, path):
        choices = dict(self.themeWallpapers)
        if path:
            choices[name] = path
        else:
            choices.pop(name, None)
        self._set("themeWallpapers", choices)

    def _get_scale(self):
        return float(self._data.get("scale", 1.0))

    def _set_scale(self, v):
        self._set("scale", round(max(0.5, min(2.0, v)), 2))

    scale = Property(float, _get_scale, _set_scale, notify=configChanged)

    def _get_highlight(self):
        return self._data.get("highlightColor", "#70CAFF")

    def _set_highlight(self, v):
        if QColor(v).isValid():
            if not self.autoAccentColor:
                self.useCustomAccent = True
            self._set("highlightColor", v)

    highlightColor = Property(str, _get_highlight, _set_highlight, notify=configChanged)

    def _get_auto_accent(self):
        return bool(self._data.get("autoAccentColor", False))

    def _set_auto_accent(self, v):
        self._set("autoAccentColor", bool(v))

    autoAccentColor = Property(bool, _get_auto_accent, _set_auto_accent, notify=configChanged)

    def _get_tint(self):
        return float(self._data.get("backgroundTint", 0.75))

    def _set_tint(self, v):
        self._set("backgroundTint", round(max(0.0, min(1.0, v)), 2))

    backgroundTint = Property(float, _get_tint, _set_tint, notify=configChanged)

    def _get_bg_image(self):
        return self._data.get("backgroundImage", "")

    def _set_bg_image(self, v):
        self._set("backgroundImage", v)

    backgroundImage = Property(str, _get_bg_image, _set_bg_image, notify=configChanged)

    def _get_bg_folder(self):
        return self._data.get("backgroundFolder", "")

    def _set_bg_folder(self, v):
        self._set("backgroundFolder", v)

    backgroundFolder = Property(str, _get_bg_folder, _set_bg_folder, notify=configChanged)

    def _get_interval(self):
        return int(self._data.get("slideshowInterval", 60))

    def _set_interval(self, v):
        self._set("slideshowInterval", max(10, min(300, int(v))))

    slideshowInterval = Property(int, _get_interval, _set_interval, notify=configChanged)

    def _get_weather_loc(self):
        return self._data.get("weatherLocation", "")

    def _set_weather_loc(self, v):
        self._set("weatherLocation", v)

    weatherLocation = Property(str, _get_weather_loc, _set_weather_loc, notify=configChanged)

    def _get_grab_home(self):
        return bool(self._data.get("grabHomeKey", True))

    def _set_grab_home(self, v):
        self._set("grabHomeKey", bool(v))

    grabHomeKey = Property(bool, _get_grab_home, _set_grab_home, notify=configChanged)

    def _get_autostart(self):
        return AUTOSTART_FILE.is_file()

    isAutostart = Property(bool, _get_autostart, notify=configChanged)

    # ── slots ────────────────────────────────────────────────────

    @Slot(bool, result=bool)
    def setAutostart(self, enabled):
        try:
            if enabled:
                AUTOSTART_DIR.mkdir(parents=True, exist_ok=True)
                main_py = PROJECT_DIR / "main.py"
                AUTOSTART_FILE.write_text(
                    "[Desktop Entry]\n"
                    "Type=Application\n"
                    "Name=LauncherTV\n"
                    "Comment=Android TV-style launcher for Linux\n"
                    f'Exec="{sys.executable}" "{main_py}"\n'
                    "Icon=preferences-desktop\n"
                    "Terminal=false\n"
                    "Categories=System;\n"
                    "StartupWMClass=LauncherTV\n"
                )
            else:
                AUTOSTART_FILE.unlink(missing_ok=True)
            self.configChanged.emit()
            return True
        except Exception:
            return False

    @Slot(str)
    def recordLaunch(self, desktop_id):
        if not desktop_id or desktop_id.startswith("__"):
            return
        counts = self._data.setdefault("launchCounts", {})
        counts[desktop_id] = counts.get(desktop_id, 0) + 1
        self._data["appHistory"] = ([desktop_id] + [key for key in self.entries("appHistory") if key != desktop_id])[:24]
        self._save()

    def top_launched(self, n=6):
        counts = self._data.get("launchCounts", {})
        return sorted(counts, key=lambda k: counts[k], reverse=True)[:n]

    def favorite_ids(self):
        ids = self._data.get("favoriteIds")
        return list(dict.fromkeys(key for key in ids if isinstance(key, str))) if isinstance(ids, list) else None

    def set_favorites(self, ids):
        self._set("favoriteIds", ids)

    def gaming_devices(self):
        return self._data.get("gamingDevices") or []

    def set_gaming_devices(self, devices):
        self._set("gamingDevices", devices)

    @Slot(result=list)
    def backgroundImages(self):
        folder = self._data.get("backgroundFolder", "")
        if not folder or not os.path.isdir(folder):
            return []
        exts = {".jpg", ".jpeg", ".png", ".webp", ".bmp"}
        try:
            return [
                QUrl.fromLocalFile(str(p)).toString()
                for p in sorted(Path(folder).iterdir())
                if p.is_file() and p.suffix.lower() in exts
            ]
        except OSError:
            return []

    def _extract_color(self, img_path):
        if not img_path or not os.path.isfile(img_path):
            return "#5EB8FF"
        reader = QImageReader(img_path)
        reader.setScaledSize(QSize(50, 50))
        scaled = reader.read()
        if scaled.isNull():
            return "#5EB8FF"
        r_total = g_total = b_total = 0
        count = 0
        for y in range(scaled.height()):
            for x in range(scaled.width()):
                c = scaled.pixelColor(x, y)
                r_total += c.red()
                g_total += c.green()
                b_total += c.blue()
                count += 1
        if count == 0:
            return "#5EB8FF"
        avg = QColor(r_total // count, g_total // count, b_total // count)
        h = avg.hsvHueF()
        s = min(1.0, max(0.45, avg.hsvSaturationF() * 2.0))
        v = min(1.0, max(0.65, avg.valueF() * 1.5))
        result = QColor.fromHsvF(h if h >= 0 else 0.0, s, v)
        return result.name()

    @Slot(result=str)
    def averageBackgroundColor(self):
        img_path = self._data.get("backgroundImage", "")
        if not img_path or not os.path.isfile(img_path):
            folder = self._data.get("backgroundFolder", "")
            if folder and os.path.isdir(folder):
                exts = {".jpg", ".jpeg", ".png", ".webp", ".bmp"}
                for p in sorted(Path(folder).iterdir()):
                    if p.is_file() and p.suffix.lower() in exts:
                        img_path = str(p)
                        break
        return self._extract_color(img_path)

    @Slot(str, result=str)
    def colorFromImage(self, src):
        path = src
        if path.startswith("file://"):
            path = QUrl(path).toLocalFile()
        return self._extract_color(path)
