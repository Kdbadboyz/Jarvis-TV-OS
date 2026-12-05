"""X11 Menu key listener and optional suppression of its default action."""

import logging
import subprocess

from PySide6.QtCore import QObject, QProcess

log = logging.getLogger(__name__)


class HomeKeyListener(QObject):
    def __init__(self, callback, parent=None):
        super().__init__(parent)
        self._callback = callback
        self._keycodes = set()
        self._original_mapping = []
        self._raw_release = False
        self._pending = b""
        self._stopping = False

        self._process = QProcess(self)
        self._process.setProgram("xinput")
        self._process.setArguments(["test-xi2", "--root"])
        self._process.readyReadStandardOutput.connect(self._read_events)
        self._process.errorOccurred.connect(self._process_error)
        self._process.finished.connect(self._process_finished)

    def start(self, override):
        self.set_override(override)
        self._process.start()

    def set_override(self, enabled):
        if self._stopping:
            return
        if self._original_mapping and not enabled:
            if self._xmodmap(*self._original_mapping) is not None:
                self._original_mapping = []
        if self._original_mapping:
            return

        keymap = self._xmodmap("-pke")
        if keymap is None:
            return
        menu_rows = []
        for line in keymap.splitlines():
            binding, _, symbols = line.partition("=")
            if "Menu" in symbols.split():
                menu_rows.append((int(binding.split()[1]), line))

        self._keycodes = {code for code, _ in menu_rows}
        if not self._keycodes:
            log.warning("No Menu key is mapped on the active X11 keyboard")
        elif enabled:
            original = [arg for _, line in menu_rows for arg in ("-e", line)]
            override = [
                arg for code, _ in menu_rows
                for arg in ("-e", f"keycode {code} = NoSymbol")
            ]
            if self._xmodmap(*override) is not None:
                self._original_mapping = original
            else:
                self._xmodmap(*original)

    def stop(self):
        self._stopping = True
        if self._process.state() != QProcess.ProcessState.NotRunning:
            self._process.kill()
            self._process.waitForFinished(1000)
        if self._original_mapping and self._xmodmap(*self._original_mapping) is not None:
            self._original_mapping = []

    @staticmethod
    def _xmodmap(*args):
        try:
            return subprocess.run(
                ["xmodmap", *args], capture_output=True, text=True, check=True, timeout=3
            ).stdout
        except (OSError, subprocess.SubprocessError) as exc:
            log.warning("Unable to read or change the X11 Menu key mapping: %s",
                        getattr(exc, "stderr", None) or exc)
            return None

    def _read_events(self):
        data = self._pending + bytes(self._process.readAllStandardOutput())
        *lines, self._pending = data.split(b"\n")
        for line in lines:
            line = line.strip()
            if line.startswith(b"EVENT"):
                self._raw_release = b"(RawKeyRelease)" in line
            elif self._raw_release and line.startswith(b"detail:"):
                self._raw_release = False
                if line[7:].strip().isdigit() and int(line[7:]) in self._keycodes:
                    self._callback()

    def _process_error(self, error):
        if not self._stopping and error == QProcess.ProcessError.FailedToStart:
            log.warning("Could not start the X11 keyboard listener (xinput): %s",
                        self._process.errorString())
            self.stop()

    def _process_finished(self, exit_code, _exit_status):
        if not self._stopping:
            detail = bytes(self._process.readAllStandardError()).decode(errors="replace").strip()
            log.warning("X11 keyboard listener (xinput) exited with status %s: %s",
                        exit_code, detail or "no diagnostic output")
            self.stop()
