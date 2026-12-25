# Fitur & Tech Stack — Poniden v0.4.0

Dokumen ini merangkum daftar fitur lengkap, tech stack, integrasi sistem, dan struktur arsitektur **Poniden v0.4.0** (notch desktop bergaya Dynamic Island / NotchOS untuk CachyOS & KDE Plasma 6 di Wayland).

---

## 1. Fitur Utama

### A. Notch Interaktif (Idle, Hover, Live Status, Drop, & Alert Overlay)
- **Mode Idle Compact (`30px` / `26px` kecil):** Menempel mulus di tepi atas layar dengan *concave outer fillets* proporsional. Mendukung **6 gaya mata** (*NotchOS, Biasa, Kucing, Buas, Sharingan, Mangekyo*) dan **3 ukuran mata** (*Kecil, Normal, Besar*).
- **Cincin Baterai & Equalizer Idle:** Saat audio/musik menyala pada mode idle, kapsul menampilkan **bulatan cincin indikator baterai** di kiri, mata di tengah, dan 5-bar waveform di kanan.
- **Mode Hover (Ringkas):** Arahkan kursor ke notch untuk melihat cincin baterai + persen (`⚡`), jam tabular (`HH:mm`), dan 5-bar waveform.
- **Live Status Bar:** Menampilkan hitung mundur langsung dengan aksen amber saat Pomodoro aktif atau ada pengingat To-do dalam 1 jam ke depan.
- **Drag-and-Drop Langsung ke Notch:** Seret file/folder dari file manager langsung ke notch untuk otomatis menyimpannya ke tab **Shelf**.
- **Mode Alert Overlay (`LayerOverlay`):** Saat alarm Fokus atau waktu Salat tiba, notch naik ke `LayerOverlay` (tetap tampil di atas fullscreen) dengan aksen **crimson (`#DC2626`)**, memutar audio notifikasi/azan, dan menyediakan tombol **`Tutup`** (alert tidak mengambil fokus keyboard).
- **Peringatan baterai:** alert kuning di 15%, alarm merah di 10%.
- **Kalender:** Masehi ⇄ Hijriah, libur nasional dan cuti bersama 2026–2027 (SKB 3 Menteri), hari besar Islam, penjelasan; tanda kegiatan (rentang) dan acara satu hari dengan jam pengingat (default 08:00).
- **Mode Bubble (assistive touch):** bulatan mata 58px dengan cincin sewarna mata yang terbang dari notch ke tempatnya dan bisa digeser; posisi tersimpan; klik membuka panel sebagai popup. On/off lewat tombol **Jadi bubble** di sebelah menu bawah, menu tray, Setelan, atau `Meta+Alt+B` (`poni.sh --toggle-bubble`).
- **Saat aplikasi penuh:** pilih *Tetap tampil*, *Sembunyi*, atau *Jadi bubble*.
- **Sumber azan:** file sendiri terpisah untuk Subuh dan waktu lainnya; bila hilang atau gagal diputar, azan bawaan dipakai.
- **Auto-Hide Fullscreen/Maximized & Dynamic Input Masking:** Otomatis tersembunyi saat aplikasi fullscreen/maximized; input mask Wayland diperbarui mulus hingga ~60fps (`16ms` coalescing) agar klik di luar kapsul tetap tembus ke jendela di belakangnya.

### B. Halaman & Modul Aplikasi (8 Tab + Setelan)

1. **Beranda / Widgets (`DashboardPage.qml` & `dashboard.py`)**
   - Kartu cuaca gradien biru langit dengan ikon cuaca vektor dinamis, suhu saat ini (`°C`), dan rentang **High / Low (`H / L`)** real-time via Open-Meteo (refresh 15 menit).
   - Pencarian kota manual (7 kota bawaan + Open-Meteo Geocoding API) serta deteksi lokasi IP opsional (`ipapi.co`) hanya saat tombol pin diklik.
   - Strip **Minggu Ini** (7 hari) dengan indikator tanggal hari ini, dot event tugas, ringkasan tugas aktif (klik untuk buka To-do), dan ringkasan perangkat.
   - Mendukung **3 Layout Beranda:** *Ringkas*, *2 Kartu*, dan *Cuaca*.

