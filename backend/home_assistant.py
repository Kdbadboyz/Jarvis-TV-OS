"""Read and control Home Assistant lights and scenes without persisting credentials."""

import json
import math
import os
import re
from urllib.parse import urlsplit

from PySide6.QtCore import QObject, Property, QTimer, QUrl, Signal, Slot
from PySide6.QtNetwork import QNetworkAccessManager, QNetworkRequest

# Limit the response to the two supported domains and their display attributes.
_ROOM_TEMPLATE = """{% set result = namespace(entities=[]) %}
{% for item in (states.light | list + states.scene | list) %}
{% set id = area_id(item.entity_id) %}
{% set result.entities = result.entities + [dict(
    entity_id=item.entity_id, name=item.name, state=item.state,
    area_id=id, area_name=area_name(id) if id else none,
    brightness=item.attributes.get('brightness'),
    color_modes=item.attributes.get('supported_color_modes')
)] %}
{% endfor %}
{{ result.entities | to_json }}"""
_ENTITY = re.compile(r"(light|scene)\.[a-z0-9_]+")
_DIMMABLE = {"brightness", "color_temp", "hs", "rgb", "rgbw", "rgbww", "white", "xy"}


def room_inventory(payload):
    if not isinstance(payload, list):
        raise ValueError("Expected a list of Home Assistant entities")
    rooms, states = {}, {}
    for item in payload:
        if not isinstance(item, dict):
            continue
        entity = item.get("entity_id")
        if not isinstance(entity, str) or not _ENTITY.fullmatch(entity) or entity in states:
            continue
        domain = entity.split(".")[0]
        area_id = item.get("area_id")
        area_name = item.get("area_name")
        room = rooms.setdefault(
            area_id if isinstance(area_id, str) and area_id else "",
            {"id": area_id if isinstance(area_id, str) and area_id else "",
             "name": area_name if isinstance(area_name, str) and area_name else "Unassigned",
             "lights": [], "scenes": []},
        )
        name = item.get("name")
        room[domain + "s"].append({"id": entity, "name": name if isinstance(name, str) and name else entity})
        modes = item.get("color_modes")
        brightness = item.get("brightness")
        percent = (round(min(255, max(0, brightness)) * 100 / 255)
                   if isinstance(brightness, (int, float)) and math.isfinite(brightness) else -1)
        state = item.get("state")
        available = state in ("on", "off") if domain == "light" else isinstance(state, str) and state not in ("unavailable", "")
        states[entity] = {
            "available": available, "on": state == "on", "brightness": percent,
            "dimmable": domain == "light" and isinstance(modes, list) and any(
                isinstance(mode, str) and mode in _DIMMABLE for mode in modes),
        }
    for room in rooms.values():
        for group in ("lights", "scenes"):
            room[group].sort(key=lambda item: (item["name"].casefold(), item["id"]))
    return sorted(rooms.values(), key=lambda room: (not room["id"], room["name"].casefold(), room["id"])), states


