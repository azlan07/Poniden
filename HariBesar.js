.pragma library
.import "HijriCalendar.js" as Hijri

// Hari libur nasional (cuti: false) dan cuti bersama (cuti: true).
// Sumber: SKB 3 Menteri 1497/2025 (2026) dan 1205/2026 (2027), dipublikasikan setneg.go.id.
var YEARS = [2026, 2027]
var HOLIDAYS = {}

function add(dates, name, cuti) {
    dates.split(" ").forEach(function (d) { HOLIDAYS[d] = { name: name, cuti: !!cuti } })
}

add("2026-01-01", "Tahun Baru Masehi")
add("2026-01-16", "Isra Mikraj Nabi Muhammad SAW")
add("2026-02-17", "Tahun Baru Imlek 2577")
add("2026-02-16", "Cuti bersama Imlek", true)
add("2026-03-19", "Hari Suci Nyepi 1948")
add("2026-03-18", "Cuti bersama Nyepi", true)
add("2026-03-21 2026-03-22", "Idulfitri 1447 H")
add("2026-03-20 2026-03-23 2026-03-24", "Cuti bersama Idulfitri", true)
add("2026-04-03", "Wafat Yesus Kristus")
add("2026-04-05", "Paskah")
add("2026-05-01", "Hari Buruh Internasional")
add("2026-05-14", "Kenaikan Yesus Kristus")
add("2026-05-15", "Cuti bersama Kenaikan Yesus Kristus", true)
add("2026-05-27", "Iduladha 1447 H")
add("2026-05-28", "Cuti bersama Iduladha", true)
add("2026-05-31", "Hari Raya Waisak 2570 BE")
add("2026-06-01", "Hari Lahir Pancasila")
add("2026-06-16", "Tahun Baru Islam 1448 H")
add("2026-08-17", "Proklamasi Kemerdekaan RI")
add("2026-08-25", "Maulid Nabi Muhammad SAW")
add("2026-12-25", "Hari Raya Natal")
add("2026-12-24", "Cuti bersama Natal", true)

add("2027-01-01", "Tahun Baru Masehi")
add("2027-01-05 2027-12-26", "Isra Mikraj Nabi Muhammad SAW")
add("2027-02-06", "Tahun Baru Imlek 2578")
add("2027-02-05", "Cuti bersama Imlek", true)
add("2027-03-08", "Hari Suci Nyepi 1949")
add("2027-03-10 2027-03-11", "Idulfitri 1448 H")
add("2027-03-09 2027-03-12 2027-03-15", "Cuti bersama Idulfitri", true)
add("2027-03-26", "Wafat Yesus Kristus")
add("2027-03-25", "Cuti bersama Wafat Yesus Kristus", true)
add("2027-03-28", "Paskah")
add("2027-05-01", "Hari Buruh Internasional")
add("2027-05-06", "Kenaikan Yesus Kristus")
add("2027-05-17", "Iduladha 1448 H")
add("2027-05-18", "Cuti bersama Iduladha", true)
add("2027-05-20", "Hari Raya Waisak 2571 BE")
add("2027-05-19", "Cuti bersama Waisak", true)
add("2027-06-01", "Hari Lahir Pancasila")
add("2027-06-06", "Tahun Baru Islam 1449 H")
add("2027-08-15", "Maulid Nabi Muhammad SAW")
add("2027-08-17", "Proklamasi Kemerdekaan RI")
add("2027-12-25", "Hari Raya Natal")
add("2027-12-24", "Cuti bersama Natal", true)

var ISLAMIC = [
    { m: 1, d: 1, name: "Tahun Baru Islam", info: "Awal tahun Hijriah. Penanggalan dihitung sejak hijrah Nabi Muhammad SAW dari Makkah ke Madinah (622 M), ditetapkan pada masa Khalifah Umar bin Khattab." },
    { m: 1, d: 9, name: "Puasa Tasua", info: "Puasa sunnah yang mengiringi Asyura." },
    { m: 1, d: 10, name: "Asyura", info: "Hari diselamatkannya Nabi Musa AS. Dianjurkan puasa sunnah." },
    { m: 3, d: 12, name: "Maulid Nabi SAW", info: "Peringatan kelahiran Nabi Muhammad SAW. Di Indonesia menjadi hari libur nasional." },
    { m: 7, d: 27, name: "Isra Mikraj", info: "Perjalanan malam Nabi SAW dari Masjidil Haram ke Masjidil Aqsa lalu naik ke Sidratulmuntaha, saat salat lima waktu diwajibkan." },
    { m: 8, d: 15, name: "Nisfu Syakban", info: "Pertengahan Syakban. Banyak muslim mengisinya dengan doa dan ibadah malam." },
    { m: 9, d: 1, name: "Awal Ramadan", info: "Mulai puasa wajib sebulan penuh. Di Indonesia ditetapkan lewat sidang isbat." },
    { m: 9, d: 17, name: "Nuzulul Quran", info: "Peringatan turunnya wahyu pertama Al-Quran." },
    { m: 9, d: 21, name: "Sepuluh malam terakhir", info: "Waktu mencari Lailatulqadar, malam yang lebih baik dari seribu bulan, terutama pada malam ganjil." },
    { m: 10, d: 1, name: "Idulfitri", info: "Hari raya setelah Ramadan. Zakat fitrah ditunaikan sebelum salat Id. Hari ini haram berpuasa." },
    { m: 12, d: 9, name: "Puasa Arafah", info: "Jamaah haji wukuf di Arafah. Yang tidak berhaji dianjurkan berpuasa." },
    { m: 12, d: 10, name: "Iduladha", info: "Hari raya kurban, mengenang ketaatan Nabi Ibrahim AS dan Ismail AS. Hari ini haram berpuasa." },
    { m: 12, d: 11, name: "Hari Tasyrik", info: "11–13 Zulhijah: hari makan dan minum, haram berpuasa. Penyembelihan kurban masih boleh." }
]

