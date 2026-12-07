var MAX_RESPONSE_BYTES = 65536
var GEOCODE_COUNT = 8

var DEFAULT_CITY = {
  name: "Tangier",
  region: "Tanger-Tetouan-Al Hoceima, MA",
  lat: 35.76727,
  lon: -5.79975,
  zone: "Africa/Casablanca"
}

var BUILTIN_CITIES = [
  { name: "Tangier", region: "Tanger-Tetouan-Al Hoceima, MA", lat: 35.76727, lon: -5.79975, zone: "Africa/Casablanca" },
  { name: "Casablanca", region: "Casablanca-Settat, MA", lat: 33.58831, lon: -7.61138, zone: "Africa/Casablanca" },
  { name: "Rabat", region: "Rabat-Sale-Kenitra, MA", lat: 34.01325, lon: -6.83255, zone: "Africa/Casablanca" },
  { name: "Marrakesh", region: "Marrakesh-Safi, MA", lat: 31.63416, lon: -7.99994, zone: "Africa/Casablanca" },
  { name: "Fes", region: "Fes-Meknes, MA", lat: 34.03313, lon: -5.00028, zone: "Africa/Casablanca" },
  { name: "Agadir", region: "Souss-Massa, MA", lat: 30.42018, lon: -9.59815, zone: "Africa/Casablanca" },
  { name: "Tetouan", region: "Tanger-Tetouan-Al Hoceima, MA", lat: 35.57845, lon: -5.36837, zone: "Africa/Casablanca" },
  { name: "Meknes", region: "Fes-Meknes, MA", lat: 33.89352, lon: -5.54727, zone: "Africa/Casablanca" },
  { name: "Oujda", region: "Oriental, MA", lat: 34.68053, lon: -1.90764, zone: "Africa/Casablanca" },
  { name: "Kenitra", region: "Rabat-Sale-Kenitra, MA", lat: 34.26101, lon: -6.58020, zone: "Africa/Casablanca" },
  { name: "Nador", region: "Oriental, MA", lat: 35.16813, lon: -2.93352, zone: "Africa/Casablanca" },
  { name: "Chefchaouen", region: "Tanger-Tetouan-Al Hoceima, MA", lat: 35.16878, lon: -5.26360, zone: "Africa/Casablanca" },
  { name: "Al Hoceima", region: "Tanger-Tetouan-Al Hoceima, MA", lat: 35.25165, lon: -3.93723, zone: "Africa/Casablanca" },
  { name: "Essaouira", region: "Marrakesh-Safi, MA", lat: 31.51250, lon: -9.77000, zone: "Africa/Casablanca" },
  { name: "El Jadida", region: "Casablanca-Settat, MA", lat: 33.25492, lon: -8.50602, zone: "Africa/Casablanca" },
  { name: "Safi", region: "Marrakesh-Safi, MA", lat: 32.29939, lon: -9.23718, zone: "Africa/Casablanca" },
  { name: "Mohammedia", region: "Casablanca-Settat, MA", lat: 33.68607, lon: -7.38298, zone: "Africa/Casablanca" },
  { name: "Mecca", region: "Makkah, SA", lat: 21.42251, lon: 39.82616, zone: "Asia/Riyadh" },
  { name: "Medina", region: "Al Madinah, SA", lat: 24.46861, lon: 39.61417, zone: "Asia/Riyadh" },
  { name: "Dubai", region: "Dubai, AE", lat: 25.20485, lon: 55.27078, zone: "Asia/Dubai" },
  { name: "Riyadh", region: "Riyadh, SA", lat: 24.68773, lon: 46.72185, zone: "Asia/Riyadh" },
  { name: "Cairo", region: "Cairo, EG", lat: 30.06263, lon: 31.24967, zone: "Africa/Cairo" },
  { name: "Istanbul", region: "Istanbul, TR", lat: 41.01384, lon: 28.94966, zone: "Europe/Istanbul" },
  { name: "Tunis", region: "Tunis, TN", lat: 36.81897, lon: 10.16579, zone: "Africa/Tunis" },
  { name: "Algiers", region: "Algiers, DZ", lat: 36.75250, lon: 3.04197, zone: "Africa/Algiers" },
  { name: "Paris", region: "Ile-de-France, FR", lat: 48.85341, lon: 2.34880, zone: "Europe/Paris" },
  { name: "London", region: "England, GB", lat: 51.50853, lon: -0.12574, zone: "Europe/London" },
  { name: "Madrid", region: "Madrid, ES", lat: 40.41650, lon: -3.70256, zone: "Europe/Madrid" },
  { name: "New York", region: "New York, US", lat: 40.71427, lon: -74.00597, zone: "America/New_York" }
]

