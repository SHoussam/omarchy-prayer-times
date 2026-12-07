# Prayer Times for Omarchy

Daily Islamic prayer times for the Omarchy shell bar, crafted in the visual language of Omarchy's built-in **Elsewhen** world clock — featuring an arched live countdown header, six daylight-shaded prayer cards (**Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha**), a built-in **Qibla compass & Hijri calendar view**, inline city search, and desktop prayer notifications.

<p align="center">
  <img src="preview.png" alt="Prayer Times Omarchy plugin showing daily prayer cards and Qibla compass" width="760">
</p>

## Features

- **Minimal bar icon**: Crescent icon on the Omarchy bar with a hover tooltip showing the next prayer and countdown. Right-click to refresh timings.
- **Six daily cards**: Fajr, Sunrise (Shuruq), Dhuhr, Asr, Maghrib, and Isha with Arabic names, phase-shaded cards, next-prayer highlight, and 24-hour daylight progress strips with sun and live lunar-phase moon markers.
- **Qibla compass & Islamic details**: Click the center crescent emblem (or press `q` / `Space`) to view the exact Qibla bearing and distance to Mecca, Hijri date (English and Arabic), **Imsak**, **Midnight**, **Last Third**, calculation method, and a one-click alert toggle.
- **Worldwide city search**: Click the bottom button or the arched header (or press `c` / `+`) to pick any city worldwide. Calculation methods auto-detect by location (e.g., Morocco Ministry of Habous, Umm al-Qura, ISNA, MWL, Egyptian, Diyanet) and can be overridden in settings.
- **Offline fallback**: Built-in astronomical calculation displays timings immediately before network responses arrive or while offline.
- **Prayer notifications**: Desktop alerts 10 minutes before and at each of the five daily prayers (customizable or toggleable anytime).

## Installation

Install and enable directly with the Omarchy CLI:

```bash
omarchy plugin add https://github.com/SHoussam/omarchy-prayer-times --enable
```

Optional: place it in a specific slot on your bar:

```bash
omarchy bar put io.github.shoussam.prayer-times --before omarchy.weather
```

## Removal

Remove the plugin cleanly with:

```bash
omarchy plugin remove io.github.shoussam.prayer-times
```

## Configuration

Settings can be changed from inside the panel (change city, toggle 12h/24h by clicking any time, toggle alerts in the Qibla view) or via `omarchy bar set`:

```bash
# Toggle 12h / 24h display
omarchy bar set io.github.shoussam.prayer-times hour24 false --json

# Enable or disable notifications
omarchy bar set io.github.shoussam.prayer-times notify true --json

# Set reminder lead time in minutes (0 = at prayer time only)
omarchy bar set io.github.shoussam.prayer-times notifyBeforeMinutes 10 --json

# Override Aladhan calculation method ID (0 = auto by location)
omarchy bar set io.github.shoussam.prayer-times method 0 --json
```

### Keyboard shortcuts (while panel is open)

| Key | Action |
| --- | --- |
| `Up` / `Down` | Move focus across cards and the city button |
| `t` | Toggle 12-hour / 24-hour time format |
| `q` or `Space` | Toggle Qibla compass & Hijri details view |
| `c` or `+` | Open city search |
| `n` | Toggle prayer notifications |
| `r` | Refresh prayer timings |
| `Esc` | Close search / Qibla view / panel |

### IPC commands

```bash
omarchy-shell io.github.shoussam.prayer-times toggle
omarchy-shell io.github.shoussam.prayer-times qibla
omarchy-shell io.github.shoussam.prayer-times refresh
omarchy-shell io.github.shoussam.prayer-times times
```

## External Dependencies & Privacy

This plugin is pure QML and JavaScript running inside `omarchy-shell`. It requires no elevated privileges, no extra packages, and no compiled binaries.

- **`curl`** (included with Omarchy): performs read-only HTTPS GET requests to:
  - `https://api.aladhan.com/v1/timings/...` — fetches daily prayer timings and Hijri dates for the selected coordinates (checked once per day or on city change/manual refresh).
  - `https://geocoding-api.open-meteo.com/v1/search?...` — resolves city coordinates only while actively typing in the city search box.
- **`omarchy-notification-send`** (included with Omarchy): sends desktop prayer notifications when alerts are enabled.

## License

[MIT](LICENSE) © 2026 Houssam Salek
