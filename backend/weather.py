import json
import threading
import urllib.parse
import urllib.request
from datetime import date

from PySide6.QtCore import QObject, Signal, Slot, Property, QTimer

_DAY_ABBR = ("Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun")

WMO_ICONS = {
    0: "☀️", 1: "🌤️", 2: "⛅", 3: "☁️",
    45: "🌫️", 48: "🌫️",
    51: "🌦️", 53: "🌦️", 55: "🌦️",
    56: "🌨️", 57: "🌨️",
    61: "🌧️", 63: "🌧️", 65: "🌧️",
    66: "🌨️", 67: "🌨️",
    71: "❄️", 73: "❄️", 75: "❄️", 77: "❄️",
    80: "🌧️", 81: "🌧️", 82: "🌧️",
    85: "❄️", 86: "❄️",
    95: "⛈️", 96: "⛈️", 99: "⛈️",
}

WMO_DESCRIPTIONS = {
    0: "Clear sky", 1: "Mainly clear", 2: "Partly cloudy", 3: "Overcast",
    45: "Fog", 48: "Rime fog",
    51: "Light drizzle", 53: "Moderate drizzle", 55: "Dense drizzle",
    56: "Freezing drizzle", 57: "Heavy freezing drizzle",
    61: "Light rain", 63: "Moderate rain", 65: "Heavy rain",
    66: "Freezing rain", 67: "Heavy freezing rain",
    71: "Light snow", 73: "Moderate snow", 75: "Heavy snow", 77: "Snow grains",
    80: "Light showers", 81: "Moderate showers", 82: "Heavy showers",
    85: "Light snow showers", 86: "Heavy snow showers",
    95: "Thunderstorm", 96: "Thunderstorm with hail", 99: "Heavy hail storm",
}

MAX_RETRIES = 3
RETRY_DELAY = 300
REFRESH_INTERVAL_MS = 3_600_000


def _detect_location():
    """City name + coordinates from IP geolocation."""
    try:
        req = urllib.request.Request(
            "https://ipinfo.io/json",
            headers={"User-Agent": "LauncherTV/1.0"},
        )
        with urllib.request.urlopen(req, timeout=8) as resp:
            data = json.loads(resp.read())
        city = data.get("city", "")
        loc = data.get("loc", "")
        if loc and "," in loc:
            lat, lon = loc.split(",", 1)
            return city, float(lat), float(lon)
    except Exception:
        pass
    return "", None, None


def _geocode_city(city_name):
    """Resolve a city name to coordinates via Open-Meteo geocoding."""
    try:
        encoded = urllib.parse.quote(city_name)
        url = (
            f"https://geocoding-api.open-meteo.com/v1/search"
            f"?name={encoded}&count=1&language=en"
        )
        req = urllib.request.Request(url, headers={"User-Agent": "LauncherTV/1.0"})
        with urllib.request.urlopen(req, timeout=8) as resp:
            data = json.loads(resp.read())
        results = data.get("results", [])
        if results:
            r = results[0]
            return r.get("name", city_name), r["latitude"], r["longitude"]
    except Exception:
        pass
    return city_name, None, None