class HomeAssistant(QObject):
    roomsChanged = Signal()
    stateChanged = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._base = os.environ.get("JARVIS_HA_URL", "").strip().rstrip("/")
        self._token = os.environ.get("JARVIS_HA_TOKEN", "").strip()
        self._rooms = []
        self._states = {}
        self._status = ""
        self._reply = None
        self._online = False
        self._active = False
        self._refresh_pending = False
        try:
            parts = urlsplit(self._base)
            parts.port  # Validate malformed ports before sending the credential.
            self._configured = bool(self._token and not any(c.isspace() for c in self._token)
                                    and parts.scheme in ("http", "https") and parts.hostname
                                    and not parts.username and not parts.password and not parts.query and not parts.fragment
                                    and QUrl(self._base, QUrl.ParsingMode.StrictMode).isValid())
        except ValueError:
            self._configured = False
        self._network = QNetworkAccessManager(self)
        self._timer = QTimer(self)
        self._timer.setInterval(12000)
        self._timer.timeout.connect(self.refresh)

    @Property(bool, constant=True)
    def configured(self):
        return self._configured

    @Property("QVariantList", notify=roomsChanged)
    def rooms(self):
        return self._rooms

    @Property("QVariantMap", notify=stateChanged)
    def entities(self):
        return self._states

    @Property(bool, notify=stateChanged)
    def busy(self):
        return self._reply is not None

    @Property(bool, notify=stateChanged)
    def online(self):
        return self._online

    @Property(str, notify=stateChanged)
    def status(self):
        return self._status

    @Slot(bool)
    def setActive(self, active):
        self._active = active
        if active and self._configured:
            self._timer.start()
            self.refresh()
        else:
            self._timer.stop()

    def websocket_url(self):
        url = QUrl(self._base + "/api/websocket")
        url.setScheme("wss" if url.scheme() == "https" else "ws")
        return url

    def websocket_auth(self):
        return {"type": "auth", "access_token": self._token}

    def refresh_from_event(self):
        if self.busy:
            self._refresh_pending = True
        else:
            self.refresh()

    @Slot()
    def refresh(self):
        if self._configured and not self.busy:
            self._post("/api/template", {"template": _ROOM_TEMPLATE})

    @Slot(str)
    def toggle(self, entity):
        state = self._controllable(entity, "light")
        if state:
            self._service("light", "turn_off" if state["on"] else "turn_on", entity)

    @Slot(str, int)
    def dim(self, entity, step):
        state = self._controllable(entity, "light")
        if state and state["dimmable"] and state["on"] and state["brightness"] >= 0 and step in (-10, 10):
            level = max(1, min(100, state["brightness"] + step))
            if level != state["brightness"]:
                self._service("light", "turn_on", entity, brightness_pct=level)

    @Slot(str)
    def activateScene(self, entity):
        if self._controllable(entity, "scene"):
            self._service("scene", "turn_on", entity)

    def _controllable(self, entity, domain):
        state = self._states.get(entity)
        if not self._online or self.busy or not entity.startswith(domain + ".") or not state or not state["available"]:
            return None
        return state

    def _service(self, domain, action, entity, **data):
        self._post(f"/api/services/{domain}/{action}", {"entity_id": entity, **data})

    def request(self, path, data=None):
        if not self._configured:
            raise RuntimeError("Home Assistant is not configured")
        request = QNetworkRequest(QUrl(self._base + path))
        request.setRawHeader(b"Authorization", b"Bearer " + self._token.encode("utf-8"))
        request.setHeader(QNetworkRequest.KnownHeaders.ContentTypeHeader, "application/json")
        request.setAttribute(QNetworkRequest.Attribute.RedirectPolicyAttribute,
                             QNetworkRequest.RedirectPolicy.ManualRedirectPolicy)
        request.setTransferTimeout(8000)
        if data is None:
            request.setAttribute(QNetworkRequest.Attribute.CacheLoadControlAttribute,
                                 QNetworkRequest.CacheLoadControl.AlwaysNetwork)
            return self._network.get(request)
        return self._network.post(request, json.dumps(data).encode("utf-8"))

    def _post(self, path, data):
        reply = self.request(path, data)
        self._reply = reply
        reply.finished.connect(lambda: self._finished(reply, path == "/api/template"))
        self.stateChanged.emit()

    def _finished(self, reply, inventory):
        code = reply.attribute(QNetworkRequest.Attribute.HttpStatusCodeAttribute) or 0
        body = bytes(reply.readAll())
        reply.deleteLater()
        self._reply = None
        if 200 <= code < 300:
            if not inventory:
                self.refresh()  # Wait for reported state instead of guessing it from a service call.
                return
            try:
                rooms, states = room_inventory(json.loads(body))
            except (ValueError, TypeError):
                self._online = False
                self._status = "Home Assistant returned unreadable room data."
            else:
                changed = rooms != self._rooms
                self._rooms, self._states = rooms, states
                self._online = True
                self._status = ""
                if changed:
                    self.roomsChanged.emit()
        else:
            self._online = False
            if code in (401, 403):
                self._status = "Home Assistant denied access. Check the token and account permissions."
            elif 300 <= code < 400:
                self._status = "Home Assistant redirected the request. Use its final base URL."
            elif code:
                self._status = f"Home Assistant rejected the request (HTTP {code})."
            else:
                self._status = "Could not reach Home Assistant. Check the URL and network."
        if self._refresh_pending:
            self._refresh_pending = False
            if self._active and self._online:
                self.refresh()
        self.stateChanged.emit()
