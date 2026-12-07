import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// Bottom bordered button that opens into an inline city picker,
// matching Elsewhen's "+ Add a city" button and match list.
Column {
  id: search

  property string buttonText: "+ Change city"
  property string placeholderText: "Search city…"
  property string searchingText: "Searching places…"
  property string noMatchesText: "No matching cities"
  property var remoteResults: []
  property bool searching: false
  property bool hasCursor: false
  property real fontSize: Style.font.bodySmall
  property color foreground: Commons.Color.foreground
  property color dim: Qt.darker(foreground, 1.55)
  property color fainter: Qt.darker(foreground, 2.1)
  property string fontFamily: Style.font.family

  property bool active: false
  readonly property string query: field.text
  property int selectedIndex: 0

  readonly property var matches: {
    if (!active) return []
    var offline = Model.searchBuiltinCities(query, 6)
    return Model.mergeCityResults(offline, remoteResults, 8)
  }

  signal queryEdited(string text)
  signal picked(var city)
  signal dismissed()

  onQueryChanged: {
    selectedIndex = 0
    if (active) queryEdited(query)
  }
  onMatchesChanged: if (selectedIndex >= matches.length) selectedIndex = 0

  function start() {
    selectedIndex = 0
    active = true
    Qt.callLater(function() { field.text = ""; field.forceActiveFocus() })
  }

  function stop() {
    active = false
    field.text = ""
    dismissed()
  }

  function pick(city) {
    picked(city)
    stop()
  }

  function pickSelected() {
    if (matches.length > 0) pick(matches[Util.clamp(selectedIndex, 0, matches.length - 1)])
  }

  spacing: Style.spacing.md

  Button {
    width: parent.width
    height: field.implicitHeight
    visible: !search.active
    text: search.buttonText
    fontSize: search.fontSize
    foreground: search.foreground
    fontFamily: search.fontFamily
    bordered: true
    hasCursor: search.hasCursor
    onClicked: search.start()
  }

  TextField {
    id: field
    visible: search.active
    width: parent.width
    trailingPadding: closeButton.width + Style.space(8)
    placeholderText: search.placeholderText
    foreground: search.foreground
    Keys.onEscapePressed: search.stop()
    Keys.onReturnPressed: search.pickSelected()
    Keys.onEnterPressed: search.pickSelected()
    Keys.onUpPressed: search.selectedIndex = Model.moveSelection(search.selectedIndex, -1, search.matches.length)
    Keys.onDownPressed: search.selectedIndex = Model.moveSelection(search.selectedIndex, 1, search.matches.length)

    PanelActionButton {
      id: closeButton
      anchors.right: parent.right
      anchors.rightMargin: Style.space(4)
      anchors.verticalCenter: parent.verticalCenter
      iconText: "\u2715"
      fontSize: Style.font.bodySmall
      tooltipText: Commons.I18n.t("common.cancel")
      foreground: search.dim
      hoverColor: search.foreground
      fontFamily: search.fontFamily
      onClicked: search.stop()
    }
  }

  Column {
    width: parent.width
    visible: search.active
    spacing: Style.space(2)

    Repeater {
      model: search.matches

      CursorSurface {
        id: item
        required property var modelData
        required property int index

        width: parent.width
        implicitHeight: Style.spacing.popupRowHeight
        foreground: search.foreground
        hasCursor: search.selectedIndex === index

        Row {
          anchors.left: parent.left
          anchors.leftMargin: Style.spacing.xl
          anchors.right: parent.right
          anchors.rightMargin: Style.spacing.xl
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.spacing.md
          clip: true

          TextMetrics {
            id: cityNameMetrics
            font: cityNameText.font
            text: item.modelData.name
          }

          Text {
            id: cityNameText
            width: Math.min(Math.ceil(cityNameMetrics.advanceWidth) + 1, parent.width)
            textFormat: Text.PlainText
            text: item.modelData.name
            color: search.foreground
            font.family: search.fontFamily
            font.pixelSize: search.fontSize
            elide: Text.ElideRight
          }

          Text {
            anchors.baseline: cityNameText.baseline
            width: Math.max(0, parent.width - cityNameText.width - parent.spacing)
            textFormat: Text.PlainText
            text: item.modelData.region || ""
            visible: text !== ""
            color: search.fainter
            font.family: search.fontFamily
            font.pixelSize: Style.font.caption
            elide: Text.ElideRight
          }
        }

        MouseArea {
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onPositionChanged: search.selectedIndex = item.index
          onClicked: search.pick(item.modelData)
        }
      }
    }

    Text {
      visible: search.matches.length === 0
      width: parent.width
      horizontalAlignment: Text.AlignHCenter
      topPadding: Style.spacing.md
      textFormat: Text.PlainText
      text: search.searching ? search.searchingText : search.noMatchesText
      color: search.fainter
      font.family: search.fontFamily
      font.pixelSize: Style.font.caption
    }
  }
}