// Prayer metadata in chronological order (matching Elsewhen's 6-card rhythm)
var PRAYERS = [
  { key: "fajr",    apiKey: "Fajr",    arabic: "\u0627\u0644\u0641\u062c\u0631",     icon: "\udb81\udd9c", lit: false, isFard: true  },
  { key: "sunrise", apiKey: "Sunrise", arabic: "\u0627\u0644\u0634\u0631\u0648\u0642", icon: "\udb81\udd9a", lit: true,  isFard: false },
  { key: "dhuhr",   apiKey: "Dhuhr",   arabic: "\u0627\u0644\u0638\u0647\u0631",     icon: "\udb81\udda8", lit: true,  isFard: true  },
  { key: "asr",     apiKey: "Asr",     arabic: "\u0627\u0644\u0639\u0635\u0631",     icon: "\udb83\udf30", lit: true,  isFard: true  },
  { key: "maghrib", apiKey: "Maghrib", arabic: "\u0627\u0644\u0645\u063a\u0631\u0628", icon: "\udb81\udd9b", lit: true,  isFard: true  },
  { key: "isha",    apiKey: "Isha",    arabic: "\u0627\u0644\u0639\u0634\u0627\u0621", icon: "\udb81\udd94", lit: false, isFard: true  }
]

// Neutralize HTML/markup and control chars for plain-text sinks (tooltips, notifications).
function plainText(value, maxLen) {
  var s = String(value === undefined || value === null ? "" : value)
  s = s.replace(/[<>]/g, "").replace(/[\u0000-\u001F\u007F]/g, " ").replace(/\s+/g, " ").trim()
  var limit = maxLen || 120
  return s.length > limit ? s.slice(0, limit) : s
}

function isCoord(v, maxAbs) {
  if (v === undefined || v === null || v === "") return false
  var n = Number(v)
  return isFinite(n) && Math.abs(n) <= maxAbs
}

function normalizeCity(raw) {
  if (!raw || typeof raw !== "object") return Object.assign({}, DEFAULT_CITY)
  var name = plainText(raw.name, 60)
  if (name === "" || !isCoord(raw.lat, 90) || !isCoord(raw.lon, 180)) {
    return Object.assign({}, DEFAULT_CITY)
  }
  return {
    name: name,
    region: plainText(raw.region || "", 80),
    lat: Number(raw.lat),
    lon: Number(raw.lon),
    zone: plainText(raw.zone || "", 60)
  }
}

function pad2(n) {
  var x = Math.floor(Math.abs(Number(n) || 0))
  return x < 10 ? "0" + x : String(x)
}

function dateKeyFor(d) {
  return d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate())
}

function aladhanDateFor(d) {
  return pad2(d.getDate()) + "-" + pad2(d.getMonth() + 1) + "-" + d.getFullYear()
}

function aladhanUrl(d, city, method) {
  var c = normalizeCity(city)
  var url = "https://api.aladhan.com/v1/timings/" + aladhanDateFor(d)
    + "?latitude=" + encodeURIComponent(c.lat.toFixed(5))
    + "&longitude=" + encodeURIComponent(c.lon.toFixed(5))
  var m = Number(method)
  if (isFinite(m) && m > 0 && m <= 99) url += "&method=" + Math.floor(m)
  return url
}

function geocodeUrl(query) {
  return "https://geocoding-api.open-meteo.com/v1/search?count=" + GEOCODE_COUNT
    + "&language=en&format=json&name=" + encodeURIComponent(plainText(query, 60))
}

