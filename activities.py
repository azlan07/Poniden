import json
import math
import time
from datetime import UTC, date, datetime, timedelta
from functools import lru_cache
from pathlib import Path
from uuid import uuid4

from PySide6.QtCore import QMimeData, QObject, Property, QSettings, QTimer, QUrl, Signal, Slot, Qt
from PySide6.QtGui import QDesktopServices, QDrag


CITIES = {
    "Jakarta": (-6.18, 106.83, 7),
    "Padang": (-0.947, 100.417, 7),
    "Bandung": (-6.92, 107.62, 7),
    "Surabaya": (-7.25, 112.75, 7),
    "Denpasar": (-8.65, 115.22, 8),
    "Makassar": (-5.15, 119.43, 8),
    "Jayapura": (-2.54, 140.72, 9),
}


@lru_cache(maxsize=16)
def prayer_times(day, city):
    # NOAA solar approximation, Indonesian twilight angles, and one shadow length for Asar.
    lat, lon, zone = CITIES[city]
    lat = math.radians(lat)
    angle = 2 * math.pi * (day.timetuple().tm_yday - 1) / 365
    c, s = math.cos, math.sin
    equation = 229.18 * (0.000075 + 0.001868*c(angle) - 0.032077*s(angle)
                         - 0.014615*c(2*angle) - 0.040849*s(2*angle))
    dec = (0.006918 - 0.399912*c(angle) + 0.070257*s(angle)
           - 0.006758*c(2*angle) + 0.000907*s(2*angle)
           - 0.002697*c(3*angle) + 0.00148*s(3*angle))
    noon = 720 - 4 * lon - equation + zone * 60

    def offset(altitude):
        ratio = (s(altitude) - s(lat)*s(dec)) / (c(lat)*c(dec))
        return 4 * math.degrees(math.acos(ratio))

    asar = math.atan(1 / (1 + math.tan(abs(lat - dec))))
    return [(name, round(minute + 2)) for name, minute in (
        ("Subuh", noon - offset(math.radians(-20))),
        ("Zuhur", noon),
        ("Asar", noon + offset(asar)),
        ("Magrib", noon + offset(math.radians(-0.833))),
        ("Isya", noon + offset(math.radians(-18))),
    )]


STALE_SECONDS = 300
BATTERY_LOW, BATTERY_CRITICAL = 15, 10  # percent
MARK_KINDS = ("kegiatan", "acara")  # date range, or one day with a reminder
REMIND_AT = "08:00"  # for events without their own time


def mark_due(mark):
    """When an event reminds: its first day at its own time."""
    return datetime.fromisoformat(f"{mark['start']}T{mark['time'] or REMIND_AT}").timestamp()


def valid_mark(mark):
    try:
        if not (isinstance(mark["title"], str) and mark["kind"] in MARK_KINDS
                and type(mark["notified"]) is bool and isinstance(mark["id"], str)):
            return False
        mark_due(mark)
        return date.fromisoformat(mark["start"]) <= date.fromisoformat(mark["end"])
    except (KeyError, TypeError, ValueError):
        return False

INT_RANGES = {
    "phase": (0, 2), "rounds": (0, 10**9), "focus_sessions": (0, 10**9),
    "focus_minutes": (1, 120), "break_minutes": (1, 60),
    "remaining": (0, 7200), "deadline": (0, 4_000_000_000),
    "fullscreen_mode": (0, 2), "bubble_x": (-1, 100_000), "bubble_y": (-1, 100_000),
}


