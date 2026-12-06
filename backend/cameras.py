"""Read Home Assistant camera inventory and fetch still images on demand."""

import json
import re

from PySide6.QtCore import QByteArray, QBuffer, QIODevice, QObject, Property, QSize, Qt, QTimer, Signal, Slot
from PySide6.QtGui import QImage, QImageReader
from PySide6.QtNetwork import QNetworkReply, QNetworkRequest
from PySide6.QtQuick import QQuickImageProvider

_CAMERA_TEMPLATE = """{% set result = namespace(cameras=[]) %}
{% for camera in states.camera %}
{% set id = area_id(camera.entity_id) %}
{% set result.cameras = result.cameras + [dict(
    entity_id=camera.entity_id, name=camera.name, state=camera.state,
    room=area_name(id) if id else none,
    features=camera.attributes.get('supported_features')
)] %}
{% endfor %}
{{ result.cameras | to_json }}"""
_CAMERA_ID = re.compile(r"camera\.[a-z0-9_]+")
_STREAM = 2  # CameraEntityFeature.STREAM in Home Assistant.
_LIMIT = 8 * 1024 * 1024
_MAX_IMAGE_PIXELS = 17_000_000


def camera_inventory(payload):
    if not isinstance(payload, list):
        raise ValueError("Expected a list of cameras")
    items = {}
    for item in payload:
        if not isinstance(item, dict):
            continue
        entity = item.get("entity_id")
        if not isinstance(entity, str) or not _CAMERA_ID.fullmatch(entity) or entity in items:
            continue
        name, room, state, features = (item.get(key) for key in ("name", "room", "state", "features"))
        available = isinstance(state, str) and state in ("idle", "streaming", "recording", "on")
        items[entity] = {
            "id": entity,
            "name": name if isinstance(name, str) and name else entity,
            "room": room if isinstance(room, str) and room else "Unassigned",
            "available": available,
            "availability": "Available" if available else "Off" if state == "off" else "Unavailable",
            "streamAdvertised": isinstance(features, int) and not isinstance(features, bool) and bool(features & _STREAM),
        }
    return sorted(items.values(), key=lambda item: (item["room"].casefold(), item["name"].casefold(), item["id"]))


def _decode_snapshot(data):
    buffer = QBuffer()
    buffer.setData(QByteArray(data))
    buffer.open(QIODevice.OpenModeFlag.ReadOnly)
    reader = QImageReader(buffer)
    reader.setDecideFormatFromContent(True)
    # Limit decoding to still formats commonly returned by camera_proxy.
    if bytes(reader.format()).lower() not in (b"jpeg", b"png", b"webp"):
        return QImage()
    size = reader.size()
    if not size.isValid() or size.width() * size.height() > _MAX_IMAGE_PIXELS:
        return QImage()
    if size.width() > 1920 or size.height() > 1080:
        reader.setScaledSize(size.scaled(QSize(1920, 1080), Qt.AspectRatioMode.KeepAspectRatio))
    return reader.read()


class MjpegFrames:
    """Incrementally extract JPEG frames from a multipart camera response."""

    def __init__(self):
        self.buffer = bytearray()

    def feed(self, data):
        self.buffer.extend(data)
        frames = []
        while self.buffer:
            start = self.buffer.find(b"\xff\xd8")
            if start < 0:
                if len(self.buffer) > 16384:
                    raise ValueError("No JPEG frame starts in the stream")
                break
            end = self.buffer.find(b"\xff\xd9", start + 2)
            if end < 0:
                del self.buffer[:start]
                if len(self.buffer) > _LIMIT:
                    raise ValueError("Frame exceeds the image limit")
                break
            if end + 2 - start > _LIMIT:
                raise ValueError("Frame exceeds the image limit")
            frames.append(bytes(self.buffer[start:end + 2]))
            del self.buffer[:end + 2]
        return frames


class SnapshotProvider(QQuickImageProvider):
    def __init__(self):
        super().__init__(QQuickImageProvider.Image)
        self.image = QImage()

    def requestImage(self, image_id, size, requested_size):
        if size is not None:
            size.setWidth(self.image.width())
            size.setHeight(self.image.height())
        return self.image


