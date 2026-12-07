import QtQuick
import qs.Commons
import qs.Commons as Commons
import "Arc.js" as Arc

// One line of text arched over what sits below it, matching Elsewhen's header.
Item {
  id: root

  property string text: ""
  property real rise: 6
  property string fontFamily: Style.font.family
  property int pixelSize: Style.font.caption
  property color color: Commons.Color.foreground

  FontMetrics {
    id: metrics
    font.family: root.fontFamily
    font.pixelSize: root.pixelSize
  }

  // Flatten scripts that shape/join or run RTL so they render properly.
  readonly property bool flat: /[\u0300-\u036F\u0590-\u08FF\u0900-\u0DFF\u0E00-\u0EFF\u1000-\u109F\u1780-\u17FF\uFB1D-\uFDFF\uFE70-\uFEFF\uD800-\uDFFF]/.test(text)
  readonly property var glyphs: flat ? [] : text.split("")

  readonly property var placed: {
    var _ = metrics.font.family + metrics.font.pixelSize
    var widths = []
    for (var i = 0; i < glyphs.length; i++) widths.push(metrics.advanceWidth(glyphs[i]))
    return Arc.layout(widths, rise, false)
  }

  readonly property real slack: Math.round(metrics.height / 2)

  implicitWidth: flat ? Math.ceil(flatText.implicitWidth) + 2 * slack : Math.ceil(placed.width) + 2 * slack
  implicitHeight: flat ? Math.ceil(flatText.implicitHeight) : Math.ceil(placed.height + metrics.height)

  readonly property real originX: (width - placed.width) / 2

  Text {
    id: flatText
    visible: root.flat
    anchors.horizontalCenter: parent.horizontalCenter
    textFormat: Text.PlainText
    text: root.flat ? root.text : ""
    color: root.color
    font.family: root.fontFamily
    font.pixelSize: root.pixelSize
  }

  Repeater {
    model: root.glyphs.length

    Text {
      required property int index
      readonly property string glyph: root.glyphs[index] || ""
      readonly property var spot: root.placed.chars[index] || { x: 0, y: 0, rotation: 0 }

      width: metrics.advanceWidth(glyph)
      height: metrics.height
      horizontalAlignment: Text.AlignHCenter
      verticalAlignment: Text.AlignVCenter

      x: root.originX + spot.x
      y: spot.y
      rotation: spot.rotation
      transformOrigin: Item.Center

      textFormat: Text.PlainText
      text: glyph
      color: root.color
      font.family: root.fontFamily
      font.pixelSize: root.pixelSize
      renderType: Text.QtRendering
    }
  }
}
