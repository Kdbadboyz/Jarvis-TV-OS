"""Home Assistant events and opt-in doorbell notifications."""
import json
import re
import time

from PySide6.QtCore import QObject, Property, QTimer, Signal, Slot
from PySide6.QtWebSockets import QWebSocket


class HomeEvents(QObject):
    eventReceived = Signal(str, dict)
    connectionChanged = Signal()

    def __init__(self, connection, parent=None):
        super().__init__(parent)
        self.connection = connection
        self.socket = QWebSocket()
        self.socket.setParent(self)
        self.socket.textMessageReceived.connect(self._message)
        self.socket.disconnected.connect(self._disconnect)
        self.socket.errorOccurred.connect(lambda _: self._disconnect())
        self._wanted = False
        self._state = "Disconnected"
        self._event_type = ""
        self._extra_id = 0
        self._next_id = 2
        self._waiting_pong = False
        self._retry = QTimer(self)
        self._retry.setSingleShot(True)
        self._retry.setInterval(5000)
        self._retry.timeout.connect(self._open)
        self._watchdog = QTimer(self)
        self._watchdog.setInterval(10000)
        self._watchdog.timeout.connect(self._check_connection)

    @Property(str, notify=connectionChanged)
    def state(self):
        return self._state

    def _state_changed(self, state):
        if state != self._state:
            self._state = state
            self.connectionChanged.emit()

    def configure(self, active, extra_event=""):
        active = active and self.connection.configured
        if (active, extra_event) == (self._wanted, self._event_type):
            return
        self._wanted, self._event_type = active, extra_event
        self._retry.stop()
        if self._state != "Disconnected":
            self.socket.abort()
        if active:
            self._retry.stop()
            self._open()
        else:
            self._watchdog.stop()

    def _open(self):
        self._waiting_pong = False
        self._extra_id = 0
        self._state_changed("Connecting")
        self._watchdog.start()
        self.socket.open(self.connection.websocket_url())

    def _check_connection(self):
        if self._state not in ("Connected", "Doorbell subscription rejected") or self._waiting_pong:
            self.socket.abort()
            self._disconnect()
            return
        self._waiting_pong = True
        self._next_id += 1
        self._send({"id": self._next_id, "type": "ping"})

    def stop(self):
        self.configure(False)

    def _disconnect(self):
        self._watchdog.stop()
        self._state_changed("Disconnected")
        if self._wanted:
            self._retry.start()

    def _send(self, message):
        self.socket.sendTextMessage(json.dumps(message))

    def _message(self, raw):
        try:
            message = json.loads(raw)
        except ValueError:
            return
        if not isinstance(message, dict):
            return
        kind = message.get("type")
        if kind == "auth_required":
            self._send(self.connection.websocket_auth())
        elif kind == "auth_invalid":
            self._wanted = False
            self.socket.abort()
            self._state_changed("Access denied")
        elif kind == "auth_ok":
            self._send({"id": 1, "type": "subscribe_events", "event_type": "state_changed"})
            if self._event_type:
                self._next_id += 1
                self._extra_id = self._next_id
                self._send({"id": self._extra_id, "type": "subscribe_events", "event_type": self._event_type})
        elif kind == "result" and message.get("id") == 1:
            if message.get("success"):
                self._state_changed("Connected")
            else:
                self.socket.abort()
        elif kind == "result" and self._extra_id and message.get("id") == self._extra_id and not message.get("success"):
            self._state_changed("Doorbell subscription rejected")
        elif kind == "pong":
            self._waiting_pong = False
        elif kind == "event":
            event = message.get("event")
            if isinstance(event, dict) and isinstance(event.get("event_type"), str) and isinstance(event.get("data"), dict):
                self.eventReceived.emit(event["event_type"], event["data"])


