import json
import os
import threading
import unittest
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from unittest.mock import patch

from PySide6.QtCore import QBuffer, QCoreApplication, QIODevice
from PySide6.QtGui import QImage
from PySide6.QtTest import QTest

from backend.cameras import Cameras, MjpegFrames, SnapshotProvider, camera_inventory
from backend.home_assistant import HomeAssistant


DEMO = [
    {"entity_id": "camera.porch", "name": "Porch", "room": "Outside", "state": "idle", "features": 2},
    {"entity_id": "camera.garage", "name": "Garage", "state": "unavailable", "features": 0},
]


class CameraTests(unittest.TestCase):
    def test_inventory_reports_capability_separately_from_availability(self):
        items = camera_inventory(DEMO + [{"entity_id": "light.lamp"}, {"entity_id": "camera.bad/path"}])
        self.assertEqual(len(items), 2)
        self.assertTrue(items[0]["streamAdvertised"])
        self.assertTrue(items[0]["available"])
        self.assertEqual(items[1]["room"], "Unassigned")
        self.assertFalse(items[1]["available"])

    def test_chunked_mjpeg_assembly(self):
        parser = MjpegFrames()
        self.assertEqual(parser.feed(b"--frame\r\n\xff"), [])
        self.assertEqual(parser.feed(b"\xd8frame\xff\xd9"), [b"\xff\xd8frame\xff\xd9"])

    def test_snapshot_and_failure_over_authenticated_connection(self):
        app = QCoreApplication.instance() or QCoreApplication([])
        image = QImage(16, 9, QImage.Format.Format_RGB32)
        image.fill(0xFF203040)
        buffer = QBuffer()
        self.assertTrue(buffer.open(QIODevice.OpenModeFlag.WriteOnly))
        self.assertTrue(image.save(buffer, "PNG"))
        fixture = {"body": bytes(buffer.data()), "code": 200, "mime": "image/png"}
        jpeg = QBuffer()
        self.assertTrue(jpeg.open(QIODevice.OpenModeFlag.WriteOnly))
        self.assertTrue(image.save(jpeg, "JPEG"))
        stream_open = threading.Event()
        close_stream = threading.Event()
        requests = []

        class Handler(BaseHTTPRequestHandler):
            def do_POST(self):
                data = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
                requests.append((self.path, self.headers["Authorization"], data))
                self.send_response(200)
                self.end_headers()
                self.wfile.write(json.dumps(DEMO).encode())

            def do_GET(self):
                requests.append((self.path, self.headers["Authorization"], None))
                if self.path.startswith("/api/camera_proxy_stream/") and stream_open.is_set():
                    self.send_response(200)
                    self.send_header("Content-Type", "multipart/x-mixed-replace; boundary=frame")
                    self.end_headers()
                    self.wfile.write(b"--frame\r\nContent-Type: image/jpeg\r\n\r\n" + bytes(jpeg.data()) + b"\r\n")
                    close_stream.wait(3)
                    return
                self.send_response(fixture["code"])
                self.send_header("Content-Type", fixture["mime"])
                self.end_headers()
                self.wfile.write(fixture["body"])

            def log_message(self, *_):
                pass

        with ThreadingHTTPServer(("127.0.0.1", 0), Handler) as server:
            worker = threading.Thread(target=server.serve_forever, daemon=True)
            worker.start()
            try:
                with patch.dict(os.environ, JARVIS_HA_URL=f"http://127.0.0.1:{server.server_port}",
                                JARVIS_HA_TOKEN="fixture-token"):
                    connection = HomeAssistant()
                provider = SnapshotProvider()
                cameras = Cameras(connection, provider)

                def wait(property_name):
                    for _ in range(120):
                        if not getattr(cameras, property_name):
                            return
                        QTest.qWait(10)
                    self.fail(f"Timed out waiting for {property_name}")

                cameras.refresh()
                wait("loading")
                self.assertIn("states.camera", requests[0][2]["template"])
                self.assertNotIn("entity_picture", requests[0][2]["template"])
                cameras.openCamera("camera.garage")
                self.assertIn("unavailable", cameras.snapshotStatus.lower())
                self.assertEqual(len(requests), 1)
                cameras.openCamera("camera.porch")
                wait("snapshotLoading")
                self.assertEqual(requests[-1][:2], ("/api/camera_proxy/camera.porch", "Bearer fixture-token"))
                self.assertEqual(cameras.snapshotUrl, "image://ha-snapshot/1")
                self.assertEqual(provider.image.size(), image.size())
                cameras.startLive()  # This fixture returns a still at the live endpoint.
                wait("liveLoading")
                wait("snapshotLoading")
                self.assertFalse(cameras.live)
                self.assertIn("Live view unavailable", cameras.snapshotStatus)
                self.assertTrue(cameras.snapshotUrl)
                self.assertIn("/api/camera_proxy_stream/camera.porch", [call[0] for call in requests])
                stream_open.set()
                cameras.startLive()
                wait("liveLoading")
                self.assertTrue(cameras.live)
                self.assertEqual(provider.image.size(), image.size())
                cameras.stopLive()
                close_stream.set()
                wait("snapshotLoading")
                self.assertFalse(cameras.live)
                self.assertTrue(cameras.snapshotUrl)
                cameras.closeCamera()
                self.assertTrue(provider.image.isNull())
                self.assertEqual(cameras.snapshotUrl, "")
                fixture["code"] = 401
                cameras.openCamera("camera.porch")
                wait("snapshotLoading")
                self.assertIn("denied access", cameras.snapshotStatus)
                fixture.update(code=200, body=b"<html>not a snapshot</html>", mime="text/html")
                cameras.refreshSnapshot()
                wait("snapshotLoading")
                self.assertIn("supported still image", cameras.snapshotStatus)
                self.assertFalse(cameras.snapshotUrl)
            finally:
                close_stream.set()
                server.shutdown()
                worker.join()
