from collections import deque
from ipaddress import IPv4Address, IPv4Network
from xml.etree import ElementTree

from PySide6.QtCore import QByteArray, QObject, Property, QUrl, Signal, Slot
from PySide6.QtNetwork import QNetworkAccessManager, QNetworkProxy, QNetworkReply, QNetworkRequest


LOCAL_NETWORKS = tuple(IPv4Network(prefix) for prefix in ("10.0.0.0/8", "172.16.0.0/12", "192.168.0.0/16"))
REMOTE_KEYS = frozenset((
    "Home", "Back", "Up", "Down", "Left", "Right", "Select", "Info", "Play", "Rev", "Fwd",
    "VolumeDown", "VolumeMute", "VolumeUp", "PowerOff", "InputHDMI1", "InputHDMI2", "InputHDMI3", "InputHDMI4",
))


def local_address(value):
    try:
        address = IPv4Address(value.strip())
    except ValueError:
        return ""
    return str(address) if any(address in network for network in LOCAL_NETWORKS) else ""


class RokuRemote(QObject):
    devicesChanged = Signal()
    statusChanged = Signal()

    def __init__(self, config):
        super().__init__()
        self._config = config
        self._status = ""
        self._network = QNetworkAccessManager(self)
        self._network.setProxy(QNetworkProxy(QNetworkProxy.ProxyType.NoProxy))
        self._pending = None
        self._queue = deque()

    @Property("QVariantList", notify=devicesChanged)
    def devices(self):
        return self._config.entries("rokuDevices")

    @Property(str, notify=statusChanged)
    def status(self):
        return self._status

    def _report(self, message):
        self._status = message
        self.statusChanged.emit()

    def _save(self, devices):
        self._config.save_entries("rokuDevices", devices)
        self.devicesChanged.emit()
        return self._config.persistenceError

    @Slot(str, str, str, result=str)
    def saveDevice(self, previous, name, address):
        name, address = name.strip(), local_address(address)
        if not name or not address:
            self._report("Enter a name and a local IPv4 address, such as 192.168.10.25.")
            return ""
        if any(device["address"] == address and address != previous for device in self.devices):
            self._report("A Roku with that IP address is already saved.")
            return ""
        device = {"name": name[:48], "address": address}
        devices = list(self.devices)
        for index, entry in enumerate(devices):
            if entry["address"] == previous:
                devices[index] = device
                break
        else:
            devices.append(device)
        self._report(self._save(devices) or f"Saved {device['name']}.")
        return address

    @Slot(str)
    def removeDevice(self, address):
        devices = [device for device in self.devices if device["address"] != address]
        self._report(self._save(devices) or "Roku removed.")

    @Slot(str)
    def check(self, address):
        self._enqueue(address, "")

    @Slot(str, str)
    def press(self, address, key):
        if key in REMOTE_KEYS:
            self._enqueue(address, key)

    def _enqueue(self, address, key):
        device = next((device for device in self.devices if device["address"] == address), None)
        if not device or not local_address(address) or len(self._queue) >= 8:
            return
        self._queue.append((device, key))
        if self._pending is None:
            self._send_next()

    def _send_next(self):
        if not self._queue:
            return
        device, key = self._queue.popleft()
        if device not in self.devices:
            self._send_next()
            return
        path = f"keypress/{key}" if key else "query/device-info"
        request = QNetworkRequest(QUrl(f"http://{device['address']}:8060/{path}"))
        request.setTransferTimeout(2000)
        request.setAttribute(QNetworkRequest.Attribute.RedirectPolicyAttribute, QNetworkRequest.RedirectPolicy.ManualRedirectPolicy)
        reply = self._network.post(request, QByteArray()) if key else self._network.get(request)
        self._pending = reply
        reply.finished.connect(lambda: self._finished(reply, device["name"], key))

    def _finished(self, reply, name, key):
        code = reply.attribute(QNetworkRequest.Attribute.HttpStatusCodeAttribute)
        if code and 200 <= code < 300 and reply.error() == QNetworkReply.NetworkError.NoError:
            if key:
                self._report(f"{name} accepted the remote command.")
            else:
                try:
                    info = ElementTree.fromstring(bytes(reply.read(65536)))
                    if info.tag != "device-info":
                        raise ValueError("Unexpected device info")
                    model = info.findtext("model-name") or "Roku"
                    self._report(f"{name} is reachable · {model}")
                except (ElementTree.ParseError, ValueError):
                    self._report(f"{name} did not return valid Roku device information.")
        elif code and key:
            self._report(f"{name} rejected the command (HTTP {code}). Check Control by mobile apps on the TV.")
        else:
            self._report(f"Could not reach {name}. Check its IP address, network, and power.")
        self._pending = None
        reply.deleteLater()
        self._send_next()