2. **Media (`MediaPage.qml` & `MediaVisualizer.qml`)**
   - Kontrol playback **MPRIS2** (cover album + fallback geometris, judul, artis, scrubber bar seekable dengan timestamp monospace, Previous/Play-Pause/Next).
   - **Live Ambient Visualizer** ringan (`~18fps`, otomatis berhenti saat jeda/pindah tab) dengan 3 mode: **Listrik**, **Kode** (*Matrix rain*), dan **Hujan** (*neon rain*).

3. **Fokus / Pomodoro (`FocusPage.qml` & `activities.py`)**
   - Segmented pill 3 fase (*Fokus, Jeda Pendek, Jeda Panjang*), penghitung sesi harian, cincin timer 96×96 dengan countdown di tengah, dan 4 titik ronde.
   - Kustom durasi Fokus (1–120 mnt) dan Jeda (1–60 mnt), serta slider volume alarm amber (0–100%) dengan audio `alarm-clock-elapsed.oga`.

4. **Shelf (`ShelfPage.qml` & `activities.py`)**
   - Grid 3 kolom referensi file & folder lokal (*zero-copy*), menampilkan lokasi parent & ukuran file/folder.
   - Tambah via File Dialog atau drag-and-drop ke notch, klik untuk buka (`QDesktopServices`), drag-out ke aplikasi lain (`QDrag`), tombol **Bersihkan**, dan deteksi file hilang berbingkai crimson.

5. **To-do & Kalender Hijriah ⇄ Masehi (`TodoPage.qml`, `HijriCalendar.js`, & `activities.py`)**
   - Layout 3 kolom: penghitung progres `done/total` + pill `+ Tambah` & `Edit`, daftar tugas interaktif (inline composer untuk tambah/edit, status completed/scheduled/open, pengingat 1–10.080 menit), dan **Kalender Hijriah + Perbandingan Masehi**.
   - 3 mode kalender (**`M⇄H`** perbandingan, **`H`** Hijriah penuh, **`M`** Masehi) dengan klik-tanggal untuk melihat konversi langsung (`13 Des 2026 ⇄ 3 Rajab 1448 H`).

6. **Salat & Azan Mekkah 5 Waktu (`PrayerPage.qml` & `activities.py`)**
   - Jadwal 5 waktu salat offline (aproksimasi NOAA + sudut Indonesia) untuk 7 kota Indonesia (*Jakarta, Padang, Bandung, Surabaya, Denpasar, Makassar, Jayapura*) dengan 1-klik pindah kota.
   - Menampilkan tanggal Hijriah hari ini, kartu salat berikutnya + countdown live + sketsa masjid (`art/mosque.svg`), dan **5 file Azan Masjidil Haram, Mekkah terpisah** (`audio/azan-mekkah-{subuh,zuhur,asar,magrib,isya}.oga`).
   - Klik kartu waktu salat untuk uji pratinjau audio azan; slider volume azan emerald terpisah (0–100%).

7. **Catatan (`NotesPage.qml` & `activities.py`)**
   - Split sidebar + editor teks polos auto-save, aksen bar emerald pada catatan aktif, penghitung baris, urutan terbaru otomatis di atas, dan dialog konfirmasi hapus berbingkai crimson.

8. **Sistem (`SystemPage.qml` & `system_info.py`)**
   - Pemantauan live setiap **1,5 detik** langsung dari kernel Linux (`/proc`, `/sys`, `iw`/`nmcli`):
     - 4 kartu KPI: **CPU (%) & thread**, **RAM (%) & GiB**, **Disk `/` (%) & kosong**, **Suhu CPU (°C) & sensor `hwmon`**.
     - **Informasi Wi-Fi** (SSID, kekuatan sinyal %, pita frekuensi `2.4/5/6 GHz`, interface).
     - **IP lokal sekarang** dengan fitur klik-untuk-salin ke clipboard.
     - Kecepatan **Jaringan** (`↓` / `↑`), info **Perangkat**, **Kernel**, dan **Uptime**.

