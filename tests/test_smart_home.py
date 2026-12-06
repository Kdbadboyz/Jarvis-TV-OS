import json
import os
import unittest
from unittest.mock import patch

from PySide6.QtCore import QCoreApplication, QUrl
from PySide6.QtNetwork import QHostAddress
from PySide6.QtTest import QTest
from PySide6.QtWebSockets import QWebSocketServer

from backend.home_assistant import HomeAssistant
from backend.smart_home import HomeEvents, SmartHome


class Preferences:
    def __init__(self):
        self.saved = {}

    def entries(self, key):
        return self.saved.get(key, [])

    def save_entries(self, key, value):
        self.saved[key] = value


class SmartHomeTest(unittest.TestCase):
    def test_authenticated_events_refresh_rooms_and_reconnect(self):
        app = QCoreApplication.instance() or QCoreApplication([])
        server = QWebSocketServer("fixture", QWebSocketServer.SslMode.NonSecureMode)
        self.assertTrue(server.listen(QHostAddress(QHostAddress.SpecialAddress.LocalHost), 0))
        peers = []

        def connect_peer():
            peer = server.nextPendingConnection()
            peers.append(peer)

            def receive(raw):
                message = json.loads(raw)
                if message["type"] == "auth":
                    self.assertEqual(message["access_token"], "fixture-token")
                    peer.sendTextMessage('{"type":"auth_ok"}')
                elif message["type"] == "subscribe_events":
                    peer.sendTextMessage(json.dumps({"type": "result", "id": message["id"], "success": True}))

            peer.textMessageReceived.connect(receive)
            peer.sendTextMessage('{"type":"auth_required"}')

        server.newConnection.connect(connect_peer)
        env = {"JARVIS_HA_URL": f"http://127.0.0.1:{server.serverPort()}", "JARVIS_HA_TOKEN": "fixture-token"}
        with patch.dict(os.environ, env):
            connection = HomeAssistant()
        events = HomeEvents(connection)
        events._retry.setInterval(50)
        prefs = Preferences()

        def wait(condition):
            for _ in range(120):
                if condition():
                    return
                QTest.qWait(10)
            self.fail("Expected Home Assistant state change")

        with patch.object(connection, "refresh_from_event") as refresh, patch.object(connection, "setActive"):
            home = SmartHome(prefs, connection, events)
            home.setActive(True)
            wait(lambda: events.state == "Connected")
            refresh.reset_mock()
            peers[-1].sendTextMessage(json.dumps({"type": "event", "id": 1, "event": {
                "event_type": "state_changed", "data": {"entity_id": "light.desk", "new_state": {"state": "on"}},
            }}))
            wait(lambda: refresh.called)
            peers[-1].close()
            wait(lambda: len(peers) == 2 and events.state == "Connected")
            events.stop()
        server.close()

    def test_doorbell_dedup_quiet_and_room_preferences(self):
        app = QCoreApplication.instance() or QCoreApplication([])
        connection = HomeAssistant()
        events = HomeEvents(connection)
        prefs = Preferences()
        home = SmartHome(prefs, connection, events)
        home.toggleRoom("den")
        self.assertEqual(home.pinnedRooms, ["den"])
        home.save("binary_sensor.doorbell", "camera.entry", True, False)
        ring = {"entity_id": "binary_sensor.doorbell", "old_state": {"state": "off"}, "new_state": {"state": "on"}}
        seen = []
        home.notificationChanged.connect(lambda: seen.append(home.notification))
        events.eventReceived.emit("state_changed", ring)
        events.eventReceived.emit("state_changed", ring)
        self.assertEqual(seen, ["camera.entry"])
        home.dismiss()
        self.assertEqual(home.notification, "")
        home.save("binary_sensor.doorbell", "camera.entry", True, True)
        with patch("backend.smart_home.time.monotonic", return_value=home._last_ring + 10):
            events.eventReceived.emit("state_changed", ring)
        self.assertEqual(home.notification, "")
        home.save("doorbell_press", "camera.entry", True, False)
        with patch("backend.smart_home.time.monotonic", return_value=home._last_ring + 10):
            events.eventReceived.emit("doorbell_press", {})
        self.assertEqual(home.notification, "camera.entry")
        home._expire.setInterval(20)
        home._expire.start()
        QTest.qWait(45)
        self.assertEqual(home.notification, "")
