import io
import json
from pathlib import Path
from tempfile import TemporaryDirectory
from types import SimpleNamespace
import unittest
from unittest.mock import patch

from PySide6.QtCore import QCoreApplication

from backend import system_status
from backend.entertainment import web_address
from backend.media import scan_sources
from backend.weather import WeatherProvider


class WeatherTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.app = QCoreApplication.instance() or QCoreApplication([])

    def test_night_and_precipitation(self):
        fixture = {
            "current": {"temperature_2m": 4, "weather_code": 0, "is_day": 0},
            "daily": {
                "time": ["2026-01-01", "2026-01-02", "2026-01-03"],
                "weather_code": [61, 71, 85],
                "temperature_2m_max": [4, 3, 1],
                "temperature_2m_min": [1, 0, -1],
                "precipitation_probability_max": [15, 50, 80],
                "rain_sum": [1, 0, 2], "snowfall_sum": [0, 2, 1],
            },
        }
        weather = WeatherProvider()
        weather._lat, weather._lon = 1, 2
        with patch("backend.weather.urllib.request.urlopen", return_value=io.BytesIO(json.dumps(fixture).encode())) as request:
            self.assertTrue(weather._do_fetch())
            self.assertIn("is_day", request.call_args.args[0].full_url)
        self.assertEqual(weather.icon, "🌙")
        self.assertEqual([day["precipitation"] for day in json.loads(weather.forecastJson)], ["rain", "snow", "rain / snow"])


class Phase3Tests(unittest.TestCase):
    def test_telemetry(self):
        info = {"/proc/stat": "cpu 100 0 50 800 50 0 0 0 400 300",
                "/proc/meminfo": "MemTotal: 8388608 kB\nMemAvailable: 6291456 kB", "/proc/uptime": "3670 0"}
        with patch.object(system_status, "read", side_effect=lambda path: info.get(path, "")), patch.object(
            system_status.shutil, "disk_usage", return_value=SimpleNamespace(used=3 * 2**30, total=10 * 2**30)
        ):
            status = system_status.SystemStatus()
            self.assertIsNone(status.sample()["cpu"])
            info["/proc/stat"] = "cpu 125 0 50 870 55 0 0 0 900 600"
            final = status.sample()
        self.assertEqual((final["cpu"], final["ramUsed"], final["diskUsed"], final["uptime"]), (25, 2, 3, "1h 1m"))

    def test_mounted_collection_and_artwork(self):
        with TemporaryDirectory() as directory:
            mount = Path(directory)
            for item in ("Movie.mp4", "Movie.png", "Song.flac"):
                (mount / item).touch()
            (mount / "TV Shows").mkdir()
            (mount / "TV Shows" / "Episode.mkv").touch()
            entries, errors, truncated = scan_sources([directory, str(mount / "missing")])
        self.assertEqual({item["kind"] for item in entries}, {"Movies", "TV shows", "Music"})
        self.assertTrue(next(item for item in entries if item["name"] == "Movie")["artwork"].endswith("Movie.png"))
        self.assertEqual(len(errors), 1)
        self.assertFalse(truncated)

    def test_web_scheme_and_credential_validation(self):
        self.assertTrue(web_address("https://example.org"))
        for invalid in ("file:///etc/hosts", "javascript:alert(1)", "https://user:password@example.org",
                        "http://", "https://example.org/bad path"):
            self.assertFalse(web_address(invalid))


if __name__ == "__main__":
    unittest.main()
