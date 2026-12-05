"""Read-only Linux system metrics for the advanced dashboard."""
import os
import platform
import shutil
from pathlib import Path

from PySide6.QtCore import QObject, Slot


def read(path):
    try:
        return Path(path).read_text().strip()
    except OSError:
        return ""


class SystemStatus(QObject):
    def __init__(self):
        super().__init__()
        self._previous_cpu = None

    @Slot(result="QVariantMap")
    def sample(self):
        cpuinfo = read("/proc/cpuinfo")
        model = next((line.partition(":")[2].strip() for line in cpuinfo.splitlines()
                      if line.startswith("model name")), platform.machine())
        cpu = None
        first = read("/proc/stat").splitlines()
        if first and first[0].startswith("cpu "):
            counters = list(map(int, first[0].split()[1:9]))
            if len(counters) >= 5:
                total, idle = sum(counters), counters[3] + counters[4]
                if self._previous_cpu:
                    prev_total, prev_idle = self._previous_cpu
                    if total > prev_total:
                        cpu = max(0, min(100, round(100 * (1 - (idle - prev_idle) / (total - prev_total)))))
                self._previous_cpu = total, idle

        mem = {}
        for line in read("/proc/meminfo").splitlines():
            name, _, value = line.partition(":")
            if name in ("MemTotal", "MemAvailable"):
                mem[name] = int(value.split()[0]) / 2**20
        total_ram = mem.get("MemTotal")
        used_ram = max(0, min(total_ram, total_ram - mem["MemAvailable"])) if total_ram and "MemAvailable" in mem else None
        try:
            disk = shutil.disk_usage(Path.home())
        except OSError:
            disk = None
        uptime = read("/proc/uptime").split()
        hours, minutes = divmod(int(float(uptime[0])) // 60, 60) if uptime else (None, None)

        return {
            "processor": model or "Unavailable", "cores": os.cpu_count(),
            "architecture": platform.machine(), "kernel": platform.release(),
            "hardware": read("/sys/class/dmi/id/product_name") or "Unavailable",
            "os": platform.freedesktop_os_release().get("PRETTY_NAME", "Linux") if Path("/etc/os-release").exists() else "Linux",
            "cpu": cpu, "ramUsed": used_ram, "ramTotal": total_ram,
            "diskUsed": disk.used / 2**30 if disk else None,
            "diskTotal": disk.total / 2**30 if disk else None,
            "uptime": f"{hours}h {minutes}m" if hours is not None else "Unavailable",
        }
