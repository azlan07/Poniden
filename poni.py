import os
import sys
from collections import deque
from pathlib import Path

from PySide6.QtCore import QLockFile, QProcess, QSettings, QStandardPaths, QTimer, QUrl, Qt
from PySide6.QtNetwork import QLocalServer, QLocalSocket
from PySide6.QtGui import QColor, QFontDatabase, QIcon, QPalette, QPainter, QPainterPath, QPixmap, QRegion
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickItem
from PySide6.QtWidgets import QApplication, QMenu, QSystemTrayIcon

from shiboken6 import delete

from activities import Activities
from dashboard import Dashboard
from system_info import SystemInfo


folder = Path(__file__).resolve().parent
app = QApplication(sys.argv)
brand = "poniden by utiedev"
app.setApplicationName(brand)
app.setQuitOnLastWindowClosed(False)
palette = app.palette()
for role, color in {
    "Window": "#050507", "Base": "#141418", "Button": "#1E1E24",
    "AlternateBase": "#1E1E24", "ToolTipBase": "#1E1E24", "ToolTipText": "#FAFAFA",
    "Text": "#FAFAFA", "WindowText": "#FAFAFA", "ButtonText": "#FAFAFA",
    "PlaceholderText": "#9CA3AF", "Highlight": "#22C55E", "HighlightedText": "#050507",
}.items():
    palette.setColor(getattr(QPalette.ColorRole, role), QColor(color))
app.setPalette(palette)
config = Path(QStandardPaths.writableLocation(QStandardPaths.StandardLocation.GenericConfigLocation))
profile = config / "Poni"
profile.mkdir(parents=True, exist_ok=True)
instance_lock = QLockFile(str(profile / "poniden.lock"))
instance_lock.setStaleLockTime(0)
if not instance_lock.tryLock(0):
    if instance_lock.error() == QLockFile.LockError.LockFailedError:
        if "--toggle-bubble" in sys.argv:
            client = QLocalSocket()
            client.connectToServer(str(profile / "poniden.sock"))
            if client.waitForConnected(1000):
                client.write(b"toggle-bubble")
                client.waitForBytesWritten(1000)
                raise SystemExit(0)
            raise SystemExit("Poniden yang berjalan tidak menjawab; mulai ulang Poniden.")
        print("Poniden sudah berjalan untuk profil ini.", file=sys.stderr)
        raise SystemExit(0)
    raise SystemExit("Poniden tidak bisa mengunci profil pengaturan.")

desktop = QSettings(str(config / "kdeglobals"), QSettings.Format.IniFormat)
try:
    motion_enabled = float(desktop.value("KDE/AnimationDurationFactor", 1)) > 0
except (TypeError, ValueError):
    motion_enabled = True

available_fonts = set(QFontDatabase.families())


def pick_font(candidates, fallback):
    return next((name for name in candidates if name in available_fonts), fallback)


activities = Activities()
engine = QQmlApplicationEngine()
metrics = SystemInfo()
dashboard = Dashboard()
engine.setInitialProperties({
    "brand": brand, "service": activities, "metrics": metrics, "dashboard": dashboard,
    "motionEnabled": motion_enabled,
    "fontDisplay": pick_font(("Mulish", "Adwaita Sans", "Inter", "Noto Sans"), "sans-serif"),
    "fontBody": pick_font(("Instrument Sans", "Adwaita Sans", "Inter", "Noto Sans"), "sans-serif"),
    "fontMono": pick_font(("Spline Sans Mono", "Adwaita Mono", "JetBrains Mono", "DejaVu Sans Mono"), "monospace"),
})
engine.warnings.connect(lambda warnings: [print(error.toString(), file=sys.stderr) for error in warnings])
engine.load(QUrl.fromLocalFile(str(folder / "Poni.qml")))
if not engine.rootObjects():
    raise SystemExit(1)

window = engine.rootObjects()[0]
notch = window.findChild(QQuickItem, "notch")


