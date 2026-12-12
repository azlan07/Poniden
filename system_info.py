import os
import shutil
import socket
import subprocess
import time
from pathlib import Path

from PySide6.QtCore import QObject, Property, Signal, Slot
from PySide6.QtGui import QGuiApplication


def read_text(path):
    try:
        return Path(path).read_text()
    except OSError:
        return ""


def read_local_ip():
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as sock:
            sock.settimeout(0.2)
            sock.connect(("1.1.1.1", 80))
            ip = sock.getsockname()[0]
            if ip and not ip.startswith("127."):
                return ip
    except OSError:
        pass
    try:
        out = subprocess.check_output(
            ["ip", "-4", "-o", "addr", "show", "scope", "global"],
            text=True, timeout=0.6, stderr=subprocess.DEVNULL,
        )
        for line in out.splitlines():
            parts = line.split()
            if len(parts) >= 4 and parts[2] == "inet":
                return parts[3].split("/", 1)[0]
    except (OSError, subprocess.SubprocessError):
        pass
    return ""


def read_wifi_info(physical_ifaces):
    wireless_ifaces = [name for name in physical_ifaces if (Path("/sys/class/net") / name / "wireless").exists()]
    for iface in wireless_ifaces:
        try:
            out = subprocess.check_output(
                ["iw", "dev", iface, "link"],
                text=True, timeout=0.6, stderr=subprocess.DEVNULL,
            )
            if "Connected to" in out:
                ssid = ""
                signal = None
                band = ""
                for row in out.splitlines():
                    line = row.strip()
                    if line.startswith("SSID:"):
                        ssid = line.partition(":")[2].strip()
                    elif line.startswith("signal:"):
                        val = line.split()[1]
                        if val.lstrip("-").isdigit():
                            dbm = int(val)
                            signal = max(0, min(100, 2 * (dbm + 100)))
                    elif line.startswith("freq:"):
                        try:
                            freq = float(line.split()[1])
                            band = "6 GHz" if freq >= 5900 else "5 GHz" if freq >= 4900 else "2.4 GHz"
                        except (ValueError, IndexError):
                            pass
                if ssid:
                    return {"connected": True, "type": "wifi", "ssid": ssid, "signal": signal, "iface": iface, "band": band}
        except (OSError, subprocess.SubprocessError):
            pass

    # Fallback via nmcli
    try:
        out = subprocess.check_output(
            ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION", "dev"],
            text=True, timeout=0.6, stderr=subprocess.DEVNULL,
        )
        for line in out.splitlines():
            parts = line.split(":", 2)
            if len(parts) == 3 and parts[1] == "connected":
                if parts[0] == "wifi" and parts[2]:
                    return {"connected": True, "type": "wifi", "ssid": parts[2], "signal": None,
                            "iface": wireless_ifaces[0] if wireless_ifaces else "wlan", "band": ""}
                if parts[0] == "ethernet":
                    return {"connected": True, "type": "ethernet", "ssid": parts[2] or "Ethernet",
                            "signal": None, "iface": "eth", "band": "Kabel"}
    except (OSError, subprocess.SubprocessError):
        pass

    return {"connected": False, "type": "offline", "ssid": "Tidak terhubung", "signal": None, "iface": "", "band": ""}


