import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model
import "Astro.js" as Astro

// Daily Islamic prayer times for your city, styled after Elsewhen:
// arched countdown header, crescent emblem -> Qibla compass & Hijri view,
// six prayer cards (Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha) with 24-hour
// daylight progress strips, inline city picker, and 10m-before + on-time alerts.
Panel {
  id: root
  moduleName: "io.github.shoussam.prayer-times"
  ipcTarget: "io.github.shoussam.prayer-times"
  manageIpc: false

  readonly property alias strings: strings
  Commons.Translations {
    id: strings
    directory: Qt.resolvedUrl("i18n")
  }

  readonly property Item scroller: panel.loadedContent ? panel.loadedContent.scroller : null
  readonly property Item scrollContent: panel.loadedContent ? panel.loadedContent.scrollContent : null
  readonly property Item hero: panel.loadedContent ? panel.loadedContent.hero : null
  readonly property Item citySearch: panel.loadedContent ? panel.loadedContent.citySearch : null

  // ---- settings
  readonly property var city: Model.normalizeCity(setting("city", null))
  readonly property var formatLocale: Qt.locale(Commons.I18n.formatLocale)
  readonly property bool autoHour24: Model.usesTwentyFourHour(formatLocale.timeFormat(Locale.ShortFormat))
  readonly property bool hour24: Model.resolveHour24(setting("hour24", ""), autoHour24)
  readonly property bool notifyEnabled: setting("notify", true) !== false
  readonly property int notifyBeforeMinutes: {
    var v = Number(setting("notifyBeforeMinutes", 10))
    return isFinite(v) ? Math.max(0, Math.min(60, Math.floor(v))) : 10
  }
  readonly property int methodId: {
    var v = Number(setting("method", 0))
    return isFinite(v) ? Math.max(0, Math.min(99, Math.floor(v))) : 0
  }

  function persistSettings(values) {
    var entry = { id: root.moduleName }
    for (var existing in root.settings) if (existing !== "id") entry[existing] = root.settings[existing]
    for (var key in values) {
      if (values[key] === undefined) delete entry[key]
      else entry[key] = values[key]
    }
    root.settings = entry
    if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function")
      root.bar.shell.updateEntryInline(root.moduleName, entry)
  }

  function toggleHour24() { persistSettings({ hour24: !hour24 }) }
  function toggleNotify() { persistSettings({ notify: !notifyEnabled }) }

  function setCity(nextCity) {
    var clean = Model.normalizeCity(nextCity)
    persistSettings({ city: clean })
    apiData = null
    fetchedKey = ""
    fetchTimings(true)
  }

  // ---- state & clock
  property double nowMs: Date.now()
  property int localOffsetMinutes: -(new Date().getTimezoneOffset())
  property var apiData: null
  property string fetchedKey: ""
  property bool fetchQueued: false
  property bool qiblaMode: false
  property int focusIndex: -1
  property bool changeCitySelected: false
  property var notifiedMap: ({})

  // City search remote results cache
  property var remoteCityCache: ({})
  property string remoteCityWanted: ""

  readonly property var nowDate: new Date(nowMs)
  readonly property string todayKey: Model.dateKeyFor(nowDate)
  readonly property real nowMinutes: nowDate.getHours() * 60 + nowDate.getMinutes() + nowDate.getSeconds() / 60
  readonly property real nowProgress: nowMinutes / 1440
  readonly property real moonPhase: Astro.moonPhase(nowMs)

  readonly property string cityKey: todayKey + "|" + city.lat.toFixed(4) + "," + city.lon.toFixed(4) + "|" + methodId

  readonly property var fallbackData: Astro.fallbackTimings(city.lat, city.lon, nowDate, localOffsetMinutes)
  readonly property var activeTimings: (apiData && apiData.timings) ? apiData.timings : fallbackData

  readonly property real daylightStart: activeTimings ? (activeTimings.sunrise / 1440) : 0.28
  readonly property real daylightEnd: activeTimings ? (activeTimings.sunset / 1440) : 0.72

  readonly property var prayerRows: Model.buildPrayerRows(
    activeTimings,
    nowMinutes,
    hour24,
    formatLocale.amText,
    formatLocale.pmText
  )
  readonly property var nextRow: Model.nextPrayerRow(prayerRows)
  readonly property var qibla: Astro.qiblaInfo(city.lat, city.lon)

  readonly property bool searchingCity: citySearch ? citySearch.active : false
  onSearchingCityChanged: if (!searchingCity && scroller) scroller.scrollToTop()

  // ---- styling & bar orientation (horizontal + vertical bar support)
  property string fixedEdge: "center"
  readonly property bool vertical: root.bar ? root.bar.vertical : false
  readonly property int barSize: root.bar && root.bar.barSize > 0
    ? root.bar.barSize
    : (vertical ? Style.bar.sizeVertical : Style.bar.sizeHorizontal)

  implicitWidth: root.vertical ? root.barSize : button.implicitWidth
  implicitHeight: root.vertical ? button.implicitHeight : root.barSize

  readonly property color foreground: bar ? bar.foreground : Commons.Color.foreground
  readonly property color dim: Qt.darker(foreground, 1.55)
  readonly property color fainter: Qt.darker(foreground, 2.1)
  readonly property color daylightMarker: "#E5C736"
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

  FontMetrics {
    id: nameFontMetrics
    font.family: root.fontFamily
    font.pixelSize: Style.font.subtitle
  }

  TextMetrics {
    id: nameCapMetrics
    font.family: root.fontFamily
    font.pixelSize: Style.font.subtitle
    text: "M"
  }

  readonly property real capGap: Math.max(0,
    nameFontMetrics.height - nameFontMetrics.descent + nameCapMetrics.tightBoundingRect.y)

  TextMetrics {
    id: widestTimeMetrics
    font.family: root.fontFamily
    font.pixelSize: Style.font.heading
    font.weight: Font.DemiBold
    text: "00:00"
  }

  TextMetrics {
    id: meridiemMetrics
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
    text: root.formatLocale.pmText.length > root.formatLocale.amText.length
      ? root.formatLocale.pmText : root.formatLocale.amText
  }

  readonly property real timeColumnWidth: Math.ceil(widestTimeMetrics.advanceWidth
    + (hour24 ? 0 : Style.spacing.xs + meridiemMetrics.advanceWidth))

  // ---- display helpers
  function prayerName(key) {
    return strings.t("prayer." + key)
  }

  function prayerPeriod(key) {
    return strings.t("period." + key)
  }

  function formatAuxTime(minutes) {
    var f = Model.formatMinutes(minutes, hour24, formatLocale.amText, formatLocale.pmText)
    return f.meridiem !== "" ? f.time + " " + f.meridiem : f.time
  }

  function rowStatusShort(r) {
    if (!r) return ""
    if (r.deltaMinutes === 0) return strings.t("status.now")
    if (r.isNext || !r.passed) return strings.t("status.in").arg(r.absDuration)
    return strings.t("status.passed").arg(r.absDuration)
  }

  function rowHoverDetail(r) {
    if (!r) return ""
    if (r.deltaMinutes === 0) return strings.t("status.now")
    if (r.isNext || !r.passed) return strings.t("hover.startsIn").arg(r.absDuration)
    return strings.t("hover.passed").arg(r.absDuration)
  }

  readonly property string heroCaption: {
    var cName = Model.plainText(city.name, 40)
    if (!nextRow) return strings.t("caption.loading").arg(cName)
    var pName = prayerName(nextRow.key)
    if (nextRow.deltaMinutes <= 0) return strings.t("caption.now").arg(pName).arg(cName)
    return strings.t("caption.nextIn").arg(pName).arg(nextRow.absDuration).arg(cName)
  }

  readonly property bool prayerImminent: nextRow ? (nextRow.deltaMinutes >= 0 && nextRow.deltaMinutes <= 10) : false

  readonly property string barTooltip: {
    if (!nextRow) return Model.plainText(strings.t("tooltip.default"), 120)
    var pName = prayerName(nextRow.key)
    return Model.plainText(
      strings.t("tooltip.next").arg(pName).arg(nextRow.absDuration).arg(nextRow.fullTime),
      120
    )
  }

  // ---- navigation & interaction
  function startCitySearch() {
    qiblaMode = false
    if (citySearch) citySearch.start()
  }

  function takeKeyboardBack() {
    Qt.callLater(function() { if (panel.loadedContent) panel.loadedContent.forceActiveFocus() })
  }

  function moveFocus(step) {
    if (qiblaMode) return
    var total = prayerRows.length + 1
    var cur = changeCitySelected ? prayerRows.length : focusIndex
    var next = Model.moveSelection(cur + 1, step, total + 1) - 1
    if (next === prayerRows.length) {
      focusIndex = -1
      changeCitySelected = true
      scrollToItem(citySearch)
      return
    }
    changeCitySelected = false
    focusIndex = next
    if (next < 0 && scroller) scroller.scrollToTop()
  }

  function scrollToItem(item) {
    if (!scroller || !scrollContent) return
    if (!item) { scroller.scrollToTop(); return }
    var top = item.mapToItem(scrollContent, 0, 0).y
    if (top < scroller.contentY) scroller.scrollTo(top)
    else if (top + item.height > scroller.contentY + scroller.height)
      scroller.scrollTo(Math.min(scroller.maxScroll, top + item.height - scroller.height))
  }

  // ---- notifications & ticking
  function sendNotification(headline, body) {
    var safeHead = Model.plainText(headline, 100)
    var safeBody = Model.plainText(body, 140)
    if (safeHead === "") return
    Util.execArgv([
      "omarchy-notification-send",
      "--app-name", "Prayer Times",
      "-u", "normal",
      "-g", "\udb83\udf65",
      safeHead,
      safeBody
    ])
  }

  function checkNotifications() {
    if (!notifyEnabled) return
    var due = Model.dueNotifications(prayerRows, nowMinutes, todayKey, notifyBeforeMinutes, notifiedMap)
    if (due.length === 0) return

    var nextMap = Object.assign({}, notifiedMap)
    // Prune previous days' keys
    for (var k in nextMap) {
      if (k.indexOf(todayKey + ":") !== 0) delete nextMap[k]
    }

    var cName = Model.plainText(city.name, 40)
    for (var i = 0; i < due.length; i++) {
      var item = due[i]
      nextMap[item.id] = true
      var pName = prayerName(item.row.key)
      if (item.kind === "before") {
        sendNotification(
          strings.t("notify.beforeTitle").arg(pName).arg(item.beforeMinutes),
          strings.t("notify.beforeBody").arg(item.row.fullTime).arg(cName)
        )
      } else {
        sendNotification(
          strings.t("notify.nowTitle").arg(pName),
          strings.t("notify.nowBody").arg(item.row.fullTime).arg(cName)
        )
      }
    }
    notifiedMap = nextMap
  }

  function tick() {
    nowMs = Date.now()
    localOffsetMinutes = -(new Date().getTimezoneOffset())
    if (fetchedKey !== cityKey) fetchTimings(false)
    checkNotifications()
  }

  // ---- Aladhan API fetch
  function fetchTimings(force) {
    if (!force && fetchedKey === cityKey) return
    if (aladhanProc.running) { fetchQueued = true; return }
    aladhanProc.reqKey = cityKey
    aladhanProc.command = ["curl", "-fsS", "--max-time", "8", Model.aladhanUrl(nowDate, city, methodId)]
    aladhanProc.running = true
  }

  // ---- city geocoding search
  function requestRemoteCities(text) {
    var q = Model.plainText(text, 60)
    if (q.length < 2 || remoteCityCache[q.toLowerCase()] !== undefined) return
    remoteCityWanted = q
    geocodeDebounce.restart()
  }

  function runRemoteCityLookup() {
    var q = remoteCityWanted
    if (q.length < 2 || remoteCityCache[q.toLowerCase()] !== undefined) return
    if (geocodeProc.running) return
    geocodeProc.queryKey = q.toLowerCase()
    geocodeProc.command = ["curl", "-fsS", "--max-time", "8", Model.geocodeUrl(q)]
    geocodeProc.running = true
  }

  function remoteCitiesFor(text) {
    var q = Model.plainText(text, 60).toLowerCase()
    return q.length < 2 ? [] : (remoteCityCache[q] || [])
  }

  function remoteCitiesPending(text) {
    var q = Model.plainText(text, 60).toLowerCase()
    return q.length >= 2 && remoteCityCache[q] === undefined
  }

  onOpenedChanged: {
    if (opened) {
      panel.ensureContent()
      focusIndex = -1
      changeCitySelected = false
      tick()
      fetchTimings(false)
      if (hero) hero.spinOpening()
    } else {
      if (citySearch) citySearch.stop()
      qiblaMode = false
    }
  }

  Component.onCompleted: {
    tick()
    fetchTimings(true)
  }

  Process {
    id: aladhanProc
    property string reqKey: ""
    onRunningChanged: {
      if (!running && root.fetchQueued) {
        root.fetchQueued = false
        Qt.callLater(function() { root.fetchTimings(false) })
      }
    }
    stdout: StdioCollector {
      onStreamFinished: {
        var parsed = Model.parseAladhan(text)
        if (parsed) {
          root.apiData = parsed
          root.fetchedKey = aladhanProc.reqKey
        }
      }
    }
  }

  Timer {
    id: geocodeDebounce
    interval: 300
    onTriggered: root.runRemoteCityLookup()
  }

  Process {
    id: geocodeProc
    property string queryKey: ""
    onRunningChanged: if (!running) Qt.callLater(root.runRemoteCityLookup)
    stdout: StdioCollector {
      onStreamFinished: {
        var next = Object.assign({}, root.remoteCityCache)
        next[geocodeProc.queryKey] = Model.parseGeocode(text)
        root.remoteCityCache = next
        Qt.callLater(root.runRemoteCityLookup)
      }
    }
  }

  // Background clock for live alerts (10m before & at prayer) + midnight refresh
  Timer {
    interval: 20000
    running: true
    repeat: true
    onTriggered: root.tick()
  }

  // Faster 1s tick only while the panel is visibly open
  Timer {
    interval: 1000
    running: root.opened
    repeat: true
    onTriggered: root.tick()
  }

  ShellIpc {
    target: root.ipcTarget
    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.toggle() }
    function refresh(): string { root.fetchTimings(true); return "ok" }
    function qibla(): string {
      root.qiblaMode = !root.qiblaMode
      return root.qiblaMode ? "qibla" : "prayers"
    }
    function times(): string {
      root.tick()
      return JSON.stringify({
        city: root.city,
        hijri: root.apiData ? root.apiData.hijriEn : "",
        method: root.apiData ? root.apiData.methodName : "Fallback",
        prayers: root.prayerRows
      })
    }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    slotSize: Style.bar.statusSlot
    text: "\udb83\udf65"
    tooltipText: root.barTooltip
    onPressed: function(buttonCode) {
      if (buttonCode === Qt.RightButton || buttonCode === Qt.MiddleButton) root.fetchTimings(true)
      else root.toggle()
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(340))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight, Style.space(680))

    content: PanelKeyCatcher {
      id: keyCatcher
      property alias scroller: scroller
      property alias scrollContent: scrollContent
      property alias hero: hero
      property alias citySearch: citySearch
      implicitHeight: scrollContent.implicitHeight
      anchors.fill: parent
      blocked: root.searchingCity

      onCloseRequested: {
        if (root.qiblaMode) root.qiblaMode = false
        else root.close()
      }
      onMoveRequested: function(dx, dy) {
        if (dy !== 0) root.moveFocus(dy)
      }
      property bool returnHandled: false
      onReturnRequested: returnHandled = true
      onActivateRequested: {
        var fromReturn = returnHandled
        returnHandled = false
        if (root.changeCitySelected) root.startCitySearch()
        else if (!fromReturn) root.qiblaMode = !root.qiblaMode
      }
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onTextKey: function(text, modifiers) {
        var key = text.toLowerCase()
        if (key === "r") root.fetchTimings(true)
        else if (key === "t") root.toggleHour24()
        else if (key === "n") root.toggleNotify()
        else if (key === "q") root.qiblaMode = !root.qiblaMode
        else if (key === "+" || key === "c") root.startCitySearch()
      }

      Flickable {
        id: scroller
        anchors.fill: parent
        anchors.rightMargin: -Style.space(12)
        clip: true
        interactive: false
        contentWidth: width
        contentHeight: scrollContent.implicitHeight
        boundsBehavior: Flickable.StopAtBounds

        readonly property real maxScroll: Math.max(0, contentHeight - height)

        function clamp() { contentY = Util.clamp(contentY, 0, maxScroll) }
        onHeightChanged: clamp()
        onContentHeightChanged: clamp()

        function scrollTo(y) {
          scrollAnim.stop()
          scrollAnim.from = contentY
          scrollAnim.to = y
          scrollAnim.start()
        }
        function scrollToTop() { scrollTo(0) }

        onMaxScrollChanged: if (root.searchingCity) scrollTo(maxScroll)

        NumberAnimation {
          id: scrollAnim
          target: scroller
          property: "contentY"
          duration: Style.duration(160)
          easing.type: Easing.OutCubic
        }

        WheelHandler {
          acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
          onWheel: function(event) {
            var d = event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y / 120 * Style.space(40)
            scroller.contentY -= d
            scroller.clamp()
          }
        }

        Column {
          id: scrollContent
          width: scroller.width - Style.space(12)
          spacing: Style.spacing.panelGap

          HeroTitle {
            id: hero
            width: parent.width
            caption: root.heroCaption
            captionColor: root.prayerImminent ? Commons.Color.accent : root.dim
            captionClickable: !root.qiblaMode
            leftWord: root.strings.t("title.left")
            rightWord: root.strings.t("title.right")
            foreground: root.foreground
            dim: root.dim
            accent: root.daylightMarker
            fontFamily: root.fontFamily
            qiblaMode: root.qiblaMode
            onCaptionClicked: {
              if (root.searchingCity) citySearch.stop()
              else root.startCitySearch()
            }
            onEmblemClicked: {
              if (root.searchingCity) citySearch.stop()
              root.qiblaMode = !root.qiblaMode
            }
          }

          // Six prayer cards (Fajr, Sunrise, Dhuhr, Asr, Maghrib, Isha)
          Column {
            visible: !root.qiblaMode
            width: parent.width
            spacing: Style.spacing.md

            Repeater {
              model: Model.PRAYERS
              PrayerRow { panel: root }
            }
          }

          // Qibla compass, Hijri date, Imsak/Midnight/LastThird & alert toggle
          QiblaView {
            visible: root.qiblaMode
            width: parent.width
            panel: root
            qibla: root.qibla
            hijriEn: root.apiData ? root.apiData.hijriEn : ""
            hijriAr: root.apiData ? root.apiData.hijriAr : ""
            methodName: root.apiData ? root.apiData.methodName : ""
            imsakTime: root.activeTimings ? root.formatAuxTime(root.activeTimings.imsak) : "--:--"
            midnightTime: root.activeTimings ? root.formatAuxTime(root.activeTimings.midnight) : "--:--"
            lastThirdTime: root.activeTimings ? root.formatAuxTime(root.activeTimings.lastThird) : "--:--"
            foreground: root.foreground
            dim: root.dim
            fainter: root.fainter
            accent: root.daylightMarker
            fontFamily: root.fontFamily
          }

          // Bottom bordered button (matching Elsewhen's "+ Add a city")
          CitySearch {
            id: citySearch
            visible: !root.qiblaMode
            width: parent.width
            buttonText: root.city.name + "  \u00b7  " + root.strings.t("button.changeCity")
            placeholderText: root.strings.t("search.placeholder")
            searchingText: root.strings.t("search.searching")
            noMatchesText: root.strings.t("search.noMatches")
            remoteResults: root.remoteCitiesFor(query)
            searching: root.remoteCitiesPending(query)
            hasCursor: root.changeCitySelected
            foreground: root.foreground
            dim: root.dim
            fainter: root.fainter
            fontFamily: root.fontFamily
            onQueryEdited: function(text) { root.requestRemoteCities(text) }
            onPicked: function(pickedCity) { root.setCity(pickedCity) }
            onDismissed: root.takeKeyboardBack()
          }
        }
      }
    }
  }
}
