.pragma library

var HIJRI_MONTHS = [
    "Muharam", "Safar", "Rabiulawal", "Rabiulakhir",
    "Jumadilawal", "Jumadilakhir", "Rajab", "Syakban",
    "Ramadan", "Syawal", "Zulkaidah", "Zulhijah"
]

var HIJRI_SHORT = [
    "Muh", "Saf", "R.Awl", "R.Akh",
    "J.Awl", "J.Akh", "Raj", "Sya",
    "Ram", "Syw", "Z.Qdh", "Z.Hjh"
]

var GREG_SHORT = [
    "Jan", "Feb", "Mar", "Apr", "Mei", "Jun",
    "Jul", "Agu", "Sep", "Okt", "Nov", "Des"
]

function gregorianToJdn(y, m, d) {
    var a = Math.floor((14 - m) / 12)
    var y2 = y + 4800 - a
    var m2 = m + 12 * a - 3
    return d + Math.floor((153 * m2 + 2) / 5) + 365 * y2
        + Math.floor(y2 / 4) - Math.floor(y2 / 100) + Math.floor(y2 / 400) - 32045
}

function jdnToGregorian(jd) {
    var a = jd + 32044
    var b = Math.floor((4 * a + 3) / 146097)
    var c = a - Math.floor((146097 * b) / 4)
    var d = Math.floor((4 * c + 3) / 1461)
    var e = c - Math.floor((1461 * d) / 4)
    var m = Math.floor((5 * e + 2) / 153)
    var day = e - Math.floor((153 * m + 2) / 5) + 1
    var month = m + 3 - 12 * Math.floor(m / 10)
    var year = 100 * b + d - 4800 + Math.floor(m / 10)
    return { year: year, month: month, day: day }
}

// Government dates [hijriMonth, hijriDay, "yyyy-mm-dd", source]. A month listed here is shifted to
// match; every other month stays on the tabular estimate.
// shortcut: covers 1447-1449 H only, add the next SKB / sidang isbat dates each year.
var ANCHORS = [
    [7, 27, "2026-01-16", "SKB 2026"],
    [9, 1, "2026-02-19", "Sidang isbat"],
    [10, 1, "2026-03-21", "Sidang isbat"],
    [12, 10, "2026-05-27", "SKB 2026"],
    [1, 1, "2026-06-16", "SKB 2026"],
    [3, 12, "2026-08-25", "SKB 2026"],
    [7, 27, "2027-01-05", "SKB 2027"],
    [10, 1, "2027-03-10", "SKB 2027"],
    [12, 10, "2027-05-17", "SKB 2027"],
    [1, 1, "2027-06-06", "SKB 2027"],
    [3, 12, "2027-08-15", "SKB 2027"],
    [7, 27, "2027-12-26", "SKB 2027"]
]
var _anchors = null

function monthIndex(y, m) {
    return y * 12 + m - 1
}

function anchors() {
    if (_anchors) return _anchors
    _anchors = {}
    for (var i = 0; i < ANCHORS.length; ++i) {
        var a = ANCHORS[i], g = a[2].split("-")
        var jd = gregorianToJdn(+g[0], +g[1], +g[2]) - a[1] + 1
        var y = tabularFromJdn(jd + 14).year // mid-month: safe across new year
        _anchors[monthIndex(y, a[0])] = { jd: jd, source: a[3] }
    }
    return _anchors
}

// Where a month's date comes from; "" means tabular estimate.
function monthSource(y, m) {
    var a = anchors()[monthIndex(y, m)]
    return a ? a.source : ""
}

// First day of a month: the tabular date, pulled so every month up to an anchor stays 29 or 30 days.
function hijriToJdn(y, m, d) {
    var n = monthIndex(y, m), list = anchors()
    var start = tabularToJdn(y, m, 1), low = -Infinity, high = Infinity
    for (var key in list) {
        var k = n - key
        low = Math.max(low, list[key].jd + (k > 0 ? 29 : 30) * k)
        high = Math.min(high, list[key].jd + (k > 0 ? 30 : 29) * k)
    }
    return Math.max(low, Math.min(high, start)) + d - 1
}