9. **Setelan (`SettingsPage.qml` & `PoniTheme.qml`)**
   - **Tab Tampilan:** 3 Layout Beranda, 6 Gaya Mata (*NotchOS, Biasa, Kucing, Buas, Sharingan, Mangekyo*), 3 Ukuran Mata (*Kecil, Normal, Besar*), 5 Ekspresi (*Otomatis, Tidur, Bertanya, Senang, Kaget*) + pratinjau interaktif, dan **4 Tema Warna NotchOS** (*Klasik, Terang, Gelap, Brutal*).
   - **Tab Suara:** file azan sendiri (Subuh terpisah dari waktu lain).
   - **Tab Perilaku:** Perilaku saat jendela penuh/dimaksimalkan (tetap tampil, sembunyikan, atau jadi bubble), Notch lebih kecil, Tampilkan mata saat idle, Tampilkan baterai saat hover, dan Animasi transisi (menghormati `ReducedMotion` & `KDE AnimationDurationFactor`).

### C. Integrasi Desktop & System Tray (`poni.py`)
- **Single-Instance Lock** via `QLockFile` per profil pengguna.
- **System Tray Icon** bergaya obsidian/putih/emerald dengan menu: Buka panel, sembunyikan saat jendela penuh/dimaksimalkan, mode bubble, shortcut bubble (Meta+Alt+B), Toggle Autostart KDE (`~/.config/autostart/io.poni.desktop` atomik), dan Keluar.

---

## 2. Tech Stack

| Kategori | Teknologi / Komponen | Peran dalam Proyek |
| :--- | :--- | :--- |
| **Bahasa Pemrograman** | Python 3, QML, JavaScript (ES/QML) | Backend logika & sistem (Python), antarmuka deklaratif, animasi & kalender Hijriah (QML/JS) |
| **UI Framework** | **PySide6 / Qt 6** (`Qt 6.12+`) | `QtWidgets`, `QtQuick`, `QtQuick.Controls.Basic`, `QtQuick.Layouts`, `QtQuick.Shapes`, `QtQuick.Dialogs`, `QtNetwork`, `QtGui`, `QtCore` |
| **Rendering Backend** | Qt Quick (`QT_QUICK_BACKEND=software` default), `Shape.CurveRenderer` | Ringan tanpa shader blur berat, kompatibel penuh di software renderer |
| **Wayland & Shell** | **LayerShellQt** (`org.kde.layershell`) | Menempelkan jendela kapsul di tepi atas layar (`AnchorTop`, `LayerTop`/`LayerOverlay`) |
| **Integrasi KDE Plasma 6** | `org.kde.plasma.private.mpris`, `volume`, `org.kde.taskmanager` | Kontrol MPRIS2, deteksi stream audio PipeWire/PulseAudio, deteksi jendela fullscreen/maximized |
| **Audio Playback** | **PipeWire** (`pw-play`) + Ogg Vorbis mono (`.oga`) | Alarm Pomodoro & 5 rekaman Azan Mekkah dengan kontrol volume terpisah |
| **Telemetri & Jaringan Linux** | `procfs`, `sysfs`, `socket`, `iw` / `nmcli` | CPU, RAM, Disk, Suhu `hwmon`, throughput jaringan, SSID/sinyal/pita Wi-Fi, IP lokal, kernel & uptime |
| **Penyimpanan Lokal** | `QSettings` (JSON per pengguna) | Persistensi preferensi, tugas, catatan, shelf, & lokasi cuaca di `~/.config/Poni/` |
| **API Eksternal (Opsional)** | **Open-Meteo** (Forecast + Geocoding), **ipapi.co** | Suhu + High/Low cuaca, pencarian kota, dan deteksi perkiraan kota IP atas permintaan |
| **Aset Grafis** | **Lucide Icons** (SVG), `art/mosque.svg` | Ikon navigasi & ilustrasi SVG (`qt6-svg`) |
| **Target OS** | **CachyOS / Arch Linux** (KDE Plasma 6 Wayland) | Dependensi: `pyside6`, `layer-shell-qt`, `plasma-workspace`, `plasma-pa`, `pipewire-audio`, `qt6-svg`, `iw` |

