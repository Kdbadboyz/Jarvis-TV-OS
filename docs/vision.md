# Jarvis TV

Jarvis TV is intended to become a standalone Linux television OS for dedicated household PCs. The long-term distribution target is a bootable installer with centralized management and updates. The current product is a PySide6/QML launcher. Its primary interface should be approachable from a couch, with administration kept in a separate area.

## Experience

Home, Gaming, Media, Apps and Settings share a directional focus model. Hybrid emphasizes favorites, weather and time. Cinema emphasizes entertainment artwork and media. Horizon uses dashboard modules and leaves space for smart-home integrations. Layout, favorites, accent, wallpaper and motion preferences are stored on each device.

Gaming providers should distinguish client installation, device reachability, pairing and verified session state. Moonlight/Sunshine covers PCs and compatible VMs, with Chiaki-ng, Xbox Remote Play, Steam, cloud gaming and local retro gaming as additional paths. The installed client can handle pairing, controller mapping and stream settings until those capabilities are integrated directly.

Everyday settings cover display/audio, networking, accessories, personalization, preferences and updates. Administration covers hardware, performance, network configuration, services, diagnostics, logs, remote administration and developer controls. Future administration may be PIN protected. Device profiles, boot branding, an installation ISO and centrally managed configuration are future distribution work.

Reuse the launcher, X11 Menu listener, fullscreen logic, weather and desktop discovery. Keep artwork original or properly licensed and keep rendering suitable for older mini PCs. Validate all home styles and settings, directional input, persistence, app launching, fullscreen and weather at TV resolutions before release.

## Current UI assets and rollout

The alpine hero is original generated artwork stored as a compressed local WebP. Application icons come from the installed desktop theme. There are no runtime artwork downloads.

The first redesign release gives each device its own preferences and provides a Gaming Hub that hands off to installed clients. Presence, native pairing, centralized updates, OS provisioning and PIN-protected administration remain future work. Physical controllers need a platform mapping that emits directional and activation keys.

The refined Cinema and Media pages scan a user-selected local folder for supported videos. Matching JPG, PNG or WebP sidecars supply artwork, and the desktop's configured player opens the file. No viewing history or recommendation data is created. The theater artwork is original generated artwork stored locally as WebP. Jarvis line icons are drawn locally in QML.