def update_input_region():
    # Keep pointer events confined to the visible capsule or bubble inside the Wayland window.
    left = notch.x()
    right = left + notch.width()
    bottom = notch.y() + notch.height()
    radius = notch.property("bottomLeftRadius")
    diameter = 2 * radius

    outline = QPainterPath()
    if window.property("floating"):
        outline.addRoundedRect(left, notch.y(), notch.width(), notch.height(), radius, radius)
    else:
        outline.moveTo(left, 0)
        outline.lineTo(right, 0)
        outline.arcTo(right - diameter, bottom - diameter, diameter, diameter, 0, -90)
        outline.arcTo(left, bottom - diameter, diameter, diameter, 270, -90)
        outline.closeSubpath()
    window.setMask(QRegion(outline.toFillPolygon().toPolygon()))


# Coalesce input mask updates at ~60fps (16ms) during smooth morph animations to stay ultra-light on Wayland.
mask_update = QTimer(window, interval=16, singleShot=True)
mask_update.timeout.connect(update_input_region)
for changed in (notch.xChanged, notch.yChanged, notch.widthChanged, notch.heightChanged,
                window.widthChanged, window.heightChanged, window.floatingChanged):
    changed.connect(lambda: mask_update.start() if not mask_update.isActive() else None)
update_input_region()

pixmap = QPixmap(32, 32)
pixmap.fill(Qt.GlobalColor.transparent)
painter = QPainter(pixmap)
painter.setRenderHint(QPainter.RenderHint.Antialiasing)
painter.setPen(Qt.PenStyle.NoPen)
painter.setBrush(QColor("#050507"))
painter.drawRoundedRect(1, 1, 30, 30, 9, 9)
painter.setBrush(QColor("#FAFAFA"))
painter.drawRoundedRect(8, 10, 6, 11, 3, 3)
painter.drawRoundedRect(18, 10, 6, 11, 3, 3)
painter.setBrush(QColor("#22C55E"))
painter.drawEllipse(23, 4, 5, 5)
painter.end()

tray = QSystemTrayIcon(QIcon(pixmap))
tray.setToolTip(brand)
menu = QMenu()
def open_panel():
    window.setProperty("page", 0)
    window.setProperty("pinned", True)


menu.addAction("Buka " + brand, open_panel)
fullscreen = menu.addAction("Sembunyikan saat layar penuh/dimaksimalkan")
fullscreen.setCheckable(True)
bubble = menu.addAction("Mode bubble (assistive touch)")
bubble.setCheckable(True)
# "triggered" fires only on user clicks, so syncing the check marks cannot change settings.
fullscreen.triggered.connect(lambda checked: activities.setFullscreenMode(1 if checked else 0))
bubble.triggered.connect(activities.setBubbleMode)


def sync_menu():
    fullscreen.setChecked(activities.view["fullscreenMode"] == 1)
    bubble.setChecked(activities.view["bubbleMode"])


activities.changed.connect(sync_menu)
sync_menu()
autostart = menu.addAction("Jalankan saat masuk KDE")
autostart.setCheckable(True)
entry = config / "autostart" / "io.poni.desktop"
autostart.setChecked(entry.is_file())


def write_autostart(content):
    temporary = entry.with_name("io.poni.desktop.tmp")
    temporary.write_text(content, encoding="utf-8")
    os.replace(temporary, entry)


def escaped_launcher():
    """Path of poni.sh quoted for a desktop-entry Exec line."""
    launcher = str(folder / "poni.sh").replace("%", "%%")
    for char in ('\\', '"', '`', '$'):
        launcher = launcher.replace(char, '\\' + char)
    return launcher.replace('\\', '\\\\')


def refresh_entry(path, rewrite):
    """Rewrite an enabled entry that still points at another copy of Poniden."""
    try:
        if path.is_file() and not path.is_symlink() \
                and f'"{escaped_launcher()}"' not in path.read_text(encoding="utf-8"):
            rewrite(True)
    except (OSError, UnicodeError) as error:
        tray.showMessage(brand, str(error))


def set_autostart(enabled):
    try:
        if enabled:
            entry.parent.mkdir(parents=True, exist_ok=True)
            write_autostart(f'[Desktop Entry]\nType=Application\nName={brand}\n'
                            f'Exec=/bin/sh "{escaped_launcher()}"\nOnlyShowIn=KDE;\n')
        else:
            entry.unlink(missing_ok=True)
    except OSError as error:
        autostart.blockSignals(True)
        autostart.setChecked(entry.is_file())
        autostart.blockSignals(False)
        tray.showMessage(brand, str(error))