---

## 3. Struktur File & Arsitektur

```text
.
├── poni.sh               # Launcher shell (set env Wayland LayerShell & Qt)
├── poni.py               # Entry point: QApplication, QLockFile, input mask 60fps, Tray, Autostart, & antrean audio 5 waktu
├── activities.py         # State utama: Pomodoro, Shelf, To-do, Catatan, Jadwal Salat, Baterai, & Preferensi
├── dashboard.py          # Backend Beranda: Open-Meteo (cuaca + H/L & geocoding) dan ipapi.co
├── system_info.py        # Monitor sistem Linux (/proc, /sys, Wi-Fi iw/nmcli, IP lokal, & clipboard)
├── HijriCalendar.js      # Library konversi offline Masehi ⇄ Hijriah (JDN Kuwaiti/Tabular)
├── Poni.qml              # Window LayerShell, kapsul obsidian, concave ears, idle/hover/alert, & pill dock
├── PoniTheme.qml         # Singleton design tokens & 4 palet warna NotchOS
├── PoniEyes.qml          # 6 gaya mata + 3 ukuran + ekspresi + animasi kedip/lirik
├── PoniIris.qml          # Iris vektor Sharingan dan Mangekyo
├── PoniButton.qml        # Tombol pill dengan hover/press micro-scale
├── PoniProgress.qml      # Progress bar halus dengan interpolasi
├── PoniRing.qml          # Cincin progres vektor (baterai & Pomodoro)
├── PoniSlider.qml        # Slider pill untuk Media, volume alarm, & volume azan
├── PoniSpin.qml          # Numeric stepper pill
├── PoniToggle.qml        # Switch pill animasi OutBack
├── PoniWave.qml          # 5-bar waveform audio animasi
├── MediaVisualizer.qml   # Ambient visualizer Media ringan (Listrik, Kode, Hujan)
├── DashboardPage.qml     # Tab Beranda / Widgets (3 layout) + pencarian kota cuaca
├── MediaPage.qml         # Tab Media (MPRIS2 + live visualizer)
├── FocusPage.qml         # Tab Pomodoro (ring 96px + 4 ronde + slider volume)
├── ShelfPage.qml         # Tab Shelf (grid 3 kolom zero-copy + drag-out)
├── TodoPage.qml          # Tab To-do (3 kolom + kalender Hijriah & perbandingan Masehi)
├── PrayerPage.qml        # Tab Salat (tanggal Hijriah, countdown, 7 kota, uji Azan Mekkah 5 waktu)
├── NotesPage.qml         # Tab Catatan auto-save + dialog konfirmasi hapus
├── SystemPage.qml        # Tab Sistem (4 KPI + Wi-Fi + IP + jaringan + perangkat)
├── KalenderPage.qml      # Kalender Masehi/Hijriah, libur, hari besar Islam
├── HariBesar.js          # Data libur SKB dan hari besar (tambah tiap tahun)
├── PoniTap.qml           # Area klik yang bisa dijangkau keyboard
├── PoniSegmented.qml     # Pill pilihan
├── SettingsPage.qml      # Tab Setelan v0.4.0 (Tampilan, Perilaku, Suara)
├── test_activities.py    # Test state & pengaturan (python3 -B test_activities.py)
├── qmldir                # Registrasi singleton PoniTheme
├── audio/                # 5 file Ogg Vorbis Azan Mekkah (subuh, zuhur, asar, magrib, isya)
├── icons/                # Ikon SVG Lucide
├── art/                  # Ilustrasi SVG (mosque.svg)
├── docs/                 # Preview screenshot v0.4.0 & dokumentasi
└── alarm-clock-elapsed.oga
```