class WeatherProvider(QObject):
    weatherChanged = Signal()
    _fetchFinished = Signal(int, object)

    def __init__(self, location="", parent=None):
        super().__init__(parent)
        self._temp = "--°C"
        self._feels = "--°C"
        self._condition = "Loading…"
        self._icon = "☁️"
        self._requested_location = location.strip()
        self._location = self._requested_location
        self._revision = 0
        self._running = False
        self._attempts = 0
        self._status = "Updating weather…"
        self._fetchFinished.connect(self._finish_fetch)
        self._retry = QTimer(self)
        self._retry.setSingleShot(True)
        self._retry.setInterval(RETRY_DELAY * 1000)
        self._retry.timeout.connect(self._start_fetch)
        self._lat = None
        self._lon = None
        self._forecast_json = "[]"

        self._timer = QTimer(self)
        self._timer.timeout.connect(self.refresh)
        self._timer.start(REFRESH_INTERVAL_MS)

        QTimer.singleShot(500, self.refresh)

    def _g_temp(self):
        return self._temp

    temperature = Property(str, _g_temp, notify=weatherChanged)

    def _g_feels(self):
        return self._feels

    feelsLike = Property(str, _g_feels, notify=weatherChanged)

    def _g_cond(self):
        return self._condition

    condition = Property(str, _g_cond, notify=weatherChanged)

    def _g_icon(self):
        return self._icon

    icon = Property(str, _g_icon, notify=weatherChanged)

    def _g_loc(self):
        return self._location

    location = Property(str, _g_loc, notify=weatherChanged)

    def _g_forecast(self):
        return self._forecast_json

    forecastJson = Property(str, _g_forecast, notify=weatherChanged)

    @Property(str, notify=weatherChanged)
    def status(self):
        return self._status

    @staticmethod
    def _build_forecast(daily: dict) -> list[dict]:
        times = daily.get("time") or []
        codes = daily.get("weather_code") or []
        tmax = daily.get("temperature_2m_max") or []
        tmin = daily.get("temperature_2m_min") or []
        chance = daily.get("precipitation_probability_max") or []

        def amount(key, index):
            values = daily.get(key) or []
            return (values[index] or 0) if index < len(values) else 0
        out: list[dict] = []
        n = min(5, len(times), len(codes), len(tmax), len(tmin))
        for i in range(n):
            try:
                d = date.fromisoformat(times[i])
                abbr = _DAY_ABBR[d.weekday()]
            except (ValueError, TypeError):
                abbr = "—"
            code = codes[i] if i < len(codes) else -1
            probability = chance[i] if i < len(chance) else None
            rain = amount("rain_sum", i) + amount("showers_sum", i)
            snow = amount("snowfall_sum", i)
            if snow > 0 and rain > 0:
                precipitation = "rain / snow"
            elif snow > 0 or code in (71, 73, 75, 77, 85, 86):
                precipitation = "snow"
            elif code in (56, 57, 66, 67):
                precipitation = "freezing precip."
            elif rain > 0 or code in (51, 53, 55, 61, 63, 65, 80, 81, 82):
                precipitation = "rain"
            else:
                precipitation = "precip."
            try:
                mx = int(round(float(tmax[i])))
                mn = int(round(float(tmin[i])))
            except (TypeError, ValueError):
                mx, mn = None, None
            out.append(
                {
                    "abbr": abbr,
                    "min": mn,
                    "max": mx,
                    "chance": int(probability) if probability is not None else None,
                    "precipitation": precipitation,
                    "icon": WMO_ICONS.get(code, "☁️"),
                }
            )
        return out

    @Slot()
    def refresh(self):
        if self._running:
            return
        self._retry.stop()
        self._attempts = 0
        self._start_fetch()

    @Slot(str)
    def setLocation(self, loc):
        loc = loc.strip()
        if loc == self._requested_location:
            return
        self._requested_location = self._location = loc
        self._revision += 1
        self._attempts = 0
        self._lat = self._lon = None
        self._temp = self._feels = "--°C"
        self._condition = "Loading…"
        self._icon = "☁️"
        self._forecast_json = "[]"
        self._status = "Updating weather…"
        self._retry.stop()
        self.weatherChanged.emit()
        if not self._running:
            self._start_fetch()

    def _start_fetch(self):
        self._running = True
        self._attempts += 1
        revision = self._revision
        location = self._requested_location
        lat, lon = self._lat, self._lon
        cached_name = self._location
        self._status = "Updating weather…"
        self.weatherChanged.emit()

        def worker():
            self._fetchFinished.emit(revision, self._read_forecast(location, lat, lon, cached_name))

        threading.Thread(target=worker, daemon=True).start()

    @Slot(int, object)
    def _finish_fetch(self, revision, result):
        self._running = False
        if revision != self._revision:
            self._start_fetch()
            return
        if result is not None:
            self._publish(result)
            return
        if self._temp == "--°C":
            self._condition = "Unavailable"
            self._status = "Could not fetch weather. Check the location or connection."
        else:
            self._status = "Refresh failed · showing last update"
        self.weatherChanged.emit()
        if self._attempts < MAX_RETRIES:
            self._retry.start()

    def _publish(self, result):
        self._lat, self._lon, location, current, forecast = result
        self._location = location or self._requested_location
        temp = current.get("temperature_2m")
        feels = current.get("apparent_temperature")
        code = current.get("weather_code", -1)
        self._temp = f"{temp:.0f}°C" if isinstance(temp, (int, float)) else "--°C"
        self._feels = f"{feels:.0f}°C" if isinstance(feels, (int, float)) else "--°C"
        self._condition = WMO_DESCRIPTIONS.get(code, "Unknown")
        self._icon = "🌙" if current.get("is_day") == 0 and code in (0, 1) else WMO_ICONS.get(code, "☁️")
        self._forecast_json = json.dumps(forecast)
        self._status = ""
        self.weatherChanged.emit()

    def _do_fetch(self):
        """Fetch synchronously for diagnostics."""
        result = self._read_forecast(self._requested_location, self._lat, self._lon, self._location)
        if result is None:
            return False
        self._publish(result)
        return True

    def _read_forecast(self, location, lat, lon, cached_name):
        name = cached_name
        try:
            if lat is None or lon is None:
                name, lat, lon = _geocode_city(location) if location else _detect_location()
            if lat is None or lon is None:
                return None

            url = (
                f"https://api.open-meteo.com/v1/forecast"
                f"?latitude={lat}&longitude={lon}"
                f"&current=temperature_2m,apparent_temperature,weather_code,is_day"
                f"&daily=weather_code,temperature_2m_max,temperature_2m_min,"
                f"precipitation_probability_max,rain_sum,showers_sum,snowfall_sum"
                f"&forecast_days=5&timezone=auto"
            )
            req = urllib.request.Request(url, headers={"User-Agent": "LauncherTV/1.0"})
            with urllib.request.urlopen(req, timeout=10) as resp:
                data = json.loads(resp.read())
            return lat, lon, name, data["current"], self._build_forecast(data.get("daily") or {})
        except (OSError, KeyError, ValueError, TypeError):
            return None
