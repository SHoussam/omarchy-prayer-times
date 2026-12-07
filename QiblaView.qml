import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// Qibla compass, Hijri date, night-time markers (Imsak, Midnight, Last Third),
// calculation method, and alert toggle — revealed when tapping the hero crescent.
Column {
  id: view

  property var panel
  property var qibla: ({ bearing: 98, rounded: 98, cardinal: "E", distanceKm: 4710 })
  property string hijriEn: ""
  property string hijriAr: ""
  property string methodName: ""
  property string imsakTime: "--:--"
  property string midnightTime: "--:--"
  property string lastThirdTime: "--:--"
  property color foreground: Commons.Color.foreground
  property color dim: Qt.darker(foreground, 1.55)
  property color fainter: Qt.darker(foreground, 2.1)
  property color accent: "#E5C736"
  property string fontFamily: Style.font.family

  spacing: Style.spacing.md

  // Compass card
  Rectangle {
    width: parent.width
    implicitHeight: compassCol.implicitHeight + Style.space(28)
    radius: Style.cornerRadius
    color: Model.mix(Commons.Color.popups.background, view.foreground, 0.06)

    Column {
      id: compassCol
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.margins: Style.space(14)
      spacing: Style.space(10)

      Canvas {
        id: compassCanvas
        width: Style.space(156)
        height: Style.space(156)
        anchors.horizontalCenter: parent.horizontalCenter
        renderStrategy: Canvas.Cooperative

        property real bearing: view.qibla ? view.qibla.bearing : 98
        onBearingChanged: requestPaint()

        Connections {
          target: view
          function onForegroundChanged() { compassCanvas.requestPaint() }
          function onAccentChanged() { compassCanvas.requestPaint() }
        }

        onPaint: {
          var ctx = getContext("2d")
          ctx.reset()
          var cx = width / 2
          var cy = height / 2
          var r = Math.min(width, height) / 2 - 14
          if (r <= 4) return

          ctx.save()
          ctx.translate(cx, cy)

          // Outer dial ring
          ctx.beginPath()
          ctx.arc(0, 0, r, 0, Math.PI * 2)
          ctx.fillStyle = Util.alpha(view.foreground, 0.04)
          ctx.fill()
          ctx.lineWidth = 1.2
          ctx.strokeStyle = Util.alpha(view.foreground, 0.25)
          ctx.stroke()

          // Inner subtle guide circle
          ctx.beginPath()
          ctx.arc(0, 0, r * 0.62, 0, Math.PI * 2)
          ctx.lineWidth = 1
          ctx.strokeStyle = Util.alpha(view.foreground, 0.10)
          ctx.stroke()

          // 36 dial ticks (major every 90 deg)
          for (var deg = 0; deg < 360; deg += 10) {
            var rad = (deg - 90) * Math.PI / 180
            var major = (deg % 90 === 0)
            var mid = (deg % 30 === 0)
            var inner = r - (major ? 8 : mid ? 5 : 3)
            ctx.beginPath()
            ctx.moveTo(Math.cos(rad) * inner, Math.sin(rad) * inner)
            ctx.lineTo(Math.cos(rad) * r, Math.sin(rad) * r)
            ctx.lineWidth = major ? 1.5 : 1
            ctx.strokeStyle = Util.alpha(view.foreground, major ? 0.55 : mid ? 0.28 : 0.14)
            ctx.stroke()
          }

          // Qibla needle rotated to bearing (clockwise from North)
          ctx.save()
          ctx.rotate(bearing * Math.PI / 180)

          // Tail
          ctx.beginPath()
          ctx.moveTo(0, r * 0.45)
          ctx.lineTo(0, 0)
          ctx.lineWidth = 1.5
          ctx.strokeStyle = Util.alpha(view.foreground, 0.30)
          ctx.stroke()

          // Gold pointer toward Mecca
          ctx.beginPath()
          ctx.moveTo(0, -r + 6)
          ctx.lineTo(5.5, -r + 18)
          ctx.lineTo(0, -r + 14)
          ctx.lineTo(-5.5, -r + 18)
          ctx.closePath()
          ctx.fillStyle = view.accent
          ctx.fill()

          ctx.beginPath()
          ctx.moveTo(0, 0)
          ctx.lineTo(0, -r + 14)
          ctx.lineWidth = 2.2
          ctx.strokeStyle = view.accent
          ctx.stroke()

          ctx.restore()

          // Center pivot dot
          ctx.beginPath()
          ctx.arc(0, 0, 3.5, 0, Math.PI * 2)
          ctx.fillStyle = view.foreground
          ctx.fill()

          ctx.restore()
        }

        // Cardinal letters placed cleanly as QML PlainText
        Cardinal { text: "N"; anchors.top: parent.top; anchors.horizontalCenter: parent.horizontalCenter; color: view.foreground }
        Cardinal { text: "S"; anchors.bottom: parent.bottom; anchors.horizontalCenter: parent.horizontalCenter }
        Cardinal { text: "E"; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter }
        Cardinal { text: "W"; anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter }
      }

      Column {
        width: parent.width
        spacing: Style.space(2)

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          textFormat: Text.PlainText
          text: view.qibla.rounded + "\u00b0 " + view.qibla.cardinal + "  \u00b7  "
            + view.panel.strings.t("qibla.distance").arg(Commons.I18n.formatNumber(view.qibla.distanceKm))
          color: view.foreground
          font.family: view.fontFamily
          font.pixelSize: Style.font.bodySmall
          font.weight: Font.DemiBold
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          visible: view.hijriEn !== ""
          textFormat: Text.PlainText
          text: view.hijriEn
          color: view.dim
          font.family: view.fontFamily
          font.pixelSize: Style.font.caption
        }

        Text {
          anchors.horizontalCenter: parent.horizontalCenter
          visible: view.hijriAr !== ""
          textFormat: Text.PlainText
          text: "\u200F" + view.hijriAr
          color: view.fainter
          font.family: view.fontFamily
          font.pixelSize: Style.font.caption
        }
      }
    }
  }

  // Night times & metadata cards
  GridLayout {
    width: parent.width
    columns: 2
    columnSpacing: Style.spacing.md
    rowSpacing: Style.spacing.md

    StatTile { label: view.panel.strings.t("qibla.imsak"); value: view.imsakTime }
    StatTile { label: view.panel.strings.t("qibla.midnight"); value: view.midnightTime }
    StatTile { label: view.panel.strings.t("qibla.lastThird"); value: view.lastThirdTime }
    StatTile { label: view.panel.strings.t("qibla.method"); value: view.methodName !== "" ? view.methodName : "Morocco" }
  }

  // Interactive notification toggle row
  Rectangle {
    width: parent.width
    implicitHeight: alertRow.implicitHeight + Style.space(20)
    radius: Style.cornerRadius
    color: Model.mix(Commons.Color.popups.background, view.foreground, alertHover.hovered ? 0.12 : 0.07)

    HoverHandler {
      id: alertHover
      cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
      onTapped: view.panel.toggleNotify()
    }

    RowLayout {
      id: alertRow
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.leftMargin: Style.spacing.rowPaddingX
      anchors.rightMargin: Style.spacing.rowPaddingX
      spacing: Style.space(8)

      Text {
        textFormat: Text.PlainText
        text: view.panel.notifyEnabled ? "\udb80\udc9a" : "\udb80\udc9b"
        color: view.panel.notifyEnabled ? view.accent : view.fainter
        font.family: view.fontFamily
        font.pixelSize: Style.font.body
      }

      Text {
        Layout.fillWidth: true
        textFormat: Text.PlainText
        text: view.panel.strings.t("qibla.alerts")
        color: view.foreground
        font.family: view.fontFamily
        font.pixelSize: Style.font.bodySmall
        font.weight: Font.DemiBold
      }

      Text {
        textFormat: Text.PlainText
        text: !view.panel.notifyEnabled
          ? view.panel.strings.t("qibla.alertsOff")
          : (view.panel.notifyBeforeMinutes > 0
              ? view.panel.strings.t("qibla.alertsOn").arg(view.panel.notifyBeforeMinutes)
              : view.panel.strings.t("qibla.alertsAtOnly"))
        color: view.panel.notifyEnabled ? view.dim : view.fainter
        font.family: view.fontFamily
        font.pixelSize: Style.font.caption
      }
    }
  }

  component Cardinal: Text {
    textFormat: Text.PlainText
    color: view.fainter
    font.family: view.fontFamily
    font.pixelSize: Style.font.caption
    font.weight: Font.DemiBold
  }

  component StatTile: Rectangle {
    property string label: ""
    property string value: ""
    Layout.fillWidth: true
    implicitHeight: tileCol.implicitHeight + Style.space(18)
    radius: Style.cornerRadius
    color: Model.mix(Commons.Color.popups.background, view.foreground, 0.06)

    Column {
      id: tileCol
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.leftMargin: Style.space(12)
      anchors.rightMargin: Style.space(12)
      spacing: Style.space(2)

      Text {
        textFormat: Text.PlainText
        text: parent.parent.label
        color: view.fainter
        font.family: view.fontFamily
        font.pixelSize: Style.font.caption
      }

      Text {
        width: parent.width
        textFormat: Text.PlainText
        text: parent.parent.value
        color: view.foreground
        font.family: view.fontFamily
        font.pixelSize: Style.font.bodySmall
        font.weight: Font.DemiBold
        elide: Text.ElideRight
      }
    }
  }
}
