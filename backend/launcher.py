import shlex
import subprocess
import threading
import time

from PySide6.QtCore import QObject, Signal, Slot, Property

from . import x11


class AppLauncher(QObject):
    launched = Signal(str)
    launchFailed = Signal(str, str)
    settingsRequested = Signal()
    loadingChanged = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._loading_id = ""

    def _get_loading_id(self):
        return self._loading_id

    def _set_loading_id(self, val):
        if self._loading_id != val:
            self._loading_id = val
            self.loadingChanged.emit()

    loadingId = Property(str, _get_loading_id, _set_loading_id, notify=loadingChanged)

    @Slot()
    def clearLoading(self):
        self._set_loading_id("")

    @Slot(str, str, str)
    def launch(self, exec_cmd: str, desktop_id: str = "", wm_class: str = ""):
        self.launch_command(exec_cmd, desktop_id, wm_class)

    def launch_command(self, exec_cmd, desktop_id="", wm_class=""):
        if exec_cmd == "__settings__":
            self.settingsRequested.emit()
            return True

        self._set_loading_id(desktop_id)

        if wm_class:
            existing = x11.find_window_by_class(wm_class)
            if existing:
                self._fullscreen_window(existing)
                x11.activate_window(existing)
                self._set_loading_id("")
                self.launched.emit(desktop_id)
                return True

        try:
            parts = shlex.split(exec_cmd)
        except ValueError:
            parts = exec_cmd.split()

        windows_before = x11.get_all_window_ids()

        try:
            proc = subprocess.Popen(
                parts,
                start_new_session=True,
                stdin=subprocess.DEVNULL,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            self.launched.emit(desktop_id)
            threading.Thread(target=self._wait_for_exit, args=(proc, desktop_id), daemon=True).start()

            self.fullscreen_process(proc.pid, windows_before)
            return True
        except (OSError, ValueError, IndexError):
            self._set_loading_id("")
            return False

    def _wait_for_exit(self, process, desktop_id):
        code = process.wait()
        if code > 0:
            self.launchFailed.emit(desktop_id, f"App exited with status {code}. Check the installed client or browser.")

    def fullscreen_process(self, pid, windows_before):
        threading.Thread(
            target=self._make_fullscreen,
            args=(pid, windows_before),
            daemon=True,
        ).start()

    @staticmethod
    def _fullscreen_window(wid):
        x11.remove_decorations(wid)
        x11.set_fullscreen(wid)

    def _make_fullscreen(self, pid, windows_before):
        """Wait for the launched app's window(s) and make them fullscreen."""
        applied = set()

        for attempt in range(120):
            time.sleep(0.1)

            candidates = set(x11.find_windows_by_pid(pid))

            if not candidates and attempt > 20:
                current = x11.get_all_window_ids()
                candidates = current - windows_before

            new = candidates - applied
            for wid in new:
                name = x11.window_name(wid)
                if "LauncherTV" in name:
                    continue
                time.sleep(0.15)
                self._fullscreen_window(wid)
                applied.add(wid)

            if applied:
                time.sleep(1.0)
                extra = set(x11.find_windows_by_pid(pid)) - applied
                for wid in extra:
                    name = x11.window_name(wid)
                    if "LauncherTV" not in name:
                        self._fullscreen_window(wid)
                return
