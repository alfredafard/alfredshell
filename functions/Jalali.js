.pragma library

function toJalali(gy, gm, gd) {
    var g_d_m = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334]
    var gy2 = (gm > 2) ? (gy + 1) : gy
    var days = 355666 + (365 * gy) + Math.floor((gy2 + 3) / 4) - Math.floor((gy2 + 99) / 100) + Math.floor((gy2 + 399) / 400) + gd + g_d_m[gm - 1]
    var jy = -1595 + (33 * Math.floor(days / 12053))
    days %= 12053
    jy += 4 * Math.floor(days / 1461)
    days %= 1461
    if (days > 365) {
        jy += Math.floor((days - 1) / 365)
        days = (days - 1) % 365
    }
    var jm, jd
    if (days < 186) {
        jm = 1 + Math.floor(days / 31)
        jd = 1 + (days % 31)
    } else {
        jm = 7 + Math.floor((days - 186) / 30)
        jd = 1 + ((days - 186) % 30)
    }
    return { year: jy, month: jm, day: jd }
}

var monthNamesFa = ["فروردین", "اردیبهشت", "خرداد", "تیر", "مرداد", "شهریور", "مهر", "آبان", "آذر", "دی", "بهمن", "اسفند"]
var monthNamesEn = ["Farvardin", "Ordibehesht", "Khordad", "Tir", "Mordad", "Shahrivar", "Mehr", "Aban", "Azar", "Dey", "Bahman", "Esfand"]

function formatJalali(dateObj, lang) {
    if (!dateObj) return ""
    var j = toJalali(dateObj.getFullYear(), dateObj.getMonth() + 1, dateObj.getDate())
    var mName = (lang === "fa" ? monthNamesFa : monthNamesEn)[j.month - 1] || ""
    return j.day + " " + mName + " " + j.year
}

function formatJalaliShort(dateObj) {
    if (!dateObj) return ""
    var j = toJalali(dateObj.getFullYear(), dateObj.getMonth() + 1, dateObj.getDate())
    var m = j.month < 10 ? "0" + j.month : "" + j.month
    var d = j.day < 10 ? "0" + j.day : "" + j.day
    return j.year + "/" + m + "/" + d
}
