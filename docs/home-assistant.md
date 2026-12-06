# Smart Home and Security

Open **Smart Home** from the TV navigation. **Rooms** lists lights and scenes by Home Assistant area. Pin a room to open it directly from Smart Home. Lights without an area appear in Unassigned. Use the toggle or adjust a lit, dimmable light with a reported brightness in 10-point steps. Scenes use Home Assistant's scene activation service.

Open **Settings → Home Assistant** for connection and doorbell setup. Set `JARVIS_HA_URL` to the final base URL used by the TV, such as `https://homeassistant.example.net`, and `JARVIS_HA_TOKEN` to a long-lived access token with access to the intended entities, services and event subscriptions. Supply these through a private environment outside the checkout, such as a user service's permission-restricted environment file. Restart Jarvis after changing them. Use HTTPS with a certificate trusted by the TV. HTTP exposes the token to observers on the network.

Room state refreshes after light and scene events and commands. A 12-second REST poll backs up the event subscription while Smart Home is open. REST requests time out after eight seconds and redirects are disabled. Cached controls are disabled when a refresh fails until a request succeeds.

## Cameras

**Smart Home → Cameras** groups configured camera entities by room and shows entity availability. Select a camera for a larger snapshot. Refresh requests a new snapshot through Home Assistant's authenticated camera proxy. Images are kept in memory.

**Start live view** attempts Home Assistant's authenticated MJPEG proxy. Jarvis displays Live after decoding a frame. Unsupported responses, playback failures and stalled feeds return to snapshots. Cameras exposing only HLS or WebRTC, and cameras without a working MJPEG proxy, use snapshots. Audio is unavailable.

## Doorbell

In **Settings → Home Assistant**, enter a camera entity ID and a matching trigger. Use a binary sensor that changes from off to on, a Home Assistant event entity that updates on each press, or a named event type dedicated to the doorbell. Enable the overlay and save. Quiet mode suppresses doorbell alerts.

Jarvis groups repeats within eight seconds and dismisses the alert after 15 seconds. **View** opens the camera detail and **Dismiss** returns focus. An alert that arrives while another app has focus can appear when Jarvis regains focus before the alert expires. Jarvis leaves the active app in the foreground. A fullscreen app or compositor can prevent Jarvis from being visible until the user returns to it. Each installation should verify the trigger and camera proxy with its actual Home Assistant and doorbell integration.
