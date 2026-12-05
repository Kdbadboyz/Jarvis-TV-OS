import os
import tempfile
import unittest
from hashlib import md5
from pathlib import Path
from unittest.mock import patch

from backend import config
from backend.media import probe_media, resume_position, scan_sources


class Phase35Tests(unittest.TestCase):
    def test_real_watch_later_position(self):
        with tempfile.TemporaryDirectory() as temp, patch.dict(
            os.environ, XDG_STATE_HOME=temp, XDG_CONFIG_HOME=temp
        ):
            bookmarked = Path(temp) / "Fixture.mp4"
            state = Path(temp) / "mpv" / "watch_later"
            state.mkdir(parents=True)
            self.assertEqual(resume_position(str(bookmarked)), 0)
            key = md5(os.fsencode(bookmarked), usedforsecurity=False).hexdigest().upper()
            record = state / key
            record.write_text("start=42.75\n")
            self.assertEqual(resume_position(str(bookmarked)), 42.75)
            record.write_text("start=nan\n")
            self.assertEqual(resume_position(str(bookmarked)), 0)
        self.assertNotIn("duration", probe_media("/file-does-not-exist.mp4"))

    def test_album_art(self):
        with tempfile.TemporaryDirectory() as temp:
            song = Path(temp) / "Fixture.flac"
            song.touch()
            song.with_name("cover.jpg").touch()
            items, errors, capped = scan_sources([temp])
            self.assertEqual(len(items), 1)
            self.assertTrue(items[0]["artwork"].endswith("cover.jpg"))
            self.assertFalse(errors or capped)

    def test_persistence_of_widget_order_and_wallpaper(self):
        with tempfile.TemporaryDirectory() as temp, patch.object(config, "CONFIG_DIR", Path(temp)), patch.object(
            config, "CONFIG_FILE", Path(temp) / "config.json"
        ):
            current = config.AppConfig()
            current.setThemeWallpaper("Pearl", "/tmp/pearl.webp")
            current.moveWidget("clock", -1)
            current.toggleWidget("gaming")
            current.lowPerformance = True
            loaded = config.AppConfig()
            self.assertEqual(loaded.themeWallpapers["Pearl"], "/tmp/pearl.webp")
            self.assertEqual(loaded.horizonOrder[0], "clock")
            self.assertIn("gaming", loaded.hiddenWidgets)
            self.assertTrue(loaded.lowPerformance)


if __name__ == "__main__":
    unittest.main()
