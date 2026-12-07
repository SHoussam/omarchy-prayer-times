import QtQuick
import qs.Commons
import qs.Commons as Commons

// A prayer's position along the 24-hour day: midnight to midnight, with the city's
// real daylight band (Sunrise -> Sunset), a subtle current-time hairline, and the
// prayer's own sun or moon marker — matching Elsewhen's DaylightStrip aesthetic.
Item {
  id: strip

  property bool ready: true
  property real prayerProgress: 0
  property real nowProgress: 0
  property real daylightStart: 0.28
  property real daylightEnd: 0.72
  property real windowStart: 0
  property real windowEnd: 0
  property bool lit: true
  property bool isNext: false
  property bool passed: false
  property bool hovered: false
  property real moonPhase: 0.25
  property color foreground: Commons.Color.foreground
  property color fainter: Qt.darker(foreground, 2.1)
  property color daylightMarker: "#E5C736"
  property string fontFamily: Style.font.family

  readonly property int trackHeight: Math.max(2, Style.space(3))
  readonly property bool mirrored: LayoutMirroring.enabled
  function fx(fraction) { return mirrored ? 1 - fraction : fraction }

  height: Style.space(18)

  Rectangle {
    id: track
    visible: strip.ready
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    height: strip.trackHeight
    radius: height / 2
    color: Util.alpha(strip.foreground, 0.10)

    // Real daylight band (Sunrise to Sunset)
    Rectangle {
      readonly property real x0: Math.max(0, Math.min(1, strip.daylightStart))
      readonly property real x1: Math.max(x0, Math.min(1, strip.daylightEnd))
      x: parent.width * (strip.mirrored ? 1 - x1 : x0)
      width: Math.max(1, parent.width * (x1 - x0))
      height: parent.height
      radius: parent.radius
      color: Util.alpha(strip.foreground, 0.28)
    }

    // Subtle highlighted span showing remaining time to the next prayer
    Rectangle {
      visible: strip.isNext && strip.nowProgress < strip.prayerProgress
      readonly property real a: Math.max(0, Math.min(1, strip.nowProgress))
      readonly property real b: Math.max(a, Math.min(1, strip.prayerProgress))
      x: parent.width * (strip.mirrored ? 1 - b : a)
      width: Math.max(1, parent.width * (b - a))
      height: parent.height
      radius: parent.radius
      color: Util.alpha(strip.daylightMarker, 0.55)
    }

    // Current time hairline tick across all 6 strips so you see "now" sweeping down the day
    Rectangle {
      id: nowTick
      width: Math.max(1.5, Style.space(2))
      height: Math.max(7, Style.space(8))
      radius: width / 2
      x: Math.round(parent.width * strip.fx(Math.max(0, Math.min(1, strip.nowProgress))) - width / 2)
      y: (parent.height - height) / 2
      color: strip.isNext ? Util.alpha(strip.foreground, 0.72) : Util.alpha(strip.foreground, 0.30)
    }

    // Soft halo behind the next prayer's marker
    Rectangle {
      visible: strip.isNext
      width: marker.width + Style.space(6)
      height: width
      radius: width / 2
      anchors.centerIn: marker
      color: Util.alpha(strip.lit ? strip.daylightMarker : strip.foreground, 0.22)
    }

    // The prayer's own marker: gold sun disc for daytime prayers, real lunar phase for Fajr/Isha
    Rectangle {
      id: marker
      width: Math.max(8, Style.space(10))
      height: width
      radius: width / 2
      x: Math.round(parent.width * strip.fx(Math.max(0, Math.min(1, strip.prayerProgress))) - width / 2)
      y: (parent.height - height) / 2
      color: strip.lit ? strip.daylightMarker : "transparent"
      opacity: strip.passed && !strip.hovered ? 0.58 : 1.0

      MoonDot {
        anchors.fill: parent
        visible: !strip.lit
        phase: strip.moonPhase
        color: strip.foreground
      }

      Behavior on x { NumberAnimation { duration: Style.duration(350); easing.type: Easing.OutCubic } }
      Behavior on opacity { NumberAnimation { duration: Style.duration(140) } }
    }
  }

  // Subtle sunrise ↑ and sunset ↓ cues on hover (matching Elsewhen's Tangier hover detail)
  Text {
    readonly property real rx: track.width * strip.fx(strip.daylightStart)
    x: Math.max(0, Math.min(strip.width - width, rx - width - Style.space(3)))
    anchors.verticalCenter: parent.verticalCenter
    anchors.verticalCenterOffset: -Style.space(2)
    textFormat: Text.PlainText
    text: "\u2191"
    color: strip.fainter
    font.family: strip.fontFamily
    font.pixelSize: Style.font.caption
    opacity: strip.hovered && Math.abs(rx - (marker.x + marker.width / 2)) > Style.space(14) ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(160) } }
  }

  Text {
    readonly property real sx: track.width * strip.fx(strip.daylightEnd)
    x: Math.max(0, Math.min(strip.width - width, sx + Style.space(3)))
    anchors.verticalCenter: parent.verticalCenter
    anchors.verticalCenterOffset: Style.space(2)
    textFormat: Text.PlainText
    text: "\u2193"
    color: strip.fainter
    font.family: strip.fontFamily
    font.pixelSize: Style.font.caption
    opacity: strip.hovered && Math.abs(sx - (marker.x + marker.width / 2)) > Style.space(14) ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(160) } }
  }
}