def sanitize(saved, defaults):
    """Return (usable saved values, True if anything had to be dropped or repaired)."""
    if not isinstance(saved, dict):
        return {}, True
    clean = {key: saved[key] for key in defaults if key in saved}
    damaged = False
    for key, value in list(clean.items()):
        default = defaults[key]
        if key in INT_RANGES:
            low, high = INT_RANGES[key]
            valid = type(value) is int and low <= value <= high
        elif key == "city":
            valid = isinstance(value, str) and value in CITIES
        else:
            valid = type(value) is type(default)
        if not valid:
            del clean[key]
            damaged = True
    for mark in clean.get("marks", []):
        if isinstance(mark, dict) and mark.get("kind") == "libur":  # first name of "kegiatan"
            mark["kind"] = "kegiatan"
    if "tasks" in clean:
        tasks = []
        for task in clean["tasks"]:
            if not isinstance(task, dict) or not isinstance(task.get("title"), str):
                damaged = True
                continue
            due = task.get("due", 0)
            fixed = {**task, "due": due if type(due) is int and 0 <= due < 4_000_000_000 else 0,
                     "done": bool(task.get("done")), "notified": bool(task.get("notified"))}
            damaged |= fixed != task
            tasks.append(fixed)
        clean["tasks"] = tasks
    for key, valid_item in (
        ("notes", lambda n: isinstance(n, dict) and isinstance(n.get("id"), str) and isinstance(n.get("text"), str)),
        ("files", lambda path: isinstance(path, str)),
        ("marks", valid_mark),
    ):
        if key in clean:
            kept = [item for item in clean[key] if valid_item(item)]
            damaged |= len(kept) != len(clean[key])
            clean[key] = kept
    return clean, damaged


