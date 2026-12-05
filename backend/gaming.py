"""Installed gaming client handoff and user-saved device shortcuts."""

import shlex
import shutil
from pathlib import Path
from uuid import uuid4

from PySide6.QtCore import QObject, Property, QProcess, Signal, Slot

from . import x11

PROVIDERS = (
    ("moonlight", "Moonlight / Sunshine", ("moonlight", "moonlight-qt"), "PCs and gaming VMs"),
    ("chiaki", "Chiaki-ng", ("chiaki-ng", "chiaki"), "PlayStation 4 and 5"),
    ("steam", "Steam", ("steam",), "Steam Remote Play"),
    ("retro", "RetroArch", ("retroarch",), "Local retro gaming"),
    ("xbox", "Xbox Remote Play", (), "Provider planned"),
    ("cloud", "Cloud gaming", (), "Provider planned"),
)


class GamingHub(QObject):
    changed = Signal()

    def __init__(self, config, launcher):
        super().__init__()
        self._config = config
        self._launcher = launcher
        self._status = ""
        self._session = QProcess(self)
        self._windows_before = set()
        self._session.started.connect(self._session_started)
        self._session.errorOccurred.connect(self._session_error)
        self._session.finished.connect(self._session_finished)

    def _client(self, key):
        for provider, _, commands, _ in PROVIDERS:
            if provider == key:
                return next((path for cmd in commands if (path := shutil.which(cmd))), "")
        return ""

    @Property("QVariantList", notify=changed)
    def providers(self):
        return [
            {"id": key, "name": name, "description": description,
             "installed": bool(self._client(key)), "planned": not commands}
            for key, name, commands, description in PROVIDERS
        ]

    @Property("QVariantList", notify=changed)
    def devices(self):
        return self._config.gaming_devices()

    @Property(str, notify=changed)
    def status(self):
        return self._status

    @Property(bool, notify=changed)
    def sessionRunning(self):
        return self._session.state() != QProcess.ProcessState.NotRunning

    def _report(self, text):
        self._status = text
        self.changed.emit()

    @Slot(str, str, str, str, str)
    def saveDevice(self, device_id, name, provider, host, artwork):
        if not name.strip() or provider not in {row[0] for row in PROVIDERS}:
            self._report("Enter a device name and select a provider.")
            return
        devices = [item for item in self.devices if item["id"] != device_id]
        image = Path(artwork.strip()).expanduser() if artwork.strip() else None
        devices.append({"id": device_id or uuid4().hex, "name": name.strip(),
                        "provider": provider, "host": host.strip(),
                        "artwork": image.resolve().as_uri() if image else ""})
        self._config.set_gaming_devices(devices)
        self._report("Device saved. Availability has not been verified.")

    @Slot(str)
    def removeDevice(self, device_id):
        self._config.set_gaming_devices([item for item in self.devices if item["id"] != device_id])
        self._report("Device removed.")

    @Slot(str)
    def openClient(self, provider):
        client = self._client(provider)
        if not client:
            self._report("This provider has no installed client.")
            return
        self._launcher.launch(shlex.quote(client), "__gaming_" + provider, Path(client).name)
        self._report("Opening client. Complete pairing, controller setup or streaming settings in the client.")

    @Slot(str, str)
    def connectMoonlight(self, host, app):
        client = self._client("moonlight")
        hostname = host.strip()
        if not client or not hostname or hostname.startswith("-") or not app.strip() or app.lstrip().startswith("-"):
            self._report("An installed Moonlight client, host and stream name are required.")
            return
        if self.sessionRunning:
            self._report("A Moonlight process is already running.")
            return
        self._windows_before = x11.get_all_window_ids()
        self._session.start(client, ["stream", hostname, app.strip()])
        self._report("Starting a Moonlight process. Connection status is verified by Moonlight.")

    @Slot()
    def disconnect(self):
        if self.sessionRunning:
            self._session.terminate()
            self._report("Stopping the Moonlight process.")

    def _session_started(self):
        self._launcher.fullscreen_process(self._session.processId(), self._windows_before)
        self.changed.emit()

    def _session_error(self, _):
        self._report("Moonlight process error: " + self._session.errorString())

    def _session_finished(self, exit_code, _):
        self._report("Moonlight process ended." if not exit_code else f"Moonlight exited with status {exit_code}.")
        x11.activate_by_name("LauncherTV")
