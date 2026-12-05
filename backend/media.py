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