autostart.toggled.connect(set_autostart)
def toggle_bubble():
    window.setProperty("pinned", False)
    activities.setBubbleMode(not activities.view["bubbleMode"])


# The lock is ours, so a socket left behind by a crash is safe to remove.
server = QLocalServer(app)
server_path = str(profile / "poniden.sock")
QLocalServer.removeServer(server_path)
server.setSocketOptions(QLocalServer.SocketOption.UserAccessOption)


def accept_command():
    client = server.nextPendingConnection()

    def read():
        if bytes(client.readAll()) == b"toggle-bubble":
            toggle_bubble()
        client.deleteLater()

    client.readyRead.connect(read)


server.newConnection.connect(accept_command)
if not server.listen(server_path):
    print(f"Shortcut bubble tidak aktif: {server.errorString()}", file=sys.stderr)

# KDE registers global shortcuts declared by .desktop files (X-KDE-Shortcuts).
SHORTCUT = "Meta+Alt+B"
shortcut_entry = Path(QStandardPaths.writableLocation(
    QStandardPaths.StandardLocation.ApplicationsLocation)) / "io.poniden.bubble.desktop"
shortcut = menu.addAction(f"Shortcut bubble ({SHORTCUT})")
shortcut.setCheckable(True)
shortcut.setChecked(shortcut_entry.is_file())


def set_shortcut(enabled):
    try:
        if enabled:
            shortcut_entry.parent.mkdir(parents=True, exist_ok=True)
            shortcut_entry.write_text(
                "[Desktop Entry]\nType=Application\nName=Poniden: mode bubble\n"
                f'Exec=/bin/sh "{escaped_launcher()}" --toggle-bubble\n'
                f"NoDisplay=true\nStartupNotify=false\nX-KDE-Shortcuts={SHORTCUT}\n", encoding="utf-8")
        else:
            shortcut_entry.unlink(missing_ok=True)
        QProcess.startDetached("kbuildsycoca6", [])
    except OSError as error:
        shortcut.setChecked(shortcut_entry.is_file())
        tray.showMessage(brand, str(error))


shortcut.triggered.connect(set_shortcut)
menu.addSeparator()
menu.addAction("Keluar", app.quit)
tray.setContextMenu(menu)
tray.activated.connect(lambda reason: open_panel()
                       if reason == QSystemTrayIcon.ActivationReason.Trigger else None)
alert_sounds = {
    "Fokus": folder / "alarm-clock-elapsed.oga",
    "Salat:Subuh": folder / "audio" / "azan-mekkah-subuh.oga",
    "Salat:Zuhur": folder / "audio" / "azan-mekkah-zuhur.oga",
    "Salat:Asar": folder / "audio" / "azan-mekkah-asar.oga",
    "Salat:Magrib": folder / "audio" / "azan-mekkah-magrib.oga",
    "Salat:Isya": folder / "audio" / "azan-mekkah-isya.oga",
    "Salat": folder / "audio" / "azan-mekkah-zuhur.oga",
    "Baterai:lemah": Path("/usr/share/sounds/ocean/stereo/battery-low.oga"),
    "Baterai:kritis": folder / "alarm-clock-elapsed.oga",
}
pending_alerts = deque()
sound = QProcess(app)
sound.setProcessChannelMode(QProcess.ProcessChannelMode.ForwardedErrorChannel)
alert_hold = QTimer(app, interval=8000, singleShot=True)


current_alert = ""
fallback = None


def show_next_alert():
    global current_alert, fallback
    if not pending_alerts or window.property("alerting") or sound.state() != QProcess.NotRunning:
        return
    current_alert, message = pending_alerts.popleft()
    fallback = None
    window.setProperty("alertWarning", current_alert == "Baterai:lemah")
    if current_alert.startswith("Baterai:"):
        critical = current_alert == "Baterai:kritis"
        window.setProperty("alertMessage", message)
        window.setProperty("alertTitle", "Baterai kritis" if critical else "Baterai lemah")
        alert_hold.start(30000 if critical else 8000)
        if alert_sounds[current_alert].is_file():
            play(100, alert_sounds[current_alert])
        else:
            play(100, folder / "alarm-clock-elapsed.oga")
        return
    preview, _, name = current_alert.partition(":")
    title = f"Salat:{name}" if preview == "Pratinjau" else current_alert
    is_focus = title == "Fokus"
    prayer_name = title.split(":", 1)[1] if ":" in title else ""
    window.setProperty("alertMessage", message)
    window.setProperty("alertTitle", "Pomodoro" if is_focus else (f"Azan {prayer_name}" if prayer_name else "Waktu salat"))
    alert_hold.start(8000)
    volume = activities.view["focusVolume" if is_focus else "prayerVolume"]
    audio_path = alert_sounds.get(title) or alert_sounds["Salat"]
    fallback = None
    custom = "" if is_focus else activities.adhanPath(prayer_name)
    if custom and Path(custom).is_file():
        fallback, audio_path = (volume, audio_path), Path(custom)
    if volume and audio_path.is_file():
        play(volume, audio_path)


