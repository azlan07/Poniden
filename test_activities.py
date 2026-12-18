"""Run: python3 -B test_activities.py (uses a temporary config directory)."""
import json
import os
import tempfile
import time
import unittest
from datetime import date

os.environ["XDG_CONFIG_HOME"] = tempfile.mkdtemp()

from PySide6.QtCore import QCoreApplication, QEventLoop, QSettings, QTimer

import activities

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


if __name__ == "__main__":
    unittest.main()