// Parse "05:44" or "05:44 (+01)" into minutes from midnight (0..1439), or null.
function parseHHMM(str) {
  var m = /^(\d{1,2}):(\d{2})/.exec(String(str || "").trim())
  if (!m) return null
  var h = parseInt(m[1], 10)
  var min = parseInt(m[2], 10)
  if (h < 0 || h > 23 || min < 0 || min > 59) return null
  return h * 60 + min
}

function parseAladhan(text) {
  if (typeof text !== "string" || text.length === 0 || text.length > MAX_RESPONSE_BYTES) return null
  var doc
  try { doc = JSON.parse(text) } catch (e) { return null }
  if (!doc || doc.code !== 200 || !doc.data || !doc.data.timings) return null

  var t = doc.data.timings
  var fajr = parseHHMM(t.Fajr)
  var sunrise = parseHHMM(t.Sunrise)
  var dhuhr = parseHHMM(t.Dhuhr)
  var asr = parseHHMM(t.Asr)
  var maghrib = parseHHMM(t.Maghrib)
  var isha = parseHHMM(t.Isha)
  if (fajr === null || sunrise === null || dhuhr === null || asr === null || maghrib === null || isha === null) {
    return null
  }

  var sunset = parseHHMM(t.Sunset)
  var imsak = parseHHMM(t.Imsak)
  var midnight = parseHHMM(t.Midnight)
  var lastThird = parseHHMM(t.Lastthird)

  var hijri = doc.data.date && doc.data.date.hijri ? doc.data.date.hijri : null
  var hijriEn = ""
  var hijriAr = ""
  if (hijri && hijri.day && hijri.month && hijri.year) {
    hijriEn = plainText(String(hijri.day) + " " + String(hijri.month.en || "") + " " + String(hijri.year), 60)
    hijriAr = plainText(String(hijri.day) + " " + String(hijri.month.ar || "") + " " + String(hijri.year), 60)
  }

  var methodName = doc.data.meta && doc.data.meta.method && doc.data.meta.method.name
    ? plainText(doc.data.meta.method.name, 50)
    : ""

  return {
    timings: {
      fajr: fajr,
      sunrise: sunrise,
      dhuhr: dhuhr,
      asr: asr,
      sunset: sunset !== null ? sunset : maghrib,
      maghrib: maghrib,
      isha: isha,
      imsak: imsak !== null ? imsak : (fajr - 10 + 1440) % 1440,
      midnight: midnight !== null ? midnight : 0,
      lastThird: lastThird !== null ? lastThird : 150
    },
    hijriEn: hijriEn,
    hijriAr: hijriAr,
    methodName: methodName
  }
}

function usesTwentyFourHour(pattern) {
  var s = String(pattern || "")
  return s.indexOf("AP") < 0 && s.indexOf("ap") < 0 && s.indexOf("a") < 0 && s.indexOf("t") < 0
}

function resolveHour24(settingVal, autoVal) {
  if (settingVal === true || settingVal === "true") return true
  if (settingVal === false || settingVal === "false") return false
  return !!autoVal
}

function formatMinutes(totalMinutes, hour24, amText, pmText) {
  var m = ((Math.round(Number(totalMinutes) || 0) % 1440) + 1440) % 1440
  var h = Math.floor(m / 60)
  var min = m % 60
  if (hour24) {
    return { time: pad2(h) + ":" + pad2(min), meridiem: "" }
  }
  var h12 = h % 12
  if (h12 === 0) h12 = 12
  return {
    time: String(h12) + ":" + pad2(min),
    meridiem: h >= 12 ? (pmText || "PM") : (amText || "AM")
  }
}

function formatDuration(minutes) {
  var m = Math.max(0, Math.round(Number(minutes) || 0))
  var h = Math.floor(m / 60)
  var rem = m % 60
  if (h === 0) return rem + "m"
  if (rem === 0) return h + "h"
  return h + "h " + rem + "m"
}

