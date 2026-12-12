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

function jdnToHijri(jd) {
    // Tabular Islamic / Kuwaiti JDN conversion (fast, offline, accurate)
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
    return {
        year: y,
        month: m,
        day: d,
        monthName: HIJRI_MONTHS[m - 1] || "",
        shortMonth: HIJRI_SHORT[m - 1] || ""
    }
}

function hijriToJdn(y, m, d) {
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