var GUIDE = [
    ["Apa itu kalender Hijriah", "Kalender bulan (qamariyah): satu bulan mengikuti satu putaran bulan mengelilingi bumi, 29 atau 30 hari. Setahun 354 atau 355 hari, sekitar 11 hari lebih pendek dari Masehi. Karena itu Ramadan dan hari raya maju tiap tahun dan berputar melewati semua musim dalam ±33 tahun."],
    ["Pergantian hari", "Hari Hijriah dimulai saat magrib, bukan tengah malam. Malam 1 Ramadan jatuh pada sore hari sebelum tanggal Masehi yang tertera. Kalender ini menampilkan tanggal pada siang harinya."],
    ["Dua belas bulan", "1 Muharam, 2 Safar, 3 Rabiulawal, 4 Rabiulakhir, 5 Jumadilawal, 6 Jumadilakhir, 7 Rajab, 8 Syakban, 9 Ramadan, 10 Syawal, 11 Zulkaidah, 12 Zulhijah."],
    ["Empat bulan haram", "Zulkaidah, Zulhijah, Muharam, dan Rajab dimuliakan (QS At-Taubah: 36). Amal dan dosa di dalamnya bernilai lebih berat."],
    ["Cara penetapan di Indonesia", "Kementerian Agama memakai hisab dan rukyat, lalu memutuskan lewat sidang isbat. Kriteria MABIMS: tinggi hilal minimal 3° dan elongasi 6,4°. Muhammadiyah memakai hisab Kalender Hijriah Global Tunggal, sehingga kadang berbeda satu hari."],
    ["Puasa sunnah rutin", "Senin dan Kamis; Ayyamulbidh tanggal 13, 14, 15 tiap bulan (kecuali 13 Zulhijah); enam hari di bulan Syawal."],
    ["Akurasi kalender ini", "Bulan bertanda Sidang isbat atau SKB mengikuti tanggal pemerintah. Bulan lain memakai hisab tabular (perkiraan) dan bisa selisih 1 hari. Tanggal SKB untuk Ramadan, Idulfitri, dan Iduladha masih dapat diubah Menteri Agama. Ikuti pengumuman resmi untuk ibadah."]
]

function iso(g) {
    return g.year + "-" + String(g.month).padStart(2, "0") + "-" + String(g.day).padStart(2, "0")
}

function eventsOn(h) {
    return ISLAMIC.filter(function (e) { return e.m === h.month && e.d === h.day })
}

// Islamic days of one Hijri year, in calendar order.
function islamicYear(hy) {
    return ISLAMIC.map(function (e) {
        var g = Hijri.hijriToGregorian(hy, e.m, e.d)
        return { name: e.name, info: e.info, hijri: e.d + " " + Hijri.HIJRI_MONTHS[e.m - 1],
                 date: g, iso: iso(g), source: Hijri.monthSource(hy, e.m) }
    })
}

// Holiday and Islamic days of one date; g = {year, month, day}.
function dayEvents(g) {
    var rows = []
    var holiday = HOLIDAYS[iso(g)]
    if (holiday)
        rows.push({ name: holiday.name, kind: holiday.cuti ? "Cuti bersama" : "Libur nasional" })
    eventsOn(Hijri.gregorianToHijri(g.year, g.month, g.day)).forEach(function (e) {
        // The national holiday row already names it.
        if (!holiday || holiday.cuti || holiday.name.indexOf(e.name.split(" ")[0]) < 0)
            rows.push({ name: e.name, kind: "Hari besar Islam" })
    })
    return rows
}
