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

    def __init__(self, parent=None, *, x11_enabled=True):
        super().__init__(parent)
        self._loading_id = ""
        self._x11_enabled = x11_enabled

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

        if wm_class and self._x11_enabled:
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

        windows_before = x11.get_all_window_ids() if self._x11_enabled else set()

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

            self.fullscreen_process(proc.pid, windows_before, wm_class)
            return True
        except (OSError, ValueError, IndexError) as exc:
            self._set_loading_id("")
            self.launchFailed.emit(desktop_id, f"Could not start the app: {exc}")
            return False

    def _wait_for_exit(self, process, desktop_id):
        code = process.wait()
        if code > 0:
            self.launchFailed.emit(desktop_id, f"App exited with status {code}. Check the installed client or browser.")

    def fullscreen_process(self, pid, windows_before, wm_class=""):
        if not self._x11_enabled:
            return
        threading.Thread(
            target=self._make_fullscreen,
            args=(pid, windows_before, wm_class),
            daemon=True,
        ).start()

    @staticmethod
    def _fullscreen_window(wid):
        x11.remove_decorations(wid)
        x11.set_fullscreen(wid)

    def _make_fullscreen(self, pid, windows_before, wm_class=""):
        """Only change new windows attributable to the launched application."""
        deadline = time.monotonic() + 12
        applied = set()
        while time.monotonic() < deadline:
            time.sleep(0.2)
            new = x11.get_all_window_ids() - windows_before - applied
            for wid in x11.match_launch_windows(pid, new, wm_class):
                if "LauncherTV" in x11.window_name(wid):
                    continue
                self._fullscreen_window(wid)
                applied.add(wid)
                # Permit a main window to follow an initial splash.
                deadline = min(deadline, time.monotonic() + 1.5)
