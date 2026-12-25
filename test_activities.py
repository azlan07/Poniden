"""Run: python3 -B test_activities.py (uses a temporary config directory)."""
import json
import os
import tempfile
import time
import unittest
from datetime import date
from pathlib import Path

os.environ["XDG_CONFIG_HOME"] = tempfile.mkdtemp()

from PySide6.QtCore import QCoreApplication, QEventLoop, QSettings, QTimer
from PySide6.QtQml import QJSEngine

import activities
import dashboard

HERE = Path(__file__).resolve().parent
app = QCoreApplication.instance() or QCoreApplication([])


def stored():
    return QSettings("Poni", "Activities")


def load(data):
    settings = stored()
    settings.clear()
    settings.setValue("data", data if isinstance(data, str) else json.dumps(data))
    settings.sync()
    return activities.Activities()


class ActivitiesTest(unittest.TestCase):
    def test_damaged_state_is_backed_up_and_loads(self):
        for data in ('{"tasks":[', {"city": "Medan"}, {"phase": 9}, {"tasks": [{"title": "x"}]}):
            with self.subTest(data=data):
                state = load(data).state
                self.assertIn(state["city"], activities.CITIES)
                self.assertTrue(any(key.startswith("backup-") for key in stored().allKeys()))

    def test_valid_state_is_not_backed_up(self):
        load({"city": "Padang", "tasks": [{"title": "a", "due": 0, "done": True, "notified": False}]})
        self.assertEqual(stored().allKeys(), ["data"])

    def test_long_expired_focus_is_silent(self):
        service = load({"deadline": int(time.time()) - 3 * 86400})
        alerts = []
        service.reminder.connect(lambda *alert: alerts.append(alert))
        service.refresh()
        self.assertEqual((alerts, service.view["running"], service.view["sessionsToday"]), ([], False, 0))

    def test_just_expired_focus_alerts(self):
        service = load({"deadline": int(time.time()) - 2})
        alerts = []
        service.reminder.connect(lambda title, _: alerts.append(title))
        service.refresh()
        self.assertEqual(alerts, ["Fokus"])

    def test_note_writes_are_debounced_and_flushed(self):
        service = load({})
        note_id = service.newNote()
        service.saveNote(note_id, "halo")
        self.assertEqual(service.noteText(note_id), "halo")
        self.assertEqual(json.loads(stored().value("data"))["notes"][0]["text"], "")
        service.flushNotes()
        self.assertEqual(json.loads(stored().value("data"))["notes"][0]["text"], "halo")

    def test_debounce_timer_writes_by_itself(self):
        service = load({})
        note_id = service.newNote()
        service.saveNote(note_id, "timer")
        loop = QEventLoop()
        QTimer.singleShot(800, loop.quit)
        loop.exec()
        self.assertEqual(json.loads(stored().value("data"))["notes"][0]["text"], "timer")

    def test_old_fullscreen_setting_migrates(self):
        for old, mode in ((True, 1), (False, 0)):
            self.assertEqual(load({"hide_fullscreen": old}).view["fullscreenMode"], mode)

    def test_eye_mood_is_saved_and_validated(self):
        self.assertEqual(load({"eye_mood": 9}).view["eyeMood"], 0)
        service = load({})
        service.setDisplayModel("eye_mood", 2)
        service.setDisplayModel("eye_mood", 5)
        self.assertEqual(service.view["eyeMood"], 2)

    def test_adhan_sources_are_separate_and_validated(self):
        service = load({})
        audio = os.path.join(tempfile.mkdtemp(), "subuh.ogg")
        open(audio, "w").close()
        self.assertTrue(service.setAdhan("subuh", "file://" + audio))
        self.assertFalse(service.setAdhan("other", "file:///tidak/ada.ogg"))
        self.assertFalse(service.setAdhan("other", "https://example.com/a.ogg"))
        self.assertEqual((service.adhanPath("Subuh"), service.adhanPath("Zuhur")), (audio, ""))
        service.setAdhan("subuh", "")
        self.assertEqual(service.adhanPath("Subuh"), "")

    def test_prayer_times_are_ordered(self):
        for city in activities.CITIES:
            minutes = [minute for _, minute in activities.prayer_times(date(2026, 6, 21), city)]
            self.assertEqual(minutes, sorted(minutes))


class AuditRegressionTest(unittest.TestCase):
    def test_skipping_first_focus_stays_on_round_one(self):
        service = load({})
        service.focusAction("skip")
        self.assertEqual(service.view["round"], 1)

    def test_zero_minutes_removes_reminder(self):
        service = load({})
        service.addTask("a", "5")
        self.assertTrue(service.updateTask(0, "a", ""))
        self.assertGreater(service.state["tasks"][0]["due"], 0)
        self.assertTrue(service.updateTask(0, "a", "0"))
        self.assertEqual(service.state["tasks"][0]["due"], 0)

    def test_launcher_does_not_force_layer_shell_on_child_apps(self):
        self.assertNotIn("QT_WAYLAND_SHELL_INTEGRATION", (HERE / "poni.sh").read_text())

    def test_weather_location_is_validated(self):
        valid = dashboard.Dashboard.valid_location
        valid("Jakarta", -6.2, 106.8, False)
        with self.assertRaises(ValueError):
            valid("Jakarta", 91, 106.8, False)