class SmartHome(QObject):
    notificationChanged = Signal()
    preferencesChanged = Signal()

    def __init__(self, config, connection, events, parent=None):
        super().__init__(parent)
        self.config = config
        self.connection = connection
        self.events = events
        self._active = False
        self._notice = ""
        self._last_ring = float("-inf")
        self._message = ""
        self._refresh = QTimer(self)
        self._refresh.setSingleShot(True)
        self._refresh.setInterval(180)
        self._refresh.timeout.connect(connection.refresh_from_event)
        self._expire = QTimer(self)
        self._expire.setSingleShot(True)
        self._expire.setInterval(15000)
        self._expire.timeout.connect(self.dismiss)
        events.eventReceived.connect(self._event)
        events.connectionChanged.connect(self._connection_changed)
        self._configure_events()

    @Property("QVariantMap", notify=preferencesChanged)
    def preferences(self):
        return self.config.entries("smartHomePreferences") or {}

    @Property("QStringList", notify=preferencesChanged)
    def pinnedRooms(self):
        return self.config.entries("smartHomePinnedRooms")

    @Property(str, notify=preferencesChanged)
    def message(self):
        return self._message

    @Property(str, notify=notificationChanged)
    def notification(self):
        return self._notice

    def _configure_events(self):
        prefs = self.preferences
        watching = prefs.get("enabled") and not prefs.get("quiet")
        trigger = prefs.get("trigger", "")
        self.events.configure(self._active or watching, trigger if watching and "." not in trigger else "")

    @Slot(bool)
    def setActive(self, active):
        self._active = active
        self.connection.setActive(active)
        self._configure_events()

    @Slot(str)
    def toggleRoom(self, key):
        ids = list(self.pinnedRooms)
        if key in ids:
            ids.remove(key)
        else:
            ids.append(key)
        self.config.save_entries("smartHomePinnedRooms", ids)
        self.preferencesChanged.emit()

    @Slot(str, str, bool, bool)
    def save(self, trigger, camera, enabled, quiet):
        trigger, camera = trigger.strip(), camera.strip()
        valid_trigger = re.fullmatch(r"(?:(?:binary_sensor|event)\.)?[a-z0-9_]+", trigger)
        if (enabled or trigger or camera) and (not valid_trigger or trigger == "state_changed" or
                not re.fullmatch(r"camera\.[a-z0-9_]+", camera)):
            self._message = "Enter a doorbell entity or event type and a camera entity ID."
        else:
            self.config.save_entries("smartHomePreferences", dict(trigger=trigger, camera=camera, enabled=enabled, quiet=quiet))
            self._message = "Doorbell preferences saved."
            self.dismiss()
            self._configure_events()
        self.preferencesChanged.emit()

    @Slot()
    def dismiss(self):
        self._expire.stop()
        if self._notice:
            self._notice = ""
            self.notificationChanged.emit()

    def _connection_changed(self):
        if self._active and self.events.state == "Connected":
            self.connection.refresh_from_event()

    def _event(self, kind, data):
        entity = data.get("entity_id", "")
        if self._active and kind == "state_changed" and isinstance(entity, str) and entity.startswith(("light.", "scene.")):
            self._refresh.start()
        prefs = self.preferences
        trigger = prefs.get("trigger", "")
        if not prefs.get("enabled") or prefs.get("quiet") or not trigger:
            return
        if "." in trigger:
            if kind != "state_changed" or entity != trigger:
                return
            old, new = data.get("old_state"), data.get("new_state")
            if not isinstance(old, dict) or not isinstance(new, dict):
                return
            before, after = old.get("state"), new.get("state")
            if before == after:
                return
            if trigger.startswith("binary_sensor.") and (before, after) != ("off", "on"):
                return
            if trigger.startswith("event.") and (not after or after in ("unknown", "unavailable")):
                return
        elif kind != trigger:
            return
        now = time.monotonic()
        if now - self._last_ring < 8:
            return
        self._last_ring = now
        self._notice = prefs["camera"]
        self._expire.start()
        self.notificationChanged.emit()
