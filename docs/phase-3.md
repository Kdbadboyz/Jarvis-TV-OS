# Jarvis TV OS Phase 3

Jarvis remains a PySide6 launcher for Linux desktops. A bootable installer, device enrollment, centralized administration and managed system updates remain roadmap items. Nothing in the runtime requires a Codex Cloud instance.

## Platform and dependencies

| Scope | Requirements |
| --- | --- |
| Core launcher | Python 3.10+, PySide6 6.8 tested, Qt Quick Controls and a working desktop OpenGL or Qt software backend |
| X11 integration | EWMH window manager, libX11, xprop, xmodmap and xinput |
| Browser apps | Google Chrome or Chromium installed from a trusted distribution or browser vendor |
| Native package management | Flatpak and an already configured, official per-user Flathub remote |
| Media | mpv for fullscreen and player-managed resume, or xdg-open and a default desktop player |
| Gaming | Optional Moonlight Qt, Chiaki-ng, Steam, RetroArch or Greenlight, with Avahi utilities and daemon for Sunshine mDNS browsing |
| Live weather | HTTPS access to ipinfo.io, api.open-meteo.com and geocoding-api.open-meteo.com |

On Debian, install distribution packages for X11 tools and configure an isolated Python environment with `python -m venv .venv` and `.venv/bin/pip install -r requirements.txt`. The existing Arch/CachyOS installer uses distribution packages. Start with `python main.py` in the selected Python environment. Pure Wayland can render the launcher; global Menu handling and EWMH window management require X11.

Preferences stay in the device user's LauncherTV configuration. Browser applications use per-app Chromium profiles in a private directory. Sign-in, cookies and saved authentication stay with the browser. Jarvis does not receive passwords or tokens. Use HTTPS for authenticated servers. Keep the device account and browser profiles private.

## Entertainment compatibility

A browser tile means Jarvis can open the provider's official web entry point. It does not establish service access, login, subscription eligibility, playback or controller support. A browser window can render at 4K while the provider caps video at a lower resolution. Netflix currently lists up to 1080p for supported Chrome versions on Linux, subject to platform and service conditions. Chromium packages can differ in codec and Widevine support. Jarvis does not install CDMs, spoof browsers or alter DRM. Providers can change supported clients, plans and controls independently. Most desktop sites are pointer-oriented, and some may need a mouse or a remote configured to emit mouse input.

- [Netflix browser and Linux requirements](https://help.netflix.com/en/node/30081)
- [Google Widevine platform documentation](https://developers.google.com/widevine/drm/overview)
- [Flatpak per-user management](https://docs.flatpak.org/en/latest/using-flatpak.html)

App Center confirms each install, update and uninstall. It targets Flatpak's user scope for catalog packages. Installing an app requires the preconfigured official Flathub URL. Jarvis does not add repositories, run system package managers, request elevation or install the whole catalog. Native desktop applications can still be launched from the optional desktop view. Launch history records successful process starts or reactivation, not viewing activity.

## Gaming and media boundaries

Open **Apps → Roku remote → Add Roku** to save each TV by name and local IPv4 address. Find the address on the Roku TV under **Settings → Network → About**. Use **Check connection** to verify that the TV responds, then select that TV to send remote buttons, volume, HDMI input, or power-off commands. On newer Roku OS versions, enable **Settings → System → Advanced system settings → Control by mobile apps** if connection checks succeed but buttons are rejected. HDMI controls depend on the inputs available on the TV. See the [Roku External Control Protocol documentation](https://developer.roku.com/dev/docs/external-control-api).

- Sunshine endpoints can be discovered via Avahi and added manually. The reachability check tests TCP port 47989 and never marks a stream active. Moonlight handles the pairing PIN, stream authentication and controller input. Its client CLI accepts per-device resolution, FPS and bitrate. Wake-on-LAN sends a local broadcast on explicit request. Network hardware and host firmware determine whether it succeeds.
- Chiaki-ng, Steam, Greenlight and RetroArch handle device/account setup in their clients. Xbox Cloud Gaming and GeForce NOW are official browser shortcuts. Jarvis has no verified console or cloud session status without those clients and accounts.
- Mount USB drives and SMB/NFS shares via the host OS, then add their mounted folders. The index runs in a worker, classifies common file extensions, and recognizes TV/Season folders and adjacent JPG, PNG or WebP artwork. It is capped at 600 files per scan. Jarvis does not mount shares or handle share credentials. Plex and Jellyfin open in the browser/client. They retain their own metadata and resume state. For local files, mpv manages saved playback position when installed; the generic desktop handoff keeps only an opened-items list.
- The existing labels for unavailable system integrations remain intentional. The Advanced dashboard reads Linux counters; GPU and temperature remain unavailable.
- Moonlight argument reference: [upstream command-line parser](https://github.com/moonlight-stream/moonlight-qt/blob/master/app/cli/commandlineparser.cpp).

## Verification

`tests/phase3_render.py` uses an isolated test HOME and Qt Quick software rendering. Provide a Qt offscreen screen config using `QT_QPA_PLATFORM=offscreen:configfile=/path/screen.json` and a test directory with a movie, a `TV Shows` subdirectory and a music file in `JARVIS_MEDIA_FIXTURE`. Set `JARVIS_SCREENSHOTS` to an existing output directory for visual artifacts. The script uses live weather and labels fictional gaming devices as fixtures. Run again with the same HOME and `JARVIS_RESTART=1` for persistence checks. No physical playback, console, gamepad or DRM claims follow from rendering the UI.
