.pragma library

var DEG = Math.PI / 180
var RAD = 180 / Math.PI

// Kaaba coordinates in Mecca
var KAABA_LAT = 21.4225
var KAABA_LON = 39.8262
var EARTH_RADIUS_KM = 6371

// Mean synodic month against a known new moon (2000-01-06 18:14 UTC)
var SYNODIC_MONTH = 29.530588853
var KNOWN_NEW_MOON_JD = 2451550.1

function moonPhase(ms) {
  var jd = Number(ms) / 86400000 + 2440587.5
  var p = ((jd - KNOWN_NEW_MOON_JD) / SYNODIC_MONTH) % 1
  return p < 0 ? p + 1 : p
}

function moonLitOutline(phase, r, steps) {
  var n = steps || 24
  var theta = 2 * Math.PI * Number(phase)
  var squash = Math.cos(theta)
  var side = Number(phase) > 0.5 ? -1 : 1
  var out = []
  var i, t
  for (i = 0; i <= n; i++) {
    t = Math.PI * i / n
    out.push({ x: side * r * Math.sin(t), y: -r * Math.cos(t) })
  }
  for (i = n; i >= 0; i--) {
    t = Math.PI * i / n
    out.push({ x: side * r * squash * Math.sin(t), y: -r * Math.cos(t) })
  }
  return out
}

// Initial bearing (degrees clockwise from North, 0..360) and great-circle distance (km) to Kaaba.
function qiblaInfo(lat, lon) {
  var p1 = Number(lat) * DEG
  var p2 = KAABA_LAT * DEG
  var dl = (KAABA_LON - Number(lon)) * DEG

  var y = Math.sin(dl) * Math.cos(p2)
  var x = Math.cos(p1) * Math.sin(p2) - Math.sin(p1) * Math.cos(p2) * Math.cos(dl)
  var bearing = (Math.atan2(y, x) * RAD + 360) % 360

  var dlat = p2 - p1
  var a = Math.sin(dlat / 2) * Math.sin(dlat / 2)
        + Math.cos(p1) * Math.cos(p2) * Math.sin(dl / 2) * Math.sin(dl / 2)
  var dist = 2 * EARTH_RADIUS_KM * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a))

  var dirs = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
  var cardinal = dirs[Math.round(bearing / 45) % 8]

  return {
    bearing: bearing,
    rounded: Math.round(bearing),
    cardinal: cardinal,
    distanceKm: Math.round(dist)
  }
}

// Offline astronomical fallback prayer times (minutes from local midnight)
// using Morocco defaults (Fajr 19 deg, Isha 17 deg, Shafi/Maliki Asr factor 1,
// +5 min Dhuhr/Maghrib precaution). Used only while waiting for or without Aladhan API.
function fallbackTimings(lat, lon, dateObj, tzOffsetMinutes) {
  var d = dateObj || new Date()
  var year = d.getFullYear()
  var month = d.getMonth() + 1
  var day = d.getDate()
  var jd = Math.floor(365.25 * (year + 4716)) + Math.floor(30.6001 * (month + 1)) + day - 1524.5
  if (month <= 2) {
    year -= 1
    month += 12
    jd = Math.floor(365.25 * (year + 4716)) + Math.floor(30.6001 * (month + 1)) + day - 1524.5
  }
  var n = jd - 2451545.0
  var g = ((357.529 + 0.98560028 * n) % 360 + 360) % 360
  var q = ((280.459 + 0.98564736 * n) % 360 + 360) % 360
  var L = ((q + 1.915 * Math.sin(g * DEG) + 0.020 * Math.sin(2 * g * DEG)) % 360 + 360) % 360
  var e = 23.439 - 0.00000036 * n
  var ra = Math.atan2(Math.cos(e * DEG) * Math.sin(L * DEG), Math.cos(L * DEG)) * RAD / 15
  ra = ((ra % 24) + 24) % 24
  var decl = Math.asin(Math.sin(e * DEG) * Math.sin(L * DEG)) * RAD
  var eqt = q / 15 - ra
  if (eqt > 12) eqt -= 24
  if (eqt < -12) eqt += 24

  var tzHours = (tzOffsetMinutes !== undefined ? tzOffsetMinutes : -d.getTimezoneOffset()) / 60
  var noonHours = 12 + tzHours - lon / 15 - eqt

  function hourAngle(altDeg) {
    var cosH = (Math.sin(altDeg * DEG) - Math.sin(lat * DEG) * Math.sin(decl * DEG))
             / (Math.cos(lat * DEG) * Math.cos(decl * DEG))
    if (cosH < -1 || cosH > 1) return null
    return Math.acos(cosH) * RAD / 15
  }

  function toMin(hours) {
    var m = Math.round(hours * 60)
    return ((m % 1440) + 1440) % 1440
  }

  var riseH = hourAngle(-0.833) || 6
  var fajrH = hourAngle(-19) || (riseH + 1.5)
  var ishaH = hourAngle(-17) || (riseH + 1.3)
  var asrAlt = Math.atan(1 / (1 + Math.tan(Math.abs(lat - decl) * DEG))) * RAD
  var asrH = hourAngle(asrAlt) || 3

  var fajr = toMin(noonHours - fajrH)
  var sunrise = toMin(noonHours - riseH)
  var dhuhr = toMin(noonHours + 5 / 60)
  var asr = toMin(noonHours + asrH)
  var sunset = toMin(noonHours + riseH)
  var maghrib = toMin(noonHours + riseH + 5 / 60)
  var isha = toMin(noonHours + ishaH)
  var nightLen = ((fajr + 1440) - sunset) % 1440
  var midnight = (sunset + Math.round(nightLen / 2)) % 1440
  var lastThird = (sunset + Math.round(nightLen * 2 / 3)) % 1440
  var imsak = (fajr - 10 + 1440) % 1440

  return {
    fajr: fajr,
    sunrise: sunrise,
    dhuhr: dhuhr,
    asr: asr,
    sunset: sunset,
    maghrib: maghrib,
    isha: isha,
    imsak: imsak,
    midnight: midnight,
    lastThird: lastThird
  }
}

if (typeof module !== "undefined") {
  module.exports = {
    moonPhase: moonPhase,
    moonLitOutline: moonLitOutline,
    qiblaInfo: qiblaInfo,
    fallbackTimings: fallbackTimings
  }
}
