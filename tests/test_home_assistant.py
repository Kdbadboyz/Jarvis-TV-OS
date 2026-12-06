import json
import os
import threading
import unittest
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from unittest.mock import patch

from PySide6.QtCore import QCoreApplication
from PySide6.QtTest import QTest

from backend.home_assistant import HomeAssistant, room_inventory
from backend.smart_home import HomeEvents, SmartHome

LIGHT = {"entity_id": "light.lamp", "name": "Lamp", "state": "on", "brightness": 128,
         "area_id": "den", "area_name": "Den", "color_modes": ["brightness"]}
SCENE = {"entity_id": "scene.movie", "name": "Movie", "state": "unknown", "area_id": "den", "area_name": "Den"}
SWITCH_LIGHT = {"entity_id": "light.porch", "state": "off", "color_modes": ["onoff"]}


class RoomsTest(unittest.TestCase):
    def test_room_mapping_and_capabilities(self):
        rooms, states = room_inventory([LIGHT, SCENE, SWITCH_LIGHT, {"entity_id": "lock.door"}])
        self.assertEqual([room["name"] for room in rooms], ["Den", "Unassigned"])
        self.assertEqual(rooms[0]["scenes"][0]["id"], "scene.movie")
        self.assertEqual(states["light.lamp"]["brightness"], 50)
        self.assertTrue(states["scene.movie"]["available"])
        self.assertFalse(states["light.porch"]["dimmable"])
        self.assertNotIn("lock.door", states)

    def test_rest_actions_refresh_reported_state_and_disable_on_failure(self):
        app = QCoreApplication.instance() or QCoreApplication([])
        calls = []
        light = dict(LIGHT)
        fixture = {"code": 200}

        class Handler(BaseHTTPRequestHandler):
            def do_POST(self):
                data = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
                calls.append((self.path, data, self.headers.get("Authorization")))
                result = []
                if self.path == "/api/template":
                    result = [light, SCENE, SWITCH_LIGHT]
                elif self.path.endswith("turn_off"):
                    light["state"] = "off"
                elif "brightness_pct" in data:
                    light["brightness"] = round(data["brightness_pct"] * 255 / 100)
                self.send_response(fixture["code"])
                if fixture["code"] == 302:
                    self.send_header("Location", "/must-not-follow")
                self.end_headers()
                self.wfile.write(json.dumps(result).encode())

            def log_message(self, *args):
                pass

        with ThreadingHTTPServer(("127.0.0.1", 0), Handler) as server:
            worker = threading.Thread(target=server.serve_forever, daemon=True)
            worker.start()
            try:
                with patch.dict(os.environ, JARVIS_HA_URL=f"http://127.0.0.1:{server.server_port}",
                                JARVIS_HA_TOKEN="fixture-token"):
                    client = HomeAssistant()

                def complete():
                    for _ in range(80):
                        if not client.busy:
                            return
                        QTest.qWait(10)
                    self.fail("Home Assistant client did not finish")

                client.refresh()
                complete()
                self.assertTrue(client.online)
                client.dim("light.porch", 10)
                self.assertFalse(client.busy)
                client.dim("light.lamp", 10)
                complete()
                self.assertEqual(calls[1][:2], ("/api/services/light/turn_on", {"entity_id": "light.lamp", "brightness_pct": 60}))
                self.assertEqual(client.entities["light.lamp"]["brightness"], 60)
                client.toggle("light.lamp")
                complete()
                self.assertFalse(client.entities["light.lamp"]["on"])
                client.activateScene("scene.movie")
                complete()
                self.assertEqual(calls[-2][:2], ("/api/services/scene/turn_on", {"entity_id": "scene.movie"}))
                fixture["code"] = 401
                client.refresh()
                complete()
                self.assertFalse(client.online)
                self.assertIn("denied access", client.status)
                client.toggle("light.lamp")
                self.assertFalse(client.busy)
                fixture["code"] = 302
                client.refresh()
                complete()
                self.assertIn("redirected", client.status)
                self.assertEqual(calls[-1][0], "/api/template")
                fixture["code"] = 200
                events = HomeEvents(client)
                config = unittest.mock.Mock()
                config.entries.return_value = {}
                home = SmartHome(config, client, events)
                with patch.object(events, "configure"):
                    home.setActive(True)
                    complete()
                    self.assertTrue(client.online)
                    light["state"] = "on"
                    events.eventReceived.emit("state_changed", {"entity_id": "light.lamp"})
                    for _ in range(120):
                        if client.entities["light.lamp"]["on"]:
                            break
                        QTest.qWait(10)
                    self.assertTrue(client.entities["light.lamp"]["on"])
                    home.setActive(False)
                self.assertTrue(all(auth == "Bearer fixture-token" for _, _, auth in calls))
            finally:
                server.shutdown()
                worker.join()
