"""Read-only indexing of local, removable and OS-mounted media folders."""
import os
from pathlib import Path

KINDS = {
    **dict.fromkeys((".mp4", ".mkv", ".mov", ".avi", ".webm", ".m4v", ".mpeg", ".ts"), "Movies"),
    **dict.fromkeys((".mp3", ".flac", ".ogg", ".opus", ".wav", ".m4a", ".aac"), "Music"),
}
ART = (".jpg", ".png", ".webp")


def scan_sources(sources):
    result, errors = {}, []
    for source in sources:
        root = Path(source).expanduser()
        try:
            if not root.is_dir():
                raise OSError("Missing folder")
        except OSError:
            errors.append(str(root))
            continue

        def failed(error):
            errors.append(str(error.filename or root))

        for folder, dirs, files in os.walk(root, onerror=failed):
            dirs[:] = sorted(directory for directory in dirs if not directory.startswith("."))
            parent = Path(folder)
            for filename in sorted(files):
                file = parent / filename
                kind = KINDS.get(file.suffix.lower())
                if not kind or filename.startswith("."):
                    continue
                try:
                    if not file.is_file():
                        continue
                    local = file.resolve()
                    sidecar = next((candidate for ext in ART if (candidate := file.with_suffix(ext)).is_file()), None)
                    if not sidecar and kind == "Music":
                        sidecar = next((cover for name in ("cover", "folder", "album") for ext in ART
                                        if (cover := parent / (name + ext)).is_file()), None)
                    if kind == "Movies" and any(name.casefold() in ("tv", "shows", "series", "television", "tv shows")
                                               or name.casefold().startswith("season ")
                                               for name in (*file.relative_to(root).parts[:-1], root.name)):
                        kind = "TV shows"
                    result[str(local)] = {"name": file.stem, "path": str(local), "kind": kind,
                                          "artwork": sidecar.resolve().as_uri() if sidecar else "", "source": str(root)}
                except (OSError, RuntimeError):
                    errors.append(str(file))
                if len(result) >= 600:
                    return list(result.values()), errors, True
    return sorted(result.values(), key=lambda item: item["name"].casefold()), errors, False


def resume_position(path):
    """Return the mpv watch-later position in seconds, when available."""
    from hashlib import md5
    import math

    identifier = md5(os.fsencode(path), usedforsecurity=False).hexdigest()
    homes = [
        os.environ.get("XDG_STATE_HOME") or str(Path.home() / ".local" / "state"),
        os.environ.get("XDG_CONFIG_HOME") or str(Path.home() / ".config"),
    ]
    for home in homes:
        for key in (identifier.upper(), identifier):
            try:
                resume = Path(home) / "mpv" / "watch_later" / key
                with resume.open(encoding="utf-8", errors="replace") as stream:
                    for line in stream.read(16384).splitlines():
                        if line.startswith("start="):
                            value = float(line[6:])
                            if math.isfinite(value) and value > 0:
                                return value
            except (OSError, ValueError):
                continue
    return 0


def probe_media(path):
    """Probe a selected local file only. Missing data is omitted."""
    import json
    import math
    import shutil
    import subprocess

    details = {"resume": resume_position(path)}
    executable = shutil.which("ffprobe")
    if not executable:
        return details
    try:
        result = subprocess.run(
            [executable, "-v", "error", "-protocol_whitelist", "file,pipe",
             "-show_entries", "format=duration:format_tags=title,artist,album,genre,date:"
             "stream=codec_name,codec_type,width,height", "-of", "json", path],
            timeout=5, capture_output=True, check=True,
        )
        probe = json.loads(result.stdout)
        duration = float(probe.get("format", {}).get("duration") or 0)
        if math.isfinite(duration) and duration > 0:
            details["duration"] = duration
        for key, value in probe.get("format", {}).get("tags", {}).items():
            if key.lower() in ("title", "artist", "album", "genre", "date"):
                details[key.lower()] = str(value)[:180]
        video = next((item for item in probe.get("streams", []) if item.get("codec_type") == "video"), {})
        if video.get("width") and video.get("height"):
            details["resolution"] = f'{video["width"]} × {video["height"]}'
    except (OSError, ValueError, subprocess.SubprocessError):
        pass
    return details
