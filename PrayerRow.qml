import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// One prayer card: name, status/countdown, sky glyph, Arabic name & period
// (cross-fading to detail on hover), time + relative offset, over its 24h strip.
// Mirrors Elsewhen's CityRow geometry, typography, and surface shading.
Rectangle {
  id: row

  required property var modelData
  required property int index
  property var panel

  readonly property color foreground: panel.foreground
  readonly property color dim: panel.dim
  readonly property color fainter: panel.fainter
  readonly property string fontFamily: panel.fontFamily

  readonly property var r: (panel && panel.prayerRows && panel.prayerRows[index]) ? panel.prayerRows[index] : modelData
  readonly property bool isNext: !!r.isNext
  readonly property bool passed: !!r.passed && !isNext
  readonly property bool picked: panel.focusIndex === index && !panel.changeCitySelected
  readonly property bool lit: rowHover.hovered || picked

  // Lightest on the next upcoming prayer, darkest on passed prayers.
  readonly property real nextFill: 0.11
  readonly property real phaseFill: isNext ? nextFill : (passed ? 0.035 : 0.07)
  readonly property real hoverLift: 0.05

  readonly property int pad: Style.space(15)
  readonly property int stripGap: Style.space(9)

  width: parent.width
  implicitHeight: (pad - panel.capGap) + rowLabels.implicitHeight + stripGap + strip.trackHeight + pad
  radius: Style.cornerRadius
  color: Model.mix(Commons.Color.popups.background, foreground,
    picked ? nextFill + hoverLift : rowHover.hovered ? phaseFill + hoverLift : phaseFill)

  z: lit ? 1 : 0

  HoverHandler { id: rowHover }

  // Subtle gold indicator along left edge of the next upcoming prayer
  Rectangle {
    visible: row.isNext
    anchors.left: parent.left
    anchors.top: parent.top
    anchors.bottom: parent.bottom
    anchors.topMargin: Style.space(10)
    anchors.bottomMargin: Style.space(10)
    width: Math.max(2, Style.space(2))
    radius: width / 2
    color: row.panel.daylightMarker
  }

  Column {
    id: rowLabels
    anchors.left: parent.left
    anchors.leftMargin: Style.spacing.rowPaddingX
    anchors.right: timeBlock.left
    anchors.rightMargin: Style.spacing.xl
    anchors.top: parent.top
    anchors.topMargin: row.pad - row.panel.capGap
    spacing: Style.space(2)

    RowLayout {
      width: parent.width
      spacing: Style.space(7)

      TextMetrics {
        id: nameMetrics
        font.family: row.fontFamily
        font.pixelSize: Style.font.subtitle
        font.weight: Font.DemiBold
        text: row.panel.prayerName(row.r.key)
      }

      Text {
        Layout.fillWidth: true
        Layout.maximumWidth: Math.ceil(nameMetrics.advanceWidth) + 2
        Layout.minimumWidth: 0
        Layout.alignment: Qt.AlignBaseline
        textFormat: Text.PlainText
        text: row.panel.prayerName(row.r.key)
        color: row.passed && !row.lit ? row.dim : row.foreground
        font.family: row.fontFamily
        font.pixelSize: Style.font.subtitle
        font.weight: Font.DemiBold
        elide: Text.ElideRight
      }

      Item { Layout.fillWidth: true }

      // Sky period label beside the icon (aligned like Elsewhen's temperature)
      Caption {
        Layout.alignment: Qt.AlignBaseline
        text: row.panel.prayerPeriod(row.r.key)
        visible: text !== ""
        color: row.isNext ? row.dim : row.fainter
      }

      // Sky-phase icon (aligned like Elsewhen's weather glyph)
      Caption {
        Layout.alignment: Qt.AlignBaseline
        text: row.r.icon || ""
        visible: text !== ""
        color: row.isNext ? row.panel.daylightMarker : (row.passed ? row.fainter : row.dim)
        font.pixelSize: Style.font.bodySmall
      }
    }

    // Subtitle line: Arabic name + status, cross-fading to detail on hover.
    Item {
      width: parent.width
      implicitHeight: subLine.implicitHeight

      Row {
        id: subLine
        spacing: Style.space(5)
        opacity: rowHover.hovered ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Style.duration(110) } }

        Caption {
          text: row.r.arabic || ""
          color: row.isNext ? row.foreground : row.dim
        }

        Caption {
          visible: row.isNext || !row.r.isFard
          text: "\u00b7"
          color: row.fainter
        }

        Caption {
          visible: row.isNext || !row.r.isFard
          text: row.isNext ? row.panel.strings.t("status.next") : row.panel.strings.t("period.sunrise")
          color: row.isNext ? row.panel.daylightMarker : row.fainter
        }
      }

      Row {
        spacing: Style.space(5)
        opacity: rowHover.hovered ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Style.duration(110) } }

        Caption {
          text: row.panel.rowHoverDetail(row.r)
          color: row.foreground
        }

        Caption {
          visible: row.r.isFard
          text: "\u00b7"
          color: row.fainter
        }

        Caption {
          visible: row.r.isFard
          text: row.panel.notifyEnabled
            ? row.panel.strings.t("hover.alertOn")
            : row.panel.strings.t("hover.alertOff")
          color: row.panel.notifyEnabled ? row.panel.daylightMarker : row.fainter
        }
      }
    }
  }

  PrayerStrip {
    id: strip
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.leftMargin: Style.spacing.rowPaddingX
    anchors.rightMargin: Style.spacing.rowPaddingX
    anchors.verticalCenter: parent.bottom
    anchors.verticalCenterOffset: -(row.pad + trackHeight / 2)

    ready: true
    prayerProgress: row.r.progress
    nowProgress: row.panel.nowProgress
    daylightStart: row.panel.daylightStart
    daylightEnd: row.panel.daylightEnd
    windowStart: row.r.windowStart
    windowEnd: row.r.windowEnd
    lit: row.r.lit
    isNext: row.isNext
    passed: row.passed
    hovered: rowHover.hovered
    moonPhase: row.panel.moonPhase
    foreground: row.foreground
    fainter: row.fainter
    daylightMarker: row.panel.daylightMarker
    fontFamily: row.fontFamily
  }

  Column {
    id: timeBlock
    width: Math.max(row.panel.timeColumnWidth, implicitWidth)
    anchors.right: parent.right
    anchors.rightMargin: Style.spacing.rowPaddingX
    anchors.verticalCenter: rowLabels.verticalCenter
    spacing: Style.space(1)

    LinkRow {
      id: timeLine
      anchors.right: parent.right
      spacing: Style.spacing.xs
      onClicked: row.panel.toggleHour24()

      Text {
        id: bigTime
        textFormat: Text.PlainText
        text: row.r.time || "--:--"
        color: row.passed && !row.lit ? row.dim : row.foreground
        font.family: row.fontFamily
        font.pixelSize: Style.font.heading
        font.weight: Font.DemiBold
      }

      Caption {
        anchors.baseline: bigTime.baseline
        text: row.r.meridiem || ""
        visible: text !== ""
        color: timeLine.hovered ? row.foreground : (row.passed ? row.fainter : row.dim)
      }
    }

    Caption {
      anchors.right: parent.right
      text: row.isNext ? row.panel.rowStatusShort(row.r) : (row.r.deltaLabel || "")
      color: row.isNext ? row.panel.daylightMarker : row.fainter
    }
  }

  component Caption: Text {
    textFormat: Text.PlainText
    color: row.dim
    font.family: row.fontFamily
    font.pixelSize: Style.font.caption
  }

  component LinkRow: Row {
    id: link
    signal clicked()
    readonly property bool hovered: linkHover.hovered
    HoverHandler {
      id: linkHover
      cursorShape: Qt.PointingHandCursor
    }
    TapHandler { onTapped: link.clicked() }
  }
}
