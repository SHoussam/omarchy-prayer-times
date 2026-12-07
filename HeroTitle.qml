import QtQuick
import qs.Commons
import qs.Commons as Commons

// "Prayer [Crescent] Times" under an arched caption, mirroring Elsewhen's HeroTitle.
Column {
  id: hero

  property string caption: ""
  property color captionColor: dim
  property bool captionClickable: true
  property string leftWord: "Prayer"
  property string rightWord: "Times"
  property color foreground: Commons.Color.foreground
  property color dim: Qt.darker(foreground, 1.55)
  property color accent: "#E5C736"
  property string fontFamily: Style.font.family
  property bool qiblaMode: false

  signal captionClicked()
  signal emblemClicked()

  function spinOpening() {
    openSpin.stop()
    openSpin.from = -360
    openSpin.to = 0
    openSpin.restart()
  }

  spacing: Style.space(2)

  ArcText {
    width: parent.width
    text: hero.caption
    rise: Style.space(6)
    color: captionHover.hovered && hero.captionClickable ? hero.foreground : hero.captionColor
    fontFamily: hero.fontFamily
    pixelSize: Style.font.caption

    HoverHandler {
      id: captionHover
      cursorShape: hero.captionClickable ? Qt.PointingHandCursor : Qt.ArrowCursor
    }

    TapHandler {
      enabled: hero.captionClickable
      onTapped: hero.captionClicked()
    }
  }

  Row {
    anchors.horizontalCenter: parent.horizontalCenter
    spacing: Style.space(9)

    TitleWord { text: hero.leftWord }

    Item {
      id: heroIcon
      anchors.verticalCenter: parent.verticalCenter
      implicitWidth: Math.round(Style.font.display * 1.3)
      implicitHeight: Math.round(Style.font.display * 1.3)

      property real spin: 0

      Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: "\u00d7"
        color: heroMouse.containsMouse ? hero.foreground : hero.dim
        font.family: hero.fontFamily
        font.pixelSize: Math.round(heroIcon.width * 0.8)
        opacity: hero.qiblaMode ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
      }

      CrescentEmblem {
        anchors.fill: parent
        color: hero.foreground
        accent: hero.accent
        spin: heroIcon.spin
        opacity: hero.qiblaMode ? 0 : 1
        visible: opacity > 0
        scale: heroMouse.containsMouse ? 1.06 : 1.0
        Behavior on opacity { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
      }

      MouseArea {
        id: heroMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor
        onClicked: hero.emblemClicked()
      }

      NumberAnimation {
        id: openSpin
        target: heroIcon
        property: "spin"
        duration: Style.duration(900)
        easing.type: Easing.OutQuart
      }
    }

    TitleWord { text: hero.rightWord }
  }

  component TitleWord: Text {
    anchors.verticalCenter: parent.verticalCenter
    textFormat: Text.PlainText
    color: hero.foreground
    font.family: hero.fontFamily
    font.pixelSize: Style.font.title
    font.weight: Font.DemiBold
  }
}