function formatSignedDelta(deltaMinutes) {
  var d = Math.round(Number(deltaMinutes) || 0)
  if (d === 0) return "now"
  return (d > 0 ? "+" : "-") + formatDuration(Math.abs(d))
}

function buildPrayerRows(timings, nowMinutesFloat, hour24, amText, pmText) {
  if (!timings) return []
  var nowMin = Number(nowMinutesFloat) || 0
  var raw = []
  var i
  for (i = 0; i < PRAYERS.length; i++) {
    var p = PRAYERS[i]
    var mins = timings[p.key]
    if (mins === undefined || mins === null) mins = 0
    raw.push({ meta: p, minutes: mins })
  }

  // Find next upcoming prayer (strictly >= floor(nowMin), or Fajr tomorrow if past Isha)
  var nextIdx = -1
  for (i = 0; i < raw.length; i++) {
    if (raw[i].minutes > nowMin - 0.5) {
      nextIdx = i
      break
    }
  }
  var nextIsTomorrow = false
  if (nextIdx < 0) {
    nextIdx = 0
    nextIsTomorrow = true
  }

  // Determine which prayer window we are currently inside
  var activeWindowIdx = -1
  for (i = raw.length - 1; i >= 0; i--) {
    if (nowMin >= raw[i].minutes) {
      activeWindowIdx = i
      break
    }
  }

  var rows = []
  for (i = 0; i < raw.length; i++) {
    var item = raw[i]
    var meta = item.meta
    var formatted = formatMinutes(item.minutes, hour24, amText, pmText)
    var isNext = (i === nextIdx)
    var isCurrent = (i === activeWindowIdx)
    var passed = nextIsTomorrow ? true : (i < nextIdx)
    var deltaMin = isNext && nextIsTomorrow
      ? Math.round((item.minutes + 1440) - nowMin)
      : Math.round(item.minutes - nowMin)

    var winStart = item.minutes / 1440
    var winEnd = (i < raw.length - 1 ? raw[i + 1].minutes : 1440) / 1440

    rows.push({
      key: meta.key,
      arabic: meta.arabic,
      icon: meta.icon,
      lit: meta.lit,
      isFard: meta.isFard,
      minutes: item.minutes,
      progress: item.minutes / 1440,
      windowStart: winStart,
      windowEnd: winEnd,
      time: formatted.time,
      meridiem: formatted.meridiem,
      fullTime: formatted.meridiem !== "" ? formatted.time + " " + formatted.meridiem : formatted.time,
      isNext: isNext,
      isCurrent: isCurrent,
      passed: passed,
      status: isNext ? "next" : (passed ? "passed" : "upcoming"),
      deltaMinutes: deltaMin,
      deltaLabel: formatSignedDelta(deltaMin),
      absDuration: formatDuration(Math.abs(deltaMin))
    })
  }
  return rows
}

function nextPrayerRow(rows) {
  if (!Array.isArray(rows) || rows.length === 0) return null
  for (var i = 0; i < rows.length; i++) if (rows[i].isNext) return rows[i]
  return rows[0]
}

// Evaluate due notifications for the 5 fard prayers.
// Returns [{ id, kind: "before"|"now", row, beforeMinutes }]
function dueNotifications(rows, nowMinutesFloat, dateKey, notifyBeforeMinutes, notifiedMap) {
  if (!Array.isArray(rows) || rows.length === 0) return []
  var nowMin = Math.floor(Number(nowMinutesFloat) || 0)
  var before = Math.max(0, Math.min(60, Math.floor(Number(notifyBeforeMinutes) || 0)))
  var seen = notifiedMap || {}
  var out = []

  for (var i = 0; i < rows.length; i++) {
    var r = rows[i]
    if (!r.isFard) continue

    if (before > 0) {
      var preTarget = r.minutes - before
      var preId = dateKey + ":" + r.key + ":pre"
      if (preTarget >= 0 && nowMin === preTarget && !seen[preId]) {
        out.push({ id: preId, kind: "before", row: r, beforeMinutes: before })
      }
    }

    var nowId = dateKey + ":" + r.key + ":now"
    if (nowMin === r.minutes && !seen[nowId]) {
      out.push({ id: nowId, kind: "now", row: r, beforeMinutes: 0 })
    }
  }
  return out
}

