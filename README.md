# Poniden by utiedev

Notch desktop bergaya Dynamic Island untuk **CachyOS dan KDE Plasma 6 di Wayland**. Hadir dengan desain kapsul obsidian **NotchOS** yang menempel mulus di tepi atas layar lewat *concave bezel fillets*, animasi mata idle, indikator baterai & audio real-time, serta 8 modul produktivitas yang ringan dan responsif.

[Unduh rilis terbaru (v0.4.0)](https://github.com/azlan07/Poniden/releases/latest) · [Dokumentasi Fitur & Stack](docs/FITUR-DAN-STACK.md) · [Lisensi MIT](LICENSE)

## Preview

![Poniden: notch pintar untuk KDE Plasma 6, developed by utiedev](docs/promo-1.png)

![Mode bubble, popup, dan 6 gaya mata Poniden](docs/promo-2.png)

![Enam gaya mata Poniden dengan ekspresi Tidur, Bertanya, Senang, dan Kaget](docs/preview-mata.png)

![Beranda Widgets Poniden v0.4.0 dengan cuaca Open-Meteo, strip Minggu Ini, dan ringkasan perangkat](docs/preview-beranda.png)

<details>
<summary>Lihat preview To-do & Kalender Hijriah, Salat 5 Waktu, Media FX, Sistem Wi-Fi/IP, dan Setelan</summary>

![Tab To-do 3 kolom dengan kalender perbandingan Masehi dan Hijriah](docs/preview-todo.png)

![Tab Salat dengan tanggal Hijriah, jadwal offline NOAA, dan Azan Mekkah 5 waktu](docs/preview-salat.png)

![Tab Media MPRIS dengan ambient visualizer Listrik, Kode, dan Hujan](docs/preview-media.png)

![Tab Sistem dengan 4 kartu KPI, informasi Wi-Fi, IP lokal, dan kecepatan jaringan](docs/preview-sistem.png)

![Tab Kalender dengan libur nasional, cuti bersama, kegiatan, dan acara berpengingat](docs/preview-kalender.png)

![Tab Setelan v0.4.0 dengan 6 gaya mata, ukuran mata, ekspresi, 3 layout Beranda, dan 4 tema](docs/preview-setelan.png)

</details>

## Fitur

- **Mode Bubble (assistive touch):** mata dalam satu bulatan yang bisa digeser ke mana saja; klik untuk membuka panel sebagai popup. Nyalakan/matikan lewat tombol **Jadi bubble** di sebelah menu bawah panel, menu tray, Setelan → Perilaku, atau shortcut global `Meta+Alt+B` (aktifkan sekali lewat menu tray → *Shortcut bubble*).
- **Pilihan saat aplikasi penuh:** tetap tampil, sembunyi, atau otomatis jadi bubble.
- **Sumber suara azan:** pilih file sendiri (oga, ogg, opus, mp3, wav, flac) terpisah untuk Subuh dan untuk waktu lainnya (Setelan → Suara).
- **Mata baru:** *Sharingan* dan *Mangekyo* (menggantikan *Riak* dan *Pusaran*), total 6 gaya.
- **Ekspresi mata:** *Tidur, Bertanya, Senang, Kaget* untuk semua gaya. Mode *Otomatis* memainkannya bergantian dan tidur sebentar setelah 3 menit.
- **Notch Interaktif & Compact:** Mode idle ramping (`30px`) dengan 6 gaya mata (*NotchOS, Biasa, Kucing, Buas, Sharingan, Mangekyo*) dan 3 pilihan ukuran mata. Saat musik/audio menyala di mode idle, bulatan **indikator baterai** tampil di sisi kiri bersama mata di tengah dan 5-bar waveform di kanan. Arahkan kursor untuk melihat cincin baterai, jam tabular, dan waveform, atau klik untuk membuka panel penuh.
- **Beranda (Widgets):** Menampilkan kartu cuaca gradien biru langit (suhu saat ini + rentang High/Low dari [Open-Meteo](https://open-meteo.com/)), pencarian kota manual & deteksi perkiraan IP via [ipapi.co](https://ipapi.co/) hanya saat diklik, strip **Minggu Ini** dengan ringkasan tugas aktif, serta ringkasan perangkat. Tersedia 3 layout Beranda (*Ringkas*, *2 Kartu*, *Cuaca*).
- **To-do & Kalender Hijriah ⇄ Masehi:** Layout 3 kolom dengan penghitung progres, tambah/edit/hapus tugas dan pengingat opsional, serta kalender interaktif 3 mode (**`M⇄H`** perbandingan Masehi & Hijriah, **`H`** kalender Hijriah penuh, dan **`M`** kalender Masehi). Klik tanggal mana pun untuk melihat perbandingan langsungnya.
- **Salat & Azan Mekkah 5 Waktu:** Menghitung perkiraan jadwal offline (NOAA + sudut Indonesia) untuk 7 kota Indonesia dengan tampilan tanggal Hijriah hari ini, countdown waktu berikutnya, serta **5 file rekaman Azan Masjidil Haram, Mekkah terpisah** (*Subuh/Fajr, Zuhur, Asar, Magrib, Isya*). Klik kartu waktu salat untuk uji pratinjau audio, lengkap dengan slider volume azan 0–100%.
- **Media (MPRIS2 + Live Visualizer):** Kontrol playback MPRIS lengkap dengan scrubber bar dan ambient visualizer ringan (**Listrik**, **Kode**, **Hujan**) yang otomatis aktif hanya saat musik berjalan.
- **Fokus (Pomodoro), Shelf, & Catatan:** Timer Pomodoro dengan cincin 96px, 4 ronde, kustom durasi & volume alarm; Shelf referensi lokal 3 kolom drag-in/drag-out tanpa menyalin file; serta Catatan lokal auto-save dengan baris pertama sebagai judul otomatis.
- **Sistem (Telemetri Linux + Wi-Fi & IP):** 4 kartu KPI live setiap 1,5 detik (`CPU`, `RAM`, `Disk /`, `Suhu CPU` + nama sensor `hwmon`), informasi **Wi-Fi** (SSID, kekuatan sinyal %, pita frekuensi), **IP lokal sekarang** (klik untuk menyalin), kecepatan jaringan `↓ / ↑`, kernel, dan uptime.
- **Peringatan baterai:** 15% muncul alert kuning berbunyi; 10% alarm merah berulang (30 detik) sampai ditutup atau charger dicolok.
- **Kalender:** kalender Masehi ⇄ Hijriah dengan libur nasional dan cuti bersama 2026–2027 (SKB 3 Menteri), hari besar Islam, penjelasan penanggalan Hijriah, serta tanda sendiri: kegiatan (rentang tanggal) dan acara satu hari dengan jam pengingat.
- **Assistive touch:** tombol **Jadi bubble** mengubah notch menjadi bulatan yang terbang ke tempatnya dan bisa digeser.
- **Setelan & 4 Tema NotchOS:** 4 palet tema (*Klasik, Terang, Gelap, Brutal*), 6 gaya mata + ukuran mata + ekspresi dengan pratinjau yang bisa diklik, 3 layout Beranda, ukuran notch ringkas, pilihan perilaku saat jendela fullscreen/maximized (tampil, sembunyi, bubble) (alert Pomodoro & Azan tetap naik ke `LayerOverlay`), dan animasi yang menghormati `ReducedMotion` & `KDE AnimationDurationFactor`.

## Menjalankan di CachyOS

Poniden membutuhkan KDE Plasma 6 di Wayland, Python 3, PySide6/Qt 6.12 atau lebih baru, LayerShellQt, dan PipeWire. Pada CachyOS yang sudah diperbarui, pasang dependensinya dengan:

```bash
sudo pacman -S --needed pyside6 layer-shell-qt plasma-workspace plasma-pa pipewire-audio qt6-svg iw
```

Unduh **Source code (zip)** dari halaman rilis, ekstrak, buka terminal di folder hasil ekstrak, lalu jalankan:

```bash
bash poni.sh
```

Alternatifnya, ambil versi pengembangan dengan `git clone https://github.com/azlan07/Poniden.git`, lalu jalankan `bash poni.sh` dari direktori repo.

Untuk autostart, pilih **Jalankan saat masuk KDE** dari menu tray. Sebelum mengganti versi, pilih **Keluar** di tray lalu jalankan launcher versi baru. Preferensi, tugas, dan catatan disimpan per pengguna melalui QSettings.

## Kredit dan lisensi

Dikembangkan oleh **utiedev**. Poniden tumbuh dari sesi prototyping dan percakapan dengan **GPT-6.1 Sol**, lalu bentuk, design system NotchOS, dan perilakunya disempurnakan lewat uji langsung di CachyOS.

Kode Poniden tersedia dengan [Lisensi MIT](LICENSE). Rekaman alarm dan Azan Mekkah 5 waktu memiliki atribusi sumber di [Kredit audio](AUDIO.md). Ikon navigasi berasal dari [Lucide](https://lucide.dev/icons/) dan memakai [lisensi ikon](icons/LICENSE) tersendiri.