class Activities(QObject):
    changed = Signal()
    listsChanged = Signal()
    notesChanged = Signal()
    marksChanged = Signal()
    reminder = Signal(str, str)

    def __init__(self):
        super().__init__()
        self.settings = QSettings("Poni", "Activities")
        self.state = {
            "phase": 0, "rounds": 0, "focus_minutes": 25, "break_minutes": 5,
            "remaining": 1500, "deadline": 0, "files": [], "tasks": [], "notes": [], "marks": [],
            "focus_day": "", "focus_sessions": 0,
            "city": "Jakarta", "prayer_alerts": False, "last_prayer": "",
            "fullscreen_mode": 1, "bubble_mode": False, "bubble_x": -1, "bubble_y": -1,
            "adhan_subuh": "", "adhan_other": "", "small_notch": False, "show_eyes": True,
            "show_battery": True, "animate_notch": True, "theme": 0,
            "home_layout": 0, "eye_style": 0, "eye_size": 1, "eye_mood": 0,
            "media_fx": 0, "focus_volume": 100, "prayer_volume": 100,
        }
        raw = self.settings.value("data", "{}")
        try:
            saved = json.loads(raw)
        except (TypeError, ValueError):
            saved = None
        if isinstance(saved, dict) and "hide_fullscreen" in saved:  # setting from 0.3.1
            saved.setdefault("fullscreen_mode", 1 if saved["hide_fullscreen"] else 0)
        clean, damaged = sanitize(saved, self.state)
        self.state.update(clean)
        if damaged:
            # Keep the original so the next save cannot destroy it.
            self.settings.setValue(f"backup-{int(time.time())}", raw)
            self.settings.sync()
        for key in ("focus_volume", "prayer_volume"):
            value = self.state[key]
            if type(value) is not int or not 0 <= value <= 100:
                self.state[key] = 100
        for key, limit, default in (
            ("theme", 4, 0), ("eye_style", 6, 0),
            ("home_layout", 3, 0), ("eye_size", 3, 1), ("eye_mood", 5, 0), ("media_fx", 3, 0),
        ):
            value = self.state[key]
            if type(value) is not int or value not in range(limit):
                self.state[key] = default
        self.snapshot = {}
        self.last_battery_read = float("-inf")
        self.battery_warned = 0  # 1 = low, 2 = critical; reset by the charger
        self.last_shelf_read = float("-inf")
        self.shelf_paths = ()
        self.timer = QTimer(self)
        self.timer.timeout.connect(self.refresh)
        self.note_timer = QTimer(self, interval=500, singleShot=True)
        self.note_timer.timeout.connect(self.flushNotes)
        self.notes_dirty = False
        self.refresh(check_reminders=False)
        QTimer.singleShot(0, self.refresh)

    @Property("QVariantMap", notify=changed)
    def view(self):
        return self.snapshot

    @Property("QVariantList", notify=listsChanged)
    def shelfFiles(self):
        return self.snapshot["files"]

    @Property("QVariantList", notify=listsChanged)
    def todoItems(self):
        return self.snapshot["tasks"]

    @Property("QVariantList", notify=marksChanged)
    def marks(self):
        return self.state["marks"]

    @Slot(str, str, str, str, str, result=bool)
    def addMark(self, start, end, title, kind, clock):
        """start/end are yyyy-mm-dd; an acara is one day with an HH:MM reminder."""
        if kind == "acara":
            end = start
        clock = clock.strip() if kind == "acara" else ""
        if len(clock) == 4 and clock[1] == ":":
            clock = "0" + clock
        mark = {"id": uuid4().hex, "title": title.strip()[:80], "kind": kind, "start": start,
                "end": end, "time": clock, "notified": False}
        if not mark["title"] or len(clock) not in (0, 5) or not valid_mark(mark):
            return False
        # A range that is already over is history, not a reminder.
        mark["notified"] = end < date.today().isoformat()
        self.state["marks"] = sorted(self.state["marks"] + [mark], key=lambda m: (m["start"], m["time"]))
        self.save()
        self.marksChanged.emit()
        return True

    @Slot(str)
    def removeMark(self, mark_id):
        self.state["marks"] = [m for m in self.state["marks"] if m["id"] != mark_id]
        self.save()
        self.marksChanged.emit()

    def write(self):
        self.note_timer.stop()
        self.notes_dirty = False
        self.settings.setValue("data", json.dumps(self.state))
        self.settings.sync()

    def save(self):
        self.write()
        self.refresh()

    @Slot()
    def flushNotes(self):
        if self.notes_dirty:
            self.write()
            self.notesChanged.emit()

    @Slot(str, result=str)
    def noteText(self, note_id):
        return next((note["text"] for note in self.state["notes"] if note["id"] == note_id), "")

    def advance(self, completed=False):
        s = self.state
        if s["phase"] == 0:
            if completed:
                today = date.today().isoformat()
                if s["focus_day"] != today:
                    s.update(focus_day=today, focus_sessions=0)
                s["focus_sessions"] += 1
                s["rounds"] += 1
            s["phase"] = 2 if completed and s["rounds"] % 4 == 0 else 1
        else:
            s["phase"] = 0
        s["remaining"] = self.phase_seconds()
        s["deadline"] = 0

    def phase_seconds(self):
        s = self.state
        return (s["focus_minutes"], s["break_minutes"], s["break_minutes"] * 3)[s["phase"]] * 60

    @Slot()
    def refreshBattery(self):
        self.refresh(refresh_battery=True)

    def refresh(self, check_reminders=True, refresh_battery=False):
        s = self.state
        now = int(time.time())
        alerts = []
        if check_reminders and s["deadline"] and now - s["deadline"] > STALE_SECONDS:
            # Expired long ago (app closed or suspended): no alarm, no session counted.
            if s["phase"]:
                self.advance()
            else:
                s["deadline"], s["remaining"] = 0, self.phase_seconds()
            self.write()
        if check_reminders and s["deadline"] and now >= s["deadline"]:
            was_focus = s["phase"] == 0
            self.advance(completed=True)
            if was_focus:
                s["deadline"] = now + s["remaining"]
            alerts.append(("Fokus", "Waktunya istirahat." if was_focus else "Jeda selesai. Siap fokus lagi?"))
        for task in s["tasks"] if check_reminders else ():
            if task["due"] and not task["done"] and not task["notified"] and task["due"] <= now:
                task["notified"] = True
                alerts.append(("To-do", task["title"]))

        for mark in s["marks"] if check_reminders else ():
            if mark["kind"] == "acara" and not mark["notified"] and mark_due(mark) <= now:
                mark["notified"] = True
                # Past events (app was closed for days) stay quiet.
                if mark["end"] >= date.today().isoformat():
                    alerts.append(("Acara", mark["title"]))
                else:
                    self.write()

        today = date.today().isoformat()
        city = s["city"]
        city_now = datetime.now(UTC) + timedelta(hours=CITIES[city][2])
        city_day = city_now.date()
        minute_now = city_now.hour * 60 + city_now.minute
        prayers = prayer_times(city_day, city)
        for name, minute in prayers:
            key = f"{city}/{city_day}/{name}"
            if check_reminders and s["prayer_alerts"] and minute == minute_now and s["last_prayer"] != key:
                s["last_prayer"] = key
                alerts.append((f"Salat:{name}", f"Waktunya {name} di {city}."))

        remaining = max(0, s["deadline"] - now) if s["deadline"] else s["remaining"]
        clock = time.monotonic()
        if refresh_battery or clock - self.last_battery_read >= 15:
            battery_label, battery_pct, battery_charging = self.battery_info()
            self.last_battery_read = clock
        else:
            battery_label = self.snapshot["battery"]
            battery_pct = self.snapshot["batteryPercent"]
            battery_charging = self.snapshot["batteryCharging"]
        if check_reminders:
            level = 0
            if not battery_charging and 0 <= battery_pct <= BATTERY_LOW:
                level = 2 if battery_pct <= BATTERY_CRITICAL else 1
            if level > self.battery_warned:
                alerts.append((("Baterai:lemah", "Baterai:kritis")[level - 1],
                               f"Sisa {battery_pct}%. {'Colok charger sekarang.' if level == 2 else 'Siapkan charger.'}"))
                self.battery_warned = level
            elif battery_charging or battery_pct > BATTERY_LOW:
                self.battery_warned = 0

        next_task = min((task["due"] for task in s["tasks"]
                         if not task["done"] and 0 < task["due"] - now <= 3600), default=now)
        interval = 1000 if s["deadline"] or next_task > now else 15000
        next_prayer, prayer_minute = next(
            ((name, minute) for name, minute in prayers if minute > minute_now),
            ("Subuh", prayers[0][1] + 24 * 60),
        )
        next_prayer_time = f"{(prayer_minute % (24 * 60)) // 60:02}:{prayer_minute % 60:02}"
        mins_left = max(0, prayer_minute - minute_now)
        next_prayer_countdown = f"-{mins_left // 60:02}:{mins_left % 60:02}"
        if s["prayer_alerts"]:
            until_prayer = (prayer_minute - minute_now) * 60_000
            until_prayer -= city_now.second * 1000 + city_now.microsecond // 1000
            interval = min(interval, max(100, until_prayer))
        if not self.timer.isActive() or self.timer.interval() != interval:
            self.timer.start(interval)
        paths = tuple(s["files"])
        if paths != self.shelf_paths or clock - self.last_shelf_read >= 15:
            home_str = str(Path.home())
            files = []
            for path_str in paths:
                p = Path(path_str)
                exists = p.exists()
                is_dir = p.is_dir() if exists else False
                parent_str = str(p.parent)
                if parent_str.startswith(home_str):
                    parent_str = "~" + parent_str[len(home_str):]
                size_label = "Folder" if is_dir else ""
                if exists and not is_dir:
                    try:
                        sz = p.stat().st_size
                        if sz >= 1024 * 1024:
                            size_label = f"{sz / (1024 * 1024):.1f} MB"
                        elif sz >= 1024:
                            size_label = f"{sz / 1024:.0f} KB"
                        else:
                            size_label = f"{sz} B"
                    except OSError:
                        size_label = ""
                files.append({
                    "url": QUrl.fromLocalFile(path_str).toString(),
                    "name": p.name,
                    "exists": exists,
                    "isDir": is_dir,
                    "parentDir": parent_str,
                    "sizeLabel": size_label,
                })
            self.shelf_paths = paths
            self.last_shelf_read = clock
        else:
            files = self.snapshot["files"]
        task_items = []
        done_count = 0
        for i, task in enumerate(s["tasks"]):
            if task["done"]:
                done_count += 1
            due_ts = task["due"]
            due_dt = datetime.fromtimestamp(due_ts) if due_ts else None
            task_items.append({
                **task,
                "index": i,
                "when": due_dt.strftime("%d/%m %H:%M") if due_dt else "",
                "dueDay": due_dt.strftime("%Y-%m-%d") if due_dt else "",
                "dueTime": due_dt.strftime("%H:%M") if due_dt else "",
            })
        total_tasks = len(task_items)
        values = {
            "nextTask": next_task - now,
            "phaseIndex": s["phase"],
            "completedRounds": s["rounds"] % 4 or (4 if s["rounds"] and s["phase"] == 2 else 0),
            "sessionsToday": s["focus_sessions"] if s["focus_day"] == today else 0,
            "phase": ("Fokus", "Istirahat", "Istirahat panjang")[s["phase"]],
            "running": bool(s["deadline"]), "remaining": remaining,
            "round": s["rounds"] % 4 + 1 if s["phase"] == 0 else (max(s["rounds"], 1) - 1) % 4 + 1,
            "focusMinutes": s["focus_minutes"], "breakMinutes": s["break_minutes"],
            "focusTotal": self.phase_seconds(),
            "focusVolume": s["focus_volume"], "prayerVolume": s["prayer_volume"],
            "files": files,
            "tasks": task_items,
            "tasksDone": done_count,
            "tasksTotal": total_tasks,
            "taskProgress": (done_count / total_tasks) if total_tasks else 0.0,
            "city": city, "cities": list(CITIES), "prayerAlerts": s["prayer_alerts"],
            "prayers": [{"name": name, "time": f"{minute // 60:02}:{minute % 60:02}"}
                        for name, minute in prayers],
            "nextPrayer": next_prayer,
            "nextPrayerTime": next_prayer_time,
            "nextPrayerCountdown": next_prayer_countdown,
            "battery": battery_label,
            "batteryPercent": battery_pct,
            "batteryCharging": battery_charging,
            "fullscreenMode": s["fullscreen_mode"], "bubbleMode": s["bubble_mode"],
            "bubbleX": s["bubble_x"], "bubbleY": s["bubble_y"],
            "adhanSubuh": Path(s["adhan_subuh"]).name, "adhanOther": Path(s["adhan_other"]).name,
            "smallNotch": s["small_notch"], "showEyes": s["show_eyes"],
            "showBattery": s["show_battery"], "animateNotch": s["animate_notch"],
            "theme": s["theme"] if s["theme"] in range(4) else 0,
            "homeLayout": s["home_layout"], "eyeStyle": s["eye_style"],
            "eyeSize": s["eye_size"], "eyeMood": s["eye_mood"], "mediaFx": s["media_fx"],
        }
        if values != self.snapshot:
            lists_changed = any(values[key] != self.snapshot.get(key) for key in ("files", "tasks"))
            self.snapshot = values
            self.changed.emit()
            if lists_changed:
                self.listsChanged.emit()
        if alerts:
            self.write()
            for title, message in alerts:
                self.reminder.emit(title, message)

    @staticmethod
    def battery_info():
        supplies = Path("/sys/class/power_supply")

        def read(path):
            try:
                return path.read_text().strip()
            except OSError:
                return ""

        batteries = [p for p in supplies.glob("*") if read(p / "type") == "Battery"
                     and read(p / "scope") != "Device"]  # skip mouse/headset batteries
        levels = [int(level) for p in batteries if (level := read(p / "capacity")).isdigit()]
        if not levels:
            return "", -1, False
        pct = max(0, min(100, round(sum(levels) / len(levels))))
        ac = any(read(p / "online") == "1" for p in supplies.glob("*"))
        return f"{'⚡ ' if ac else ''}{pct}%", pct, ac

    @Slot(str)
    def focusAction(self, action):
        s = self.state
        if action == "toggle":
            if s["deadline"]:
                s["remaining"] = max(1, s["deadline"] - int(time.time()))
                s["deadline"] = 0
            else:
                s["deadline"] = int(time.time()) + s["remaining"]
        elif action == "skip":
            self.advance()
        elif action == "reset":
            s["deadline"] = 0
            s["remaining"] = self.phase_seconds()
        self.save()

    @Slot(int)
    def selectPhase(self, phase):
        if 0 <= phase <= 2:
            self.state["phase"] = phase
            self.focusAction("reset")

    @Slot(int, int)
    def setFocus(self, focus, rest):
        s = self.state
        if not s["deadline"] and 1 <= focus <= 120 and 1 <= rest <= 60:
            s["focus_minutes"], s["break_minutes"] = focus, rest
            self.focusAction("reset")

    @Slot(str, str, result=bool)
    def addTask(self, title, minutes):
        title = title.strip()[:160]
        minutes = minutes.strip()
        if not title or (minutes and (not minutes.isdecimal() or not 1 <= int(minutes) <= 10080)):
            return False
        due = int(time.time()) + int(minutes) * 60 if minutes else 0
        self.state["tasks"].append({"title": title, "due": due, "done": False, "notified": False})
        self.save()
        return True

    @Slot(int, str, str, result=bool)
    def updateTask(self, index, title, minutes):
        if not 0 <= index < len(self.state["tasks"]):
            return False
        title = title.strip()[:160]
        minutes = minutes.strip()
        if not title or (minutes and (not minutes.isdecimal() or not 0 <= int(minutes) <= 10080)):
            return False
        task = self.state["tasks"][index]
        task["title"] = title
        if minutes:  # "0" removes the reminder
            task["due"] = int(time.time()) + int(minutes) * 60 if int(minutes) else 0
            task["notified"] = False
        self.save()
        return True

    @Slot(int, bool)
    def markTask(self, index, done):
        if 0 <= index < len(self.state["tasks"]):
            self.state["tasks"][index]["done"] = done
            self.save()

    @Slot(int)
    def removeTask(self, index):
        if 0 <= index < len(self.state["tasks"]):
            self.state["tasks"].pop(index)
            self.save()

    @Property("QVariantList", notify=notesChanged)
    def notes(self):
        return [
            {
                **note,
                "title": note["text"].strip().split("\n", 1)[0] or "Catatan baru",
                "lines": len(note["text"].splitlines()) if note["text"].strip() else 0,
            }
            for note in self.state["notes"]
        ]

    @Slot(result=str)
    def newNote(self):
        note_id = uuid4().hex
        self.state["notes"].insert(0, {"id": note_id, "text": ""})
        self.save()
        self.notesChanged.emit()
        return note_id

    @Slot(str, str)
    def saveNote(self, note_id, text):
        notes = self.state["notes"]
        for i, note in enumerate(notes):
            if note["id"] == note_id and note["text"] != text:
                note["text"] = text
                notes.insert(0, notes.pop(i))
                # Debounced: at most one disk write and list rebuild per 500 ms of typing.
                self.notes_dirty = True
                if not self.note_timer.isActive():
                    self.note_timer.start()
                break

    @Slot(str)
    def removeNote(self, note_id):
        self.state["notes"] = [note for note in self.state["notes"] if note["id"] != note_id]
        self.save()
        self.notesChanged.emit()

    @Slot(str, bool)
    def setPrayer(self, city, alerts):
        if city in CITIES:
            self.state.update(city=city, prayer_alerts=alerts)
            self.save()

    @Slot(str)
    def previewPrayer(self, name):
        if name in {"Subuh", "Zuhur", "Asar", "Magrib", "Isya"}:
            self.reminder.emit(f"Pratinjau:{name}", f"Pratinjau Azan {name} Masjidil Haram, Mekkah.")

    @Slot(str, int)
    def setAlertVolume(self, kind, percent):
        if kind in ("focus", "prayer") and 0 <= percent <= 100:
            key = kind + "_volume"
            if self.state[key] != percent:
                self.state[key] = percent
                self.save()

    def change(self, **values):
        if any(self.state[key] != value for key, value in values.items()):
            self.state.update(values)
            self.save()

    @Slot(int)
    def setFullscreenMode(self, mode):
        """0 = stay visible, 1 = hide, 2 = turn into a floating bubble."""
        if 0 <= mode <= 2:
            self.change(fullscreen_mode=mode)

    @Slot(bool)
    def setBubbleMode(self, enabled):
        self.change(bubble_mode=enabled)

    @Slot(int, int)
    def setBubblePosition(self, x, y):
        self.change(bubble_x=max(0, min(100_000, x)), bubble_y=max(0, min(100_000, y)))

    @Slot(str, str, result=bool)
    def setAdhan(self, kind, url):
        """kind is "subuh" or "other"; an empty url restores the bundled recording."""
        if kind not in ("subuh", "other"):
            return False
        path = self.local_file(url) if url else None
        if url and not (path and path.is_file()):
            return False
        self.change(**{f"adhan_{kind}": str(path) if path else ""})
        return True

    def adhanPath(self, prayer):
        return self.state["adhan_subuh" if prayer == "Subuh" else "adhan_other"]

    @Slot(str, bool)
    def setAppearance(self, option, enabled):
        if option in {"small_notch", "show_eyes", "show_battery", "animate_notch"}:
            self.state[option] = enabled
            self.save()

    @Slot(int)
    def setTheme(self, index):
        if 0 <= index < 4 and index != self.state["theme"]:
            self.state["theme"] = index
            self.save()

    @Slot(str, int)
    def setDisplayModel(self, option, index):
        limits = {"home_layout": 3, "eye_style": 6, "eye_size": 3, "eye_mood": 5, "media_fx": 3}
        if option in limits and index in range(limits[option]) and self.state[option] != index:
            self.state[option] = index
            self.save()

    @staticmethod
    def local_file(url):
        url = QUrl(url)
        path = Path(url.toLocalFile()) if url.isLocalFile() and url.host() in ("", "localhost") else None
        return path if path and path.is_absolute() and path.exists() else None

    @Slot("QVariantList", result=bool)
    def canDropFiles(self, urls):
        return any(self.local_file(url) for url in urls)

    @Slot("QVariantList", result=bool)
    def addFiles(self, urls):
        files = self.state["files"]
        paths = [str(path) for url in urls if (path := self.local_file(url))]
        new_files = list(dict.fromkeys(path for path in paths if path not in files))
        if new_files:
            files.extend(new_files)
            self.save()
        return bool(paths)

    @Slot(str)
    def removeFile(self, url):
        path = QUrl(url).toLocalFile()
        if path in self.state["files"]:
            self.state["files"].remove(path)
            self.save()

    @Slot()
    def clearFiles(self):
        if self.state["files"]:
            self.state["files"] = []
            self.save()

    @Slot(str)
    def openFile(self, url):
        if self.local_file(url):
            QDesktopServices.openUrl(QUrl(url))

    @Slot(QObject, str)
    def dragFile(self, source, url):
        if self.local_file(url):
            mime = QMimeData()
            mime.setUrls([QUrl(url)])
            drag = QDrag(source)
            drag.setMimeData(mime)
            drag.exec(Qt.DropAction.CopyAction)
            drag.deleteLater()
