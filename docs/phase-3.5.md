# Phase 3.5 visual overhaul

- The eight 3840 × 2160 WebP wallpapers are separate original generated images. The source imagery was generated for Jarvis and resized or cropped to UHD. The home preview thumbnails are captures of Jarvis itself. The gaming studio and its device crops are original generated product imagery with no manufacturer logos. The bundled interface cue was synthesized for Jarvis.
- Branded app marks and attribution are documented in [brand-sources.md](brand-sources.md). Apps without a suitable mark show their names and a brand-colored or theme-colored tile. Existing artwork for Cinema and the alpine scene remains documented in the prior phase.
- Theme Gallery previews the current layout and can apply per-theme wallpaper overrides. The existing global wallpaper or slideshow remains the fallback before the bundled default. Automatic day/night uses Pearl from 07:00–18:59 local time and Obsidian otherwise. Applying a manual theme turns off the schedule.
- Ambient light and UI sounds are opt-in. The click cue uses `paplay` when installed and remains silent otherwise. Performance mode lowers the wallpaper decode size and disables transitions, focus scale, and ambient animation. Reduced motion disables animated effects while preserving focus outlines. No full-screen blur is used.
- Horizon widgets can be hidden and reordered from Personalization. Media details use optional `ffprobe` for local-file metadata. Resume indicators read actual mpv watch-later positions from its standard XDG state/config folders. Custom player paths and network-service playback remain managed by those players. Missing duration, artwork, or progress is left absent. For metadata, install the distribution's FFmpeg package. Phase 3 runtime and gaming dependencies remain in [phase-3.md](phase-3.md).
- The launcher continues to use installed browsers and applications for streaming, pairing, and playback. Browser authentication profiles, devices, local files, favorites, and App Center confirmation behavior retain the Phase 3 data model and entry points.

## Validation

Use `tests/phase35_render.py` with the same offscreen and isolated HOME setup described in [phase-3.md](phase-3.md). It exercises eight themes across Hybrid, Cinema and Horizon for the selected resolution, then captures the detail, gallery, and accessibility screens. It reports median `grabWindow()` time under Qt software rendering. The measurement does not establish display frame rate on television hardware.

Capture media and gaming fixture content only in an isolated profile. Playback with real accounts, physical game controllers, and hardware frame pacing still require a representative television PC.