class MarkTest(unittest.TestCase):
    def setUp(self):
        self.service = load({})
        self.alerts = []
        self.service.reminder.connect(lambda title, message: self.alerts.append((title, message)))

    def test_activity_range_is_saved_and_never_reminds(self):
        today = date.today().isoformat()
        self.assertTrue(self.service.addMark(today, today, " Cuti ", "kegiatan", "00:00"))
        self.assertEqual((self.service.marks[0]["title"], self.service.marks[0]["time"]), ("Cuti", ""))
        self.assertEqual(activities.Activities().marks, self.service.marks)
        self.assertEqual(self.alerts, [])
        self.service.removeMark(self.service.marks[0]["id"])
        self.assertEqual(self.service.marks, [])

    def test_event_is_one_day_and_old_kind_is_migrated(self):
        self.assertTrue(self.service.addMark("2999-01-01", "2999-01-09", "a", "acara", "09:30"))
        self.assertEqual(self.service.marks[0]["end"], "2999-01-01")
        old = {**self.service.marks[0], "kind": "libur", "time": ""}
        self.assertEqual(load({"marks": [old]}).marks[0]["kind"], "kegiatan")

    def test_event_reminds_once(self):
        today = date.today().isoformat()
        self.assertTrue(self.service.addMark(today, today, "Rapat", "acara", "0:00"))
        self.service.refresh()
        self.assertEqual(self.alerts, [("Acara", "Rapat")])

    def test_past_and_future_events_stay_quiet_and_bad_input_is_rejected(self):
        self.assertTrue(self.service.addMark("2000-01-01", "2000-01-02", "lama", "acara", ""))
        self.assertTrue(self.service.addMark("2999-01-01", "2999-01-01", "nanti", "acara", ""))
        for bad in (("2026-01-02", "2026-01-01", "x", "kegiatan", ""), ("x", "x", "x", "kegiatan", ""),
                    ("2026-01-01", "2026-01-01", " ", "kegiatan", ""), ("2026-01-01", "2026-01-01", "x", "acara", "25:00")):
            self.assertFalse(self.service.addMark(*bad), bad)
        self.assertEqual(self.alerts, [])


class BatteryTest(unittest.TestCase):
    def test_warns_once_per_level_and_resets_on_charger(self):
        service = load({})
        alerts = []
        service.reminder.connect(lambda title, message: alerts.append(title))
        for pct, charging in ((40, False), (15, False), (14, False), (10, False), (9, False),
                              (9, True), (10, False), (-1, False)):
            service.battery_info = lambda: ("", pct, charging)
            service.refresh(refresh_battery=True)
        self.assertEqual(alerts, ["Baterai:lemah", "Baterai:kritis", "Baterai:kritis"])


def script(*names):
    engine = QJSEngine()
    engine.evaluate("var Hijri = this")
    for name in names:
        lines = (HERE / name).read_text().splitlines()
        result = engine.evaluate("\n".join(x for x in lines if not x.startswith(".")), name)
        assert not result.isError(), result.toString()

    def run(code):
        result = engine.evaluate(code)
        assert not result.isError(), result.toString()
        return result.toVariant()

    return run


class CalendarTest(unittest.TestCase):
    def test_government_dates(self):
        run = script("HijriCalendar.js")
        for greg, hijri in (("2026,2,19", "1447-9-1"), ("2026,3,21", "1447-10-1"),
                            ("2026,5,27", "1447-12-10"), ("2027,3,10", "1448-10-1"),
                            ("2027,5,17", "1448-12-10")):
            self.assertEqual(run(f"var h = gregorianToHijri({greg}); h.year+'-'+h.month+'-'+h.day"), hijri)

    def test_months_are_29_or_30_days_and_round_trip(self):
        run = script("HijriCalendar.js")
        self.assertEqual(run("""var bad = [];
            for (var y = 1440; y <= 1455; y++) for (var m = 1; m <= 12; m++) {
                var n = hijriMonthLength(y, m); if (n < 29 || n > 30) bad.push(y + '-' + m) }
            for (var j = gregorianToJdn(2020, 1, 1); j < gregorianToJdn(2035, 1, 1); j++) {
                var h = jdnToHijri(j); if (hijriToJdn(h.year, h.month, h.day) !== j) bad.push(j) }
            bad.join()"""), "")

    def test_holiday_counts_match_decrees(self):
        run = script("HijriCalendar.js", "HariBesar.js")
        count = "Object.keys(HOLIDAYS).filter(function (d) {{ return d.indexOf('{}') === 0 && HOLIDAYS[d].cuti === {} }}).length"
        for year, national, joint in ((2026, 17, 8), (2027, 18, 8)):
            self.assertEqual(run(count.format(year, "false")), national)
            self.assertEqual(run(count.format(year, "true")), joint)


if __name__ == "__main__":
    unittest.main()
