"""Optional event-driven navigation from Linux joystick devices."""
import errno
import logging
import os
from pathlib import Path
import struct

from PySide6.QtCore import QFileSystemWatcher, QObject, QSocketNotifier, Qt, Signal

log = logging.getLogger(__name__)

_EVENT = struct.Struct("=IhBB")
_BUTTONS = {304: Qt.Key.Key_Return, 305: Qt.Key.Key_Escape, 316: Qt.Key.Key_Home}
_AXES = {
    0: (Qt.Key.Key_Left, Qt.Key.Key_Right),
    1: (Qt.Key.Key_Up, Qt.Key.Key_Down),
    16: (Qt.Key.Key_Left, Qt.Key.Key_Right),
    17: (Qt.Key.Key_Up, Qt.Key.Key_Down),
}


class GamepadMapping:
    def __init__(self, buttons, axes):
        self.buttons = buttons
        self.axes = axes
        self.held = {}

    def key_for(self, event_type, number, value):
        if event_type == 1 and value == 1 and number < len(self.buttons):
            return _BUTTONS.get(self.buttons[number])
        if event_type != 2 or number >= len(self.axes):
            return None
        directions = _AXES.get(self.axes[number])
        if directions is None:
            return None
        previous = self.held.get(number, 0)
        if value <= -20000:
            direction = -1
        elif value >= 20000:
            direction = 1
        elif abs(value) < 12000:
            direction = 0
        else:
            direction = previous
        self.held[number] = direction
        if direction and direction != previous:
            return directions[direction > 0]
        return None


class Gamepad(QObject):
    keyPressed = Signal(int)

    def __init__(self, parent=None):
        super().__init__(parent)
        self._devices = {}
        self._watcher = QFileSystemWatcher(self)
        self._watcher.directoryChanged.connect(self.refresh)
        if Path("/dev/input").is_dir():
            self._watcher.addPath("/dev/input")
        elif Path("/dev").is_dir():
            self._watcher.addPath("/dev")
        self.refresh()

    def refresh(self, _directory=None):
        if Path("/dev/input").is_dir() and "/dev/input" not in self._watcher.directories():
            self._watcher.addPath("/dev/input")
        paths = set(Path("/dev/input").glob("js[0-9]*"))
        for path in self._devices.keys() - paths:
            self._close(path)
        for path in paths - self._devices.keys():
            self._open(path)

    def _open(self, path):
        import fcntl

        fd = None
        try:
            fd = os.open(path, os.O_RDONLY | os.O_NONBLOCK | os.O_CLOEXEC)
            buttons = bytearray(1024)
            axes = bytearray(64)
            fcntl.ioctl(fd, 0x84006A34, buttons)  # JSIOCGBTNMAP
            fcntl.ioctl(fd, 0x80406A32, axes)  # JSIOCGAXMAP
            mapping = GamepadMapping(struct.unpack("=512H", buttons), axes)
            notifier = QSocketNotifier(fd, QSocketNotifier.Type.Read, self)
            notifier.activated.connect(lambda *_: self._read(path))
            self._devices[path] = fd, notifier, mapping
        except OSError as exc:
            if fd is not None:
                os.close(fd)
            log.debug("Cannot open joystick %s: %s", path, exc)

    def _read(self, path):
        fd, _, mapping = self._devices[path]
        try:
            data = os.read(fd, 32 * _EVENT.size)
        except OSError as exc:
            if exc.errno not in (errno.EAGAIN, errno.EINTR):
                self._close(path)
            return
        if not data:
            self._close(path)
            return
        for _, value, event_type, number in _EVENT.iter_unpack(data):
            key = mapping.key_for(event_type, number, value)
            if key is not None:
                self.keyPressed.emit(int(key))

    def _close(self, path):
        fd, notifier, _ = self._devices.pop(path)
        notifier.setEnabled(False)
        notifier.deleteLater()
        os.close(fd)

    def stop(self):
        for path in list(self._devices):
            self._close(path)