// Offline + geocoder city search
function searchBuiltinCities(query, limit) {
  var q = plainText(query, 60).toLowerCase()
  var cap = limit || 6
  var out = []
  for (var i = 0; i < BUILTIN_CITIES.length; i++) {
    var c = BUILTIN_CITIES[i]
    if (q === "" || c.name.toLowerCase().indexOf(q) >= 0 || c.region.toLowerCase().indexOf(q) >= 0) {
      out.push(c)
      if (out.length >= cap) break
    }
  }
  return out
}

function parseGeocode(text) {
  if (typeof text !== "string" || text.length === 0 || text.length > MAX_RESPONSE_BYTES) return []
  var doc
  try { doc = JSON.parse(text) } catch (e) { return [] }
  if (!doc || !Array.isArray(doc.results)) return []
  var out = []
  var seen = {}
  for (var i = 0; i < doc.results.length && out.length < GEOCODE_COUNT; i++) {
    var r = doc.results[i] || {}
    var name = plainText(r.name, 60)
    if (name === "" || !isCoord(r.latitude, 90) || !isCoord(r.longitude, 180)) continue
    var parts = []
    if (r.admin1 && plainText(r.admin1, 40) !== name) parts.push(plainText(r.admin1, 40))
    if (r.country_code) parts.push(plainText(r.country_code, 8))
    var region = parts.join(", ")
    var key = name.toLowerCase() + "|" + region.toLowerCase()
    if (seen[key]) continue
    seen[key] = true
    out.push({
      name: name,
      region: region,
      lat: Number(r.latitude),
      lon: Number(r.longitude),
      zone: plainText(r.timezone || "", 60)
    })
  }
  return out
}

function mergeCityResults(offline, remote, limit) {
  var cap = limit || 8
  var out = (offline || []).slice(0, cap)
  var i, j
  for (i = 0; i < (remote || []).length && out.length < cap; i++) {
    var r = remote[i]
    var dup = false
    for (j = 0; j < out.length; j++) {
      if (Math.abs(out[j].lat - r.lat) < 0.05 && Math.abs(out[j].lon - r.lon) < 0.05) {
        dup = true
        break
      }
    }
    if (!dup) out.push(r)
  }
  return out
}

function moveSelection(current, step, count) {
  if (count <= 0) return 0
  return ((current + step) % count + count) % count
}

// Opaque blend of two colors: matches Elsewhen's row surface shading.
function mix(from, to, t) {
  var r = from.r + (to.r - from.r) * t
  var g = from.g + (to.g - from.g) * t
  var b = from.b + (to.b - from.b) * t
  return typeof Qt !== "undefined" ? Qt.rgba(r, g, b, 1) : { r: r, g: g, b: b, a: 1 }
}

if (typeof module !== "undefined") {
  module.exports = {
    DEFAULT_CITY: DEFAULT_CITY,
    BUILTIN_CITIES: BUILTIN_CITIES,
    PRAYERS: PRAYERS,
    plainText: plainText,
    normalizeCity: normalizeCity,
    dateKeyFor: dateKeyFor,
    aladhanDateFor: aladhanDateFor,
    aladhanUrl: aladhanUrl,
    geocodeUrl: geocodeUrl,
    parseHHMM: parseHHMM,
    parseAladhan: parseAladhan,
    usesTwentyFourHour: usesTwentyFourHour,
    resolveHour24: resolveHour24,
    formatMinutes: formatMinutes,
    formatDuration: formatDuration,
    formatSignedDelta: formatSignedDelta,
    buildPrayerRows: buildPrayerRows,
    nextPrayerRow: nextPrayerRow,
    dueNotifications: dueNotifications,
    searchBuiltinCities: searchBuiltinCities,
    parseGeocode: parseGeocode,
    mergeCityResults: mergeCityResults,
    moveSelection: moveSelection,
    mix: mix
  }
}
