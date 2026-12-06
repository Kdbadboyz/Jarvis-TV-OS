# Home Assistant rooms

Open Settings → Room controls. Assign lights and scenes to areas in Home Assistant. Entities without an area appear in Unassigned. The launcher can toggle available lights and adjust a lit, dimmable light with a reported brightness in 10-point steps. Scenes use Home Assistant's scene activation service.

Set `JARVIS_HA_URL` to the final base URL used by the TV, such as `https://homeassistant.example.net`. Set `JARVIS_HA_TOKEN` to a long-lived access token with permission to render templates and control the intended entities. Supply these through the launcher's private environment outside the checkout, such as a user service's permission-restricted environment file. Restart Jarvis after changing them. Tokens are neither persisted by Jarvis nor displayed in the UI. For encrypted transport, use HTTPS with a certificate trusted by the TV. HTTP sends the token in cleartext and should only be used in a trusted local test setup.

Room inventory uses the Home Assistant template API. Actions use the light and scene REST services, then re-read server state. The room page refreshes every 12 seconds while open. Requests use an eight-second timeout and do not follow redirects. Cached controls are disabled after a failed request until a refresh succeeds.

## Cameras

Open Settings → Cameras. Jarvis sorts cameras by their reported area and shows availability from Home Assistant entity state. Select a camera for a larger, on-demand still image and refresh it as needed. Snapshots use Home Assistant's authenticated `/api/camera_proxy/<entity_id>` endpoint. Images stay in memory and are cleared when leaving the detail view. The camera console uses the same private environment variables as room controls.

If Home Assistant advertises stream support, the detail page identifies that capability separately from the snapshot. Jarvis currently renders still images through REST. Home Assistant live video uses separate MJPEG or negotiated streaming endpoints and depends on the camera integration. Camera inventory, snapshot access, and stream availability can differ for the same entity.