function jdnToHijri(jd) {
    var t = tabularFromJdn(jd)
    var y = t.year, m = t.month
    if (jd < hijriToJdn(y, m, 1)) {
        if (--m < 1) { m = 12; --y }
    } else {
        var ny = m === 12 ? y + 1 : y, nm = m === 12 ? 1 : m + 1
        if (jd >= hijriToJdn(ny, nm, 1)) { y = ny; m = nm }
    }
    return {
        year: y,
        month: m,
        day: jd - hijriToJdn(y, m, 1) + 1,
        monthName: HIJRI_MONTHS[m - 1] || "",
        shortMonth: HIJRI_SHORT[m - 1] || ""
    }
}

function tabularFromJdn(jd) {
    // Tabular (arithmetic) Islamic calendar
    var l = jd - 1948440 + 10632
    var n = Math.floor((l - 1) / 10631)
    l = l - 10631 * n + 354
    var j = Math.floor((10985 - l) / 5316) * Math.floor((50 * l) / 17719)
        + Math.floor(l / 5670) * Math.floor((43 * l) / 15238)
    l = l - Math.floor((30 - j) / 15) * Math.floor((17719 * j) / 50)
        - Math.floor(j / 16) * Math.floor((15238 * j) / 43) + 29
    var m = Math.floor((24 * l) / 709)
    var d = l - Math.floor((709 * m) / 24)
    var y = 30 * n + j - 30
    return { year: y, month: m, day: d }
}

function tabularToJdn(y, m, d) {
    return d + Math.ceil(29.5 * (m - 1)) + (y - 1) * 354
        + Math.floor((3 + 11 * y) / 30) + 1948439
}

function gregorianToHijri(y, m, d) {
    return jdnToHijri(gregorianToJdn(y, m, d))
}

function hijriToGregorian(hy, hm, hd) {
    return jdnToGregorian(hijriToJdn(hy, hm, hd))
}

function hijriMonthLength(hy, hm) {
    var nextY = hm === 12 ? hy + 1 : hy
    var nextM = hm === 12 ? 1 : hm + 1
    return hijriToJdn(nextY, nextM, 1) - hijriToJdn(hy, hm, 1)
}

function formatHijri(h) {
    return h.day + " " + h.monthName + " " + h.year + " H"
}

function formatGregShort(g) {
    return g.day + " " + (GREG_SHORT[g.month - 1] || "") + " " + g.year
}

function hijriSpanForGregorianMonth(gYear, gMonth0) {
    var m = gMonth0 + 1
    var first = gregorianToHijri(gYear, m, 1)
    var lastDay = new Date(gYear, m, 0).getDate()
    var last = gregorianToHijri(gYear, m, lastDay)
    if (first.month === last.month && first.year === last.year)
        return first.monthName + " " + first.year + " H"
    if (first.year === last.year)
        return first.shortMonth + "–" + last.shortMonth + " " + last.year + " H"
    return first.shortMonth + " " + first.year + "–" + last.shortMonth + " " + last.year + " H"
}

function gregorianSpanForHijriMonth(hy, hm) {
    var len = hijriMonthLength(hy, hm)
    var first = hijriToGregorian(hy, hm, 1)
    var last = hijriToGregorian(hy, hm, len)
    if (first.month === last.month && first.year === last.year)
        return GREG_SHORT[first.month - 1] + " " + first.year
    if (first.year === last.year)
        return GREG_SHORT[first.month - 1] + "–" + GREG_SHORT[last.month - 1] + " " + last.year
    return GREG_SHORT[first.month - 1] + " " + first.year + "–" + GREG_SHORT[last.month - 1] + " " + last.year
}