def _failure(reply, resource):
    code = reply.attribute(QNetworkRequest.Attribute.HttpStatusCodeAttribute) or 0
    if code in (401, 403):
        return "Home Assistant denied access. Check camera permissions and the token."
    if 300 <= code < 400:
        return "Home Assistant redirected the request. Use its final base URL."
    if code == 404:
        return f"Home Assistant could not find the {resource}."
    if code:
        return f"Home Assistant could not load the {resource} (HTTP {code})."
    return "Could not reach Home Assistant. Check the URL and network."


class Cameras(QObject):
    catalogChanged = Signal()
    statusChanged = Signal()
    snapshotChanged = Signal()

    def __init__(self, connection, provider, parent=None, *, provider_name="ha-snapshot"):
        super().__init__(parent)
        self._connection = connection
        self._provider = provider
        self._provider_name = provider_name
        self._live_reply = None
        self._live = False
        self._notice_camera = False
        self._frames = None
        self._frame_timeout = QTimer(self)
        self._frame_timeout.setSingleShot(True)
        self._frame_timeout.setInterval(8000)
        self._frame_timeout.timeout.connect(self._live_failed)
        self._items = []
        self._catalog_reply = None
        self._snapshot_reply = None
        self._status = ""
        self._snapshot_status = ""
        self._snapshot_url = ""
        self._selected_id = ""
        self._generation = 0
        self._oversized = False

    @Property("QVariantList", notify=catalogChanged)
    def items(self):
        return self._items

    @Property(bool, constant=True)
    def configured(self):
        return self._connection.configured

    @Property(str, notify=statusChanged)
    def status(self):
        return self._status

    @Property(bool, notify=statusChanged)
    def loading(self):
        return self._catalog_reply is not None

    @Property("QVariantMap", notify=snapshotChanged)
    def selected(self):
        return next((item for item in self._items if item["id"] == self._selected_id), {})

    @Property(str, notify=snapshotChanged)
    def snapshotUrl(self):
        return self._snapshot_url

    @Property(str, notify=snapshotChanged)
    def snapshotStatus(self):
        return self._snapshot_status

    @Property(bool, notify=snapshotChanged)
    def snapshotLoading(self):
        return self._snapshot_reply is not None

    @Slot()
    def refresh(self):
        if not self.configured or self._catalog_reply is not None:
            return
        self._status = ""
        reply = self._connection.request("/api/template", {"template": _CAMERA_TEMPLATE})
        self._catalog_reply = reply
        reply.finished.connect(self._catalog_finished)
        self.statusChanged.emit()

    def _catalog_finished(self):
        reply = self._catalog_reply
        self._catalog_reply = None
        if reply.error() == QNetworkReply.NetworkError.NoError and self._ok(reply):
            try:
                items = camera_inventory(json.loads(bytes(reply.readAll())))
            except (ValueError, TypeError):
                self._status = "Home Assistant returned unreadable camera data."
            else:
                if items != self._items:
                    self._items = items
                    self.catalogChanged.emit()
                    self.snapshotChanged.emit()
        else:
            self._status = _failure(reply, "camera list")
        reply.deleteLater()
        self.statusChanged.emit()

    @Property(bool, notify=snapshotChanged)
    def live(self):
        return self._live

    @Property(bool, notify=snapshotChanged)
    def liveLoading(self):
        return self._live_reply is not None and not self._live

    @Slot(str)
    def openNotificationCamera(self, entity):
        self.closeCamera()
        if self.configured and _CAMERA_ID.fullmatch(entity):
            self._notice_camera = True
            self._selected_id = entity
            self.refreshSnapshot()

    @Slot()
    def startLive(self):
        if self._live_reply is not None or self._snapshot_reply is not None:
            return
        if not self.selected.get("available") or self._status:
            self._snapshot_status = "Live view needs an available camera."
            self.snapshotChanged.emit()
            return
        self._snapshot_status = ""
        self._frames = MjpegFrames()
        reply = self._connection.request("/api/camera_proxy_stream/" + self._selected_id)
        reply.setReadBufferSize(_LIMIT + 1)
        self._live_reply = reply
        reply.readyRead.connect(lambda: self._read_live(reply))
        reply.finished.connect(lambda: self._live_finished(reply))
        self._frame_timeout.start()
        self.snapshotChanged.emit()

    @Slot()
    def stopLive(self):
        self._stop_live()
        self.refreshSnapshot()

    def _stop_live(self):
        reply, self._live_reply = self._live_reply, None
        self._frame_timeout.stop()
        self._frames = None
        self._live = False
        if reply is not None:
            reply.abort()

    def _read_live(self, reply):
        if reply is not self._live_reply:
            return
        mime = str(reply.header(QNetworkRequest.KnownHeaders.ContentTypeHeader) or "").lower()
        if not self._ok(reply) or not mime.startswith("multipart/x-mixed-replace"):
            self._live_failed()
            return
        try:
            frames = self._frames.feed(bytes(reply.readAll()))
        except ValueError:
            self._live_failed()
            return
        if frames:
            image = _decode_snapshot(frames[-1])
            if not image.isNull():
                self._live = True
                self._publish_image(image)
                self._frame_timeout.start()
                self.snapshotChanged.emit()

    def _live_finished(self, reply):
        active = reply is self._live_reply
        reply.deleteLater()
        if active:
            self._live_reply = None
            self._live_failed()

    def _live_failed(self):
        self._stop_live()
        self.refreshSnapshot("Live view unavailable. Showing a snapshot when available.")

    def _publish_image(self, image):
        self._provider.image = image
        self._generation += 1
        self._snapshot_url = f"image://{self._provider_name}/{self._generation}"

    @Slot(str)
    def openCamera(self, entity):
        self.closeCamera()
        self._selected_id = entity
        self.refreshSnapshot()

    @Slot()
    def closeCamera(self):
        self._stop_live()
        self._notice_camera = False
        reply, self._snapshot_reply = self._snapshot_reply, None
        if reply is not None:
            reply.abort()
        self._selected_id = self._snapshot_status = self._snapshot_url = ""
        self._provider.image = QImage()
        self.snapshotChanged.emit()

    @Slot()
    def refreshSnapshot(self, fallback=""):
        if self._snapshot_reply is not None or self._live_reply is not None:
            return
        self._provider.image = QImage()
        self._snapshot_url = ""
        camera = self.selected
        if not self._notice_camera and (not camera.get("available") or self._status):
            self._snapshot_status = "Camera unavailable. Go back and refresh the camera list."
            self.snapshotChanged.emit()
            return
        self._snapshot_status = fallback
        self._oversized = False
        # selected can only contain a validated camera entity from the inventory.
        reply = self._connection.request("/api/camera_proxy/" + camera["id"])
        reply.setReadBufferSize(_LIMIT + 1)
        self._snapshot_reply = reply
        reply.readyRead.connect(lambda: self._check_size(reply))
        reply.finished.connect(lambda: self._snapshot_finished(reply))
        self.snapshotChanged.emit()

    def _check_size(self, reply):
        if reply is self._snapshot_reply and reply.bytesAvailable() > _LIMIT:
            self._oversized = True
            reply.abort()

    @staticmethod
    def _ok(reply):
        code = reply.attribute(QNetworkRequest.Attribute.HttpStatusCodeAttribute) or 0
        return 200 <= code < 300

    def _snapshot_finished(self, reply):
        if reply is not self._snapshot_reply:
            reply.deleteLater()
            return
        self._snapshot_reply = None
        if self._oversized or reply.bytesAvailable() > _LIMIT:
            self._snapshot_status = "The snapshot is too large to display."
        elif reply.error() != QNetworkReply.NetworkError.NoError or not self._ok(reply):
            self._snapshot_status = _failure(reply, "snapshot")
        else:
            content_type = str(reply.header(QNetworkRequest.KnownHeaders.ContentTypeHeader) or "").lower()
            image = _decode_snapshot(bytes(reply.readAll())) if content_type.startswith("image/") else QImage()
            if image.isNull():
                self._snapshot_status = "Home Assistant did not return a supported still image."
            else:
                self._publish_image(image)
        reply.deleteLater()
        self.snapshotChanged.emit()