def battery_plugged():
    if activities.view["batteryCharging"]:
        for alert in [a for a in pending_alerts if a[0].startswith("Baterai:")]:
            pending_alerts.remove(alert)
        if window.property("alerting") and current_alert.startswith("Baterai:"):
            dismiss_alert()


def play(volume, audio_path):
    sound.start("pw-play", ["--media-role", "Notification", "--volume",
                            f"{volume / 100:.2f}", str(audio_path)])


def sound_finished(code, status):
    global fallback
    # A custom adhan file that pw-play cannot decode must not leave the alert silent.
    if fallback and code != 0 and status == QProcess.ExitStatus.NormalExit and window.property("alerting"):
        (volume, default), fallback = fallback, None
        play(volume, default)
    # The critical battery alarm repeats until closed, plugged in, or its 30 s are over.
    elif (current_alert == "Baterai:kritis" and code == 0 and status == QProcess.ExitStatus.NormalExit
          and window.property("alerting") and alert_hold.isActive()):
        play(100, alert_sounds[current_alert])


def finish_alert():
    if not alert_hold.isActive() and sound.state() == QProcess.NotRunning:
        window.setProperty("alertTitle", "")
        show_next_alert()


def dismiss_alert():
    alert_hold.stop()
    window.setProperty("alertTitle", "")
    if sound.state() != QProcess.NotRunning:
        sound.kill()
    else:
        show_next_alert()


def show_reminder(title, message):
    preview = title.startswith("Pratinjau:")
    if not preview and title not in alert_sounds:
        tray.showMessage(title, message)
        return
    # Previews never queue: a new preview or a real alert replaces them.
    for alert in [a for a in pending_alerts if a[0].startswith("Pratinjau:")]:
        pending_alerts.remove(alert)
    pending_alerts.append((title, message))
    if window.property("alerting") and current_alert.startswith("Pratinjau:"):
        dismiss_alert()
    else:
        show_next_alert()


def sound_failed(error):
    if error == QProcess.ProcessError.FailedToStart:
        print(f"pw-play gagal dijalankan: {sound.errorString()}", file=sys.stderr)
        tray.showMessage(brand, "Suara tidak bisa diputar: pw-play gagal dijalankan.")


alert_hold.timeout.connect(finish_alert)
sound.stateChanged.connect(
    lambda state: QTimer.singleShot(0, finish_alert) if state == QProcess.NotRunning else None
)
sound.errorOccurred.connect(sound_failed)
sound.finished.connect(sound_finished)
window.dismissAlert.connect(dismiss_alert)
app.aboutToQuit.connect(activities.flushNotes)
activities.reminder.connect(show_reminder)
activities.changed.connect(battery_plugged)
tray.show()
refresh_entry(entry, set_autostart)
refresh_entry(shortcut_entry, set_shortcut)

window.setProperty("ready", True)


def clean_child_environment():
    # Ours only: apps opened from Shelf must not inherit software rendering or the Basic style.
    for name in ("QT_QUICK_BACKEND", "QT_QUICK_CONTROLS_STYLE", "PYTHONDONTWRITEBYTECODE",
                 "QT_WAYLAND_SHELL_INTEGRATION"):
        os.environ.pop(name, None)


QTimer.singleShot(0, clean_child_environment)
result = app.exec()
activities.flushNotes()
pending_alerts.clear()
if sound.state() != QProcess.NotRunning:
    sound.kill()
    sound.waitForFinished(1000)
tray.hide()
delete(engine)
instance_lock.unlock()
raise SystemExit(result)
