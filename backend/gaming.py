"""Installed gaming client handoff and user-saved device shortcuts."""

import re
import shlex
import socket
import subprocess
import threading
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
    ("xbox", "Xbox Remote Play", ("greenlight",), "Greenlight client handoff"),
    ("cloud", "Xbox Cloud Gaming", (), "Browser app"),
    ("geforce", "GeForce NOW", (), "Browser app"),
)


class GamingHub(QObject):
    changed = Signal()
    probeFinished = Signal(str, str, str)
    discoverFinished = Signal(list, str)

    def __init__(self, config, launcher):
        super().__init__()
        self._config = config
        self._launcher = launcher
        self._status = ""
        self._states = {}
        self._selected_device = ""
        self._discovered = []
        self.probeFinished.connect(self._apply_probe)
        self.discoverFinished.connect(self._apply_discovery)
        self._session = QProcess(self)
        self._windows_before = set()
        self._session.started.connect(self._session_started)
        self._session.errorOccurred.connect(self._session_error)
        self._session.finished.connect(self._session_finished)
        self._session.readyReadStandardOutput.connect(self._session.readAllStandardOutput)
        self._session.readyReadStandardError.connect(self._session.readAllStandardError)

    def _client(self, key):
        for provider, _, commands, _ in PROVIDERS:
            if provider == key:
                return next((path for cmd in commands if (path := shutil.which(cmd))), "")
        return ""

    @Property("QVariantList", notify=changed)
    def providers(self):
        return [
            {"id": key, "name": name, "description": description,
             "installed": bool(self._client(key)), "planned": False, "browser": key in ("cloud", "geforce")}
            for key, name, commands, description in PROVIDERS
        ]

    @Property("QVariantList", notify=changed)
    def devices(self):
        return [dict(device, availability=self._states.get(device["id"], "Unverified"))
                for device in self._config.gaming_devices()]

    @Slot(str)
    def selectDevice(self, device_id):
        self._selected_device = device_id

    @Slot(result=str)
    def takeSelectedDevice(self):
        selected = self._selected_device
        self._selected_device = ""
        return selected

    @Property("QVariantList", notify=changed)
    def discovered(self):
        return self._discovered

    @Property(str, notify=changed)
    def status(self):
        return self._status

    @Property(bool, notify=changed)
    def sessionRunning(self):
        return self._session.state() != QProcess.ProcessState.NotRunning

    def _report(self, text):
        self._status = text
        self.changed.emit()

    @Slot(str, str, str, str, str, result=str)
    def saveDevice(self, device_id, name, provider, host, artwork):
        if not name.strip() or provider not in {row[0] for row in PROVIDERS}:
            self._report("Enter a device name and select a provider.")
            return ""
        original = next((item for item in self._config.gaming_devices() if item["id"] == device_id), {})
        devices = [item for item in self._config.gaming_devices() if item["id"] != device_id]
        self._states.pop(device_id, None)
        image = Path(artwork.strip()).expanduser() if artwork.strip() else None
        devices.append({**original, "id": device_id or uuid4().hex, "name": name.strip(),
                        "provider": provider, "host": host.strip(),
                        "artwork": image.resolve().as_uri() if image else ""})
        self._config.set_gaming_devices(devices)
        self._report("Device saved. Availability has not been verified.")
        return devices[-1]["id"]

    @Slot(str)
    def removeDevice(self, device_id):
        self._config.set_gaming_devices([item for item in self._config.gaming_devices() if item["id"] != device_id])
        self._report("Device removed.")

    @Slot(str, str, int, int, str)
    def saveStreamPreferences(self, device_id, resolution, fps, bitrate, mac):
        if resolution not in ("", "1280x720", "1920x1080", "3840x2160") or not 0 <= fps <= 120 or not 0 <= bitrate <= 150000:
            self._report("Unsupported stream preferences.")
            return
        if mac and not re.fullmatch(r"(?:[0-9a-fA-F]{2}[:-]){5}[0-9a-fA-F]{2}", mac):
            self._report("Enter a MAC address like 00:11:22:33:44:55.")
            return
        self._config.set_gaming_devices([
            dict(item, resolution=resolution, fps=fps, bitrate=bitrate, mac=mac)
            if item["id"] == device_id else item for item in self._config.gaming_devices()
        ])
        self.changed.emit()

    @Slot(str)
    def verify(self, device_id):
        device = next((item for item in self.devices if item["id"] == device_id), None)
        if not device or device["provider"] != "moonlight" or not device["host"]:
            self._report("Direct reachability checks require a saved Sunshine host.")
            return
        host = device["host"]
        self._states[device_id] = "Checking…"
        self.changed.emit()

        def probe():
            try:
                with socket.create_connection((host, 47989), timeout=2):
                    state = "Sunshine port reachable"
            except OSError:
                state = "Sunshine port not reachable"
            self.probeFinished.emit(device_id, host, state)

        threading.Thread(target=probe, daemon=True).start()

    def _apply_probe(self, device_id, host, state):
        if any(item["id"] == device_id and item["host"] == host for item in self.devices):
            self._states[device_id] = state
            self.changed.emit()

    @Slot()
    def discover(self):
        executable = shutil.which("avahi-browse")
        if not executable:
            self._report("Discovery requires avahi-browse and a running Avahi service.")
            return
        self._report("Looking for advertised Sunshine hosts…")

        def browse():
            try:
                output = subprocess.run([executable, "-rtp", "_nvstream._tcp"],
                                        capture_output=True, text=True, timeout=8, check=True).stdout
                found = {}
                for line in output.splitlines():
                    fields = line.split(";")
                    if len(fields) >= 9 and fields[0] == "=":
                        found[fields[7]] = {"name": fields[3], "host": fields[7]}
                self.discoverFinished.emit(list(found.values()), "Discovery finished." if found else "No advertised Sunshine hosts found.")
            except (OSError, subprocess.SubprocessError):
                self.discoverFinished.emit([], "Discovery could not finish. Check Avahi or add the host manually.")

        threading.Thread(target=browse, daemon=True).start()

    def _apply_discovery(self, devices, message):
        self._discovered = devices
        self._report(message)

    @Slot(str)
    def pair(self, host):
        client = self._client("moonlight")
        if not client or not host or host.startswith("-"):
            self._report("Install Moonlight and enter a hostname or IP address.")
            return
        self._launcher.launch(shlex.join([client, "pair", host]), "__gaming_pair")
        self._report("Complete the PIN workflow in Moonlight and Sunshine.")

    @Slot(str)
    def wake(self, device_id):
        device = next((item for item in self.devices if item["id"] == device_id), None)
        address = device.get("mac", "") if device else ""
        if not re.fullmatch(r"(?:[0-9a-fA-F]{2}[:-]){5}[0-9a-fA-F]{2}", address):
            self._report("Save a valid device MAC address before sending Wake-on-LAN.")
            return
        try:
            packet = b"\xff" * 6 + bytes.fromhex(re.sub("[:-]", "", address)) * 16
            with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
                sock.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
                sock.sendto(packet, ("255.255.255.255", 9))
            self._report("Wake packet sent on the local network. Device state is unverified.")
        except OSError as error:
            self._report("Wake packet could not be sent: " + str(error))

    @Slot(str)
    def openClient(self, provider):
        client = self._client(provider)
        if not client:
            self._report("This provider has no installed client.")
            return
        if self._launcher.launch_command(shlex.quote(client), "__gaming_" + provider, Path(client).name):
            self._report("Opening client. Complete pairing, controller setup or streaming settings in the client.")
        else:
            self._report("The gaming client could not start.")

    @Slot(str, str, str)
    def connectMoonlight(self, host, app, device_id):
        client = self._client("moonlight")
        hostname = host.strip()
        if not client or not hostname or hostname.startswith("-") or not app.strip() or app.lstrip().startswith("-"):
            self._report("An installed Moonlight client, host and stream name are required.")
            return
        if self.sessionRunning:
            self._report("A Moonlight process is already running.")
            return
        self._windows_before = x11.get_all_window_ids()
        device = next((item for item in self.devices if item["id"] == device_id), {})
        args = ["stream", hostname, app.strip()]
        for key in ("resolution", "fps", "bitrate"):
            if device.get(key):
                args.extend(["--" + key, str(device[key])])
        self._session.start(client, args)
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