class SystemInfo(QObject):
    changed = Signal()

    def __init__(self):
        super().__init__()
        self.snapshot = {}
        self.previous = None
        self.last_net_meta = float("-inf")
        self.cached_wifi = {"connected": False, "type": "offline", "ssid": "Tidak terhubung", "signal": None, "iface": "", "band": ""}
        self.cached_ip = ""
        self.kernel = os.uname().release
        vendor = read_text("/sys/class/dmi/id/sys_vendor").strip()
        model = read_text("/sys/class/dmi/id/product_version").strip()
        if not model or model in {"1.0", "Default string", "To be filled by O.E.M."}:
            model = read_text("/sys/class/dmi/id/product_name").strip()
        self.device = " ".join(part for part in (vendor, model) if part) or "Perangkat Linux"
        self.processor = next((row.partition(":")[2].strip() for row in read_text("/proc/cpuinfo").splitlines()
                               if row.startswith("model name")), "CPU Linux")

    @Property(str, constant=True)
    def deviceName(self):
        return self.device

    @Property(str, constant=True)
    def processorName(self):
        return self.processor

    @Property("QVariantMap", notify=changed)
    def view(self):
        return self.snapshot

    @Slot(str)
    def copyText(self, text):
        if text:
            clipboard = QGuiApplication.clipboard()
            if clipboard is not None:
                clipboard.setText(text)

    @Slot()
    def resetSample(self):
        self.previous = None
        self.last_net_meta = float("-inf")
        self.refresh()

    @Slot()
    def refresh(self):
        clock = time.monotonic()
        cpu_line = read_text("/proc/stat").splitlines()
        ticks = [int(value) for value in cpu_line[0].split()[1:9]] if cpu_line else [0] * 8
        total, idle = sum(ticks), sum(ticks[3:5])
        memory = {row.split(":")[0]: int(row.split()[1]) for row in
                  read_text("/proc/meminfo").splitlines() if row.startswith(("MemTotal:", "MemAvailable:"))}
        mem_total = memory.get("MemTotal", 0)
        mem_used = max(0, mem_total - memory.get("MemAvailable", mem_total))
        disk = shutil.disk_usage("/")
        counters = {}
        physical_ifaces = []
        for row in read_text("/proc/net/dev").splitlines()[2:]:
            name, _, values = row.partition(":")
            clean_name = name.strip()
            if (Path("/sys/class/net") / clean_name / "device").exists():
                fields = values.split()
                counters[clean_name] = (int(fields[0]), int(fields[8]))
                physical_ifaces.append(clean_name)

        if clock - self.last_net_meta >= 6.0:
            self.cached_wifi = read_wifi_info(physical_ifaces)
            self.cached_ip = read_local_ip()
            self.last_net_meta = clock

        cpu = down = up = 0
        sampled = self.previous is not None and bool(cpu_line)
        if self.previous:
            then, old_total, old_idle, old_counters = self.previous
            if total > old_total:
                cpu = 100 * (1 - (idle - old_idle) / (total - old_total))
            for name in counters.keys() & old_counters.keys():
                elapsed = max(0.001, clock - then)
                down += max(0, counters[name][0] - old_counters[name][0]) / elapsed
                up += max(0, counters[name][1] - old_counters[name][1]) / elapsed
        self.previous = clock, total, idle, counters

        temperatures = []
        sensor_name = ""
        for sensor in Path("/sys/class/hwmon").glob("hwmon*"):
            name = read_text(sensor / "name").strip()
            if name in {"coretemp", "k10temp", "zenpower", "cpu_thermal"}:
                for probe in sensor.glob("temp*_input"):
                    value = read_text(probe).strip()
                    if value.lstrip("-").isdigit():
                        temperatures.append(int(value) / 1000)
                        if not sensor_name:
                            sensor_name = name

        snapshot = {
            "cpu": round(max(0, min(100, cpu))),
            "threads": os.cpu_count() or 0,
            "memory": round(100 * mem_used / mem_total) if mem_total else 0,
            "memoryUsed": mem_used / 1024**2,
            "memoryTotal": mem_total / 1024**2,
            "disk": round(100 * disk.used / disk.total) if disk.total else 0,
            "diskFree": disk.free / 1024**3,
            "down": round(down),
            "up": round(up),
            "networkAvailable": bool(counters),
            "wifiConnected": self.cached_wifi["connected"],
            "wifiType": self.cached_wifi["type"],
            "wifiSsid": self.cached_wifi["ssid"],
            "wifiSignal": self.cached_wifi["signal"],
            "wifiBand": self.cached_wifi["band"],
            "wifiIface": self.cached_wifi["iface"],
            "localIp": self.cached_ip,
            "temperature": round(max(temperatures)) if temperatures else None,
            "sensorName": sensor_name or "hwmon",
            "sampled": sampled,
            "kernel": self.kernel,
            "uptime": int(time.clock_gettime(time.CLOCK_BOOTTIME)) // 60,
        }
        if snapshot != self.snapshot:
            self.snapshot = snapshot
            self.changed.emit()
