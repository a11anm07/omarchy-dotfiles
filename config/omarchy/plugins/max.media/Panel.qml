import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "MediaModel.js" as MediaModel
import "SquircleMath.js" as SquircleMath

// Compact center-bar media pill and curtain-sliding Omarchy-themed panel
// matching max.control-center's surface, spacing, and live theme tokens.
Panel {
  id: root

  moduleName: "max.media"
  ipcTarget: "max.media"
  manageIpc: false

  // Preview properties for `omarchy agent look plugin --set ...`
  property bool previewMode: false
  property bool previewOpen: false
  property string previewTitle: "Midnight City"
  property string previewArtist: "M83"
  property string previewAlbum: "Hurry Up, We're Dreaming"
  property bool previewPlaying: true
  property real previewPosition: 94
  property real previewLength: 243
  property bool previewShuffle: true
  property int previewLoop: 1 // 0 = None, 1 = Playlist, 2 = Track
  property bool previewMultiPlayer: false
  property string previewSource: "spotify"

  property string preferredKey: MediaModel.getPreferredKey()
  property var pendingSkipOsd: null
  property int stockIconRevision: 0
  property string pendingIconCacheKey: ""
  property real wheelAccumulator: 0
  property real currentPosition: 0
  property bool seeking: false
  property real seekRatio: 0

  Commons.Translations {
    id: i18nStrings
    directory: Qt.resolvedUrl("i18n")
  }

  function tr(key, fallback) {
    var value = i18nStrings.t(key)
    return value === key && fallback !== undefined ? fallback : value
  }

  // =========================================================================
  // MPRIS STATE (direct Quickshell.Services.Mpris with shared focus state in
  // MediaModel.js synced across all monitor bar instances via broadcast)
  // =========================================================================
  readonly property var rawMprisPlayers: Mpris.players ? Mpris.players.values : []

  readonly property var sourcePlayers: MediaModel.filterDisplayPlayers(rawMprisPlayers)

  readonly property var activePlayer: MediaModel.resolveActivePlayer(
    sourcePlayers,
    preferredKey,
    null,
    keyForPlayer
  )

  readonly property bool hasMedia: previewMode
    || (activePlayer !== null && MediaModel.hasTrackMetadata(activePlayer))

  readonly property bool isPlaying: previewMode
    ? previewPlaying
    : (!!activePlayer && !!activePlayer.isPlaying)

  readonly property string title: previewMode
    ? previewTitle
    : (activePlayer && activePlayer.trackTitle ? String(activePlayer.trackTitle) : "")

  readonly property string artist: previewMode
    ? previewArtist
    : (activePlayer && activePlayer.trackArtist ? String(activePlayer.trackArtist) : "")

  readonly property string album: previewMode
    ? previewAlbum
    : (activePlayer && activePlayer.trackAlbum ? String(activePlayer.trackAlbum) : "")

  readonly property string artUrl: previewMode
    ? ""
    : (activePlayer && activePlayer.trackArtUrl ? String(activePlayer.trackArtUrl) : "")

  readonly property real trackLength: previewMode
    ? previewLength
    : (activePlayer && activePlayer.length > 0 ? Number(activePlayer.length) : 0)

  readonly property bool canSeek: previewMode
    ? true
    : (!!activePlayer && !!activePlayer.canSeek && trackLength > 0)

  readonly property bool canGoPrevious: previewMode
    ? true
    : (!!activePlayer && !!activePlayer.canGoPrevious)

  readonly property bool canGoNext: previewMode
    ? true
    : (!!activePlayer && !!activePlayer.canGoNext)

  readonly property bool canPlayPause: previewMode
    ? true
    : (!!activePlayer && (!!activePlayer.canTogglePlaying || !!activePlayer.canPlay || !!activePlayer.canPause))

  readonly property bool isSpotifyDesktop: !previewMode && !!activePlayer && MediaModel.isSpotifyDesktop({
    dbusName: activePlayer.dbusName,
    desktopEntry: activePlayer.desktopEntry,
    identity: activePlayer.identity
  })

  readonly property bool shuffleSupported: previewMode
    ? true
    : (!!activePlayer && !isSpotifyDesktop && !!activePlayer.shuffleSupported && !!activePlayer.canControl)

  readonly property bool shuffleEnabled: previewMode
    ? previewShuffle
    : (!!activePlayer && !isSpotifyDesktop && !!activePlayer.shuffle)

  readonly property bool loopSupported: previewMode
    ? true
    : (!!activePlayer && !isSpotifyDesktop && !!activePlayer.loopSupported && !!activePlayer.canControl)

  readonly property int loopStateValue: {
    if (previewMode) {
      if (previewLoop === 1) return MprisLoopState.Playlist
      if (previewLoop === 2) return MprisLoopState.Track
      return MprisLoopState.None
    }
    return (activePlayer && !isSpotifyDesktop) ? activePlayer.loopState : MprisLoopState.None
  }

  readonly property real effectivePosition: {
    if (seeking && trackLength > 0) return seekRatio * trackLength
    if (previewMode) return previewPosition
    return currentPosition
  }

  readonly property real progressValue: seeking
    ? seekRatio
    : MediaModel.progressRatio(effectivePosition, trackLength)

  readonly property string pillText: MediaModel.barLabel(title, artist)

  readonly property var displayPlayers: {
    if (previewMode && previewMultiPlayer) {
      return [
        { key: "spotify", label: "Spotify", playing: true, active: true },
        { key: "helium", label: "Helium", playing: false, active: false }
      ]
    }
    var list = []
    var activeKey = keyForPlayer(activePlayer)
    for (var i = 0; i < sourcePlayers.length; i++) {
      var p = sourcePlayers[i]
      var k = keyForPlayer(p)
      list.push({
        key: k,
        label: labelForPlayer(p),
        playing: !!p.isPlaying,
        active: k !== "" && k === activeKey
      })
    }
    return list
  }

  function keyForPlayer(player) {
    return MediaModel.playerKey(player)
  }

  function labelForPlayer(player) {
    return MediaModel.playerLabel(player)
  }

  function syncPreferredKey() {
    preferredKey = MediaModel.getPreferredKey()
    syncPosition()
  }

  function broadcastSyncPreferredKey() {
    var items = root.bar && typeof root.bar.moduleWidgets === "function"
      ? root.bar.moduleWidgets(root.moduleName) : []
    if (!items || items.length === 0) {
      syncPreferredKey()
      return
    }
    for (var i = 0; i < items.length; i++) {
      if (items[i] && typeof items[i].syncPreferredKey === "function")
        items[i].syncPreferredKey()
    }
  }

  function showMediaOsd(iconName, fallbackLabel, player) {
    if (previewMode) return
    var msg = MediaModel.osdMessage(player || activePlayer, fallbackLabel)
    if (!msg) return
    Commons.IpcRegistry.call("osd", "show", [JSON.stringify({
      icon: iconName || "media",
      message: msg
    })])
  }

  function flushPendingSkipOsd(force) {
    var pending = pendingSkipOsd
    if (!pending) return
    var currentMsg = MediaModel.osdMessage(pending.player, "")
    if (force || (currentMsg !== "" && currentMsg !== pending.before)) {
      pendingSkipOsd = null
      skipOsdTimer.stop()
      showMediaOsd(pending.icon, pending.fallback, pending.player)
    }
  }

  function syncPosition() {
    if (previewMode) {
      currentPosition = previewPosition
      return
    }
    if (!activePlayer) {
      currentPosition = 0
      return
    }
    var pos = Number(activePlayer.position)
    currentPosition = isFinite(pos) && pos >= 0 ? pos : 0
  }

  function resolveIconName(iconName) {
    var value = String(iconName || "").trim()
    if (!value) return ""
    if (value.charAt(0) === "/") return Util.fileUrl(value)
    var themed = Quickshell.iconPath(value, true)
    return themed ? themed : ""
  }

  function syncStockIcon() {
    stockIconRevision += 1
  }

  function broadcastSyncStockIcon() {
    var items = root.bar && typeof root.bar.moduleWidgets === "function"
      ? root.bar.moduleWidgets(root.moduleName) : []
    if (!items || items.length === 0) {
      syncStockIcon()
      return
    }
    for (var i = 0; i < items.length; i++) {
      if (items[i] && typeof items[i].syncStockIcon === "function")
        items[i].syncStockIcon()
    }
  }

  // Ordered candidate icon names and any explicit non-theme absolute icon path
  // for the focused player, preferring stock system icons over Omarchy's
  // accent-recolored overrides in ~/.local/share/icons.
  readonly property var sourceIconSpec: {
    var appsRevision = DesktopEntries && DesktopEntries.applications ? DesktopEntries.applications.values.length : 0
    var target = previewMode
      ? { desktopEntry: previewSource, identity: previewSource, dbusName: "" }
      : activePlayer
    if (!target) return { directUrl: "", names: [] }

    var candidates = MediaModel.playerIconCandidates(target)
    var names = []
    var directUrl = ""

    function pushName(raw) {
      var clean = MediaModel.sanitizeIconName(raw)
      if (clean && names.indexOf(clean) === -1) names.push(clean)
    }

    for (var i = 0; i < candidates.length; i++) {
      var cand = candidates[i]
      var entry = DesktopEntries.byId(cand) || DesktopEntries.heuristicLookup(cand)
      if (entry && entry.icon) {
        var iconStr = String(entry.icon).trim()
        if (iconStr.charAt(0) === "/" && iconStr.indexOf("/.local/share/icons/") === -1 && directUrl === "")
          directUrl = Util.fileUrl(iconStr)
        else
          pushName(iconStr)
      }
      pushName(cand)
    }
    return { directUrl: directUrl, names: names }
  }

  readonly property string sourceIconCacheKey: sourceIconSpec.names.join("|")

  function ensureStockIconResolved() {
    var spec = sourceIconSpec
    if (spec.directUrl !== "" || spec.names.length === 0) return
    var key = sourceIconCacheKey
    if (MediaModel.hasStockIcon(key)) return
    if (stockIconProcess.running) return
    pendingIconCacheKey = key
    stockIconProcess.command = [
      "sh", "-c",
      'for name in "$@"; do ' +
      'for p in ' +
      '"/usr/share/icons/hicolor/scalable/apps/$name.svg" ' +
      '"/usr/share/icons/hicolor/256x256/apps/$name.png" ' +
      '"/usr/share/icons/hicolor/128x128/apps/$name.png" ' +
      '"/usr/share/icons/hicolor/64x64/apps/$name.png" ' +
      '"/usr/share/icons/hicolor/48x48/apps/$name.png" ' +
      '"/usr/share/pixmaps/$name.svg" ' +
      '"/usr/share/pixmaps/$name.png" ' +
      '"/var/lib/flatpak/exports/share/icons/hicolor/scalable/apps/$name.svg" ' +
      '"/var/lib/flatpak/exports/share/icons/hicolor/128x128/apps/$name.png"; do ' +
      'if [ -f "$p" ]; then printf "%s\\n" "$p"; exit 0; fi; ' +
      'done; done',
      "sh"
    ].concat(spec.names)
    stockIconProcess.running = true
  }

  onSourceIconCacheKeyChanged: ensureStockIconResolved()

  Process {
    id: stockIconProcess
    stdout: StdioCollector {
      onStreamFinished: {
        var found = String(text || "").trim().split("\n")[0] || ""
        MediaModel.setStockIcon(root.pendingIconCacheKey, found)
        root.broadcastSyncStockIcon()
      }
    }
    onExited: {
      if (root.pendingIconCacheKey && !MediaModel.hasStockIcon(root.pendingIconCacheKey)) {
        MediaModel.setStockIcon(root.pendingIconCacheKey, "")
        root.broadcastSyncStockIcon()
      }
      root.pendingIconCacheKey = ""
      if (root.sourceIconCacheKey && !MediaModel.hasStockIcon(root.sourceIconCacheKey))
        root.ensureStockIconResolved()
    }
  }

  readonly property url sourceIconUrl: {
    var rev = stockIconRevision
    var spec = sourceIconSpec
    if (spec.directUrl !== "") return spec.directUrl
    var key = sourceIconCacheKey
    if (!key || !MediaModel.hasStockIcon(key)) return ""
    var stockPath = MediaModel.getStockIcon(key)
    if (stockPath) return Util.fileUrl(stockPath)
    for (var i = 0; i < spec.names.length; i++) {
      var fallback = resolveIconName(spec.names[i])
      if (fallback) return fallback
    }
    return ""
  }

  function togglePlayPause(showFeedback) {
    if (previewMode) {
      previewPlaying = !previewPlaying
      return
    }
    var target = activePlayer
    if (!target) return
    pendingSkipOsd = null
    skipOsdTimer.stop()
    var wasPlaying = !!target.isPlaying
    var handled = false
    if (wasPlaying && target.canPause) {
      target.pause()
      handled = true
    } else if (!wasPlaying && target.canPlay) {
      target.play()
      handled = true
    } else if (target.canTogglePlaying) {
      target.togglePlaying()
      handled = true
    }
    if (showFeedback && handled) {
      showMediaOsd(wasPlaying ? "media-pause" : "media-play", wasPlaying ? "Pause" : "Play", target)
    }
  }

  function nextTrack(showFeedback) {
    if (previewMode) return
    var target = activePlayer
    if (!target || !target.canGoNext) return
    var before = MediaModel.osdMessage(target, "")
    target.next()
    if (showFeedback) {
      pendingSkipOsd = { player: target, icon: "media-next", fallback: "Next", before: before }
      skipOsdTimer.restart()
    }
  }

  function previousTrack(showFeedback) {
    if (previewMode) return
    var target = activePlayer
    if (!target || !target.canGoPrevious) return
    var before = MediaModel.osdMessage(target, "")
    target.previous()
    if (showFeedback) {
      pendingSkipOsd = { player: target, icon: "media-previous", fallback: "Previous", before: before }
      skipOsdTimer.restart()
    }
  }

  function toggleShuffle() {
    if (previewMode) {
      previewShuffle = !previewShuffle
      return
    }
    if (!activePlayer || !shuffleSupported) return
    activePlayer.shuffle = !activePlayer.shuffle
  }

  function cycleLoop() {
    if (previewMode) {
      previewLoop = (previewLoop + 1) % 3
      return
    }
    if (!activePlayer || !loopSupported) return
    activePlayer.loopState = MediaModel.nextLoopState(
      activePlayer.loopState,
      MprisLoopState.None,
      MprisLoopState.Playlist,
      MprisLoopState.Track
    )
  }

  function seekToRatio(ratio) {
    var clamped = MediaModel.clamp(ratio, 0, 1)
    if (previewMode) {
      previewPosition = clamped * previewLength
      return
    }
    if (!activePlayer || !canSeek || trackLength <= 0) return
    var target = clamped * trackLength
    activePlayer.position = target
    currentPosition = target
  }

  function selectPlayerByKey(key) {
    if (!key) return
    if (previewMode) return
    MediaModel.setPreferredKey(key)
    broadcastSyncPreferredKey()
  }

  function playerByKey(key) {
    if (!key) return null
    for (var i = 0; i < sourcePlayers.length; i++) {
      if (keyForPlayer(sourcePlayers[i]) === key) return sourcePlayers[i]
    }
    return null
  }

  function cyclePlayer(delta, showFeedback) {
    var nextKey = MediaModel.nextPlayerKey(sourcePlayers, keyForPlayer(activePlayer), delta, keyForPlayer)
    if (!nextKey) return
    pendingSkipOsd = null
    skipOsdTimer.stop()
    selectPlayerByKey(nextKey)
    if (showFeedback) {
      var target = playerByKey(nextKey)
      if (target) showMediaOsd("media-source", labelForPlayer(target), target)
    }
  }

  Component.onCompleted: {
    syncPreferredKey()
    ensureStockIconResolved()
  }
  onRawMprisPlayersChanged: {
    if (!previewMode && MediaModel.prunePreferredKey(rawMprisPlayers, keyForPlayer))
      broadcastSyncPreferredKey()
  }
  onActivePlayerChanged: syncPosition()
  onOpenedChanged: if (opened) syncPosition()

  Connections {
    target: root.activePlayer
    ignoreUnknownSignals: true
    function onPositionChanged() {
      if (!root.seeking) root.syncPosition()
    }
    function onTrackTitleChanged() {
      root.syncPosition()
      root.flushPendingSkipOsd(false)
    }
    function onIsPlayingChanged() {
      root.syncPosition()
    }
  }

  Timer {
    id: skipOsdTimer
    interval: 350
    repeat: false
    onTriggered: root.flushPendingSkipOsd(true)
  }

  // Only tick while the popup is actually open and playing; zero CPU when idle or closed.
  Timer {
    id: positionTimer
    interval: 500
    repeat: true
    running: (panel.visible || root.previewOpen) && !root.previewMode && root.isPlaying && !root.seeking && !!root.activePlayer
    onTriggered: root.syncPosition()
  }

  ShellIpc {
    target: root.ipcTarget
    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.toggle() }
    function playPause(): void { root.togglePlayPause(true) }
    function next(): void { root.nextTrack(true) }
    function previous(): void { root.previousTrack(true) }
    function nextSource(): void { root.cyclePlayer(1, true) }
    function previousSource(): void { root.cyclePlayer(-1, true) }
  }

  // =========================================================================
  // BAR PILL
  // =========================================================================
  visible: root.hasMedia
  implicitWidth: root.hasMedia ? pillSurface.implicitWidth : 0
  implicitHeight: root.hasMedia ? pillSurface.implicitHeight : 0

  readonly property real openPanelIndicatorWidth: pillSurface.implicitWidth - Style.space(12)

  SquircleRect {
    id: pillSurface
    anchors.centerIn: parent
    implicitWidth: pillRow.implicitWidth + Style.space(16)
    implicitHeight: Math.max(Style.space(24), pillRow.implicitHeight + Style.space(6))
    radius: Style.space(9)
    color: {
      var fg = root.bar ? root.bar.barForeground : Commons.Color.popups.text
      if (root.opened || root.previewOpen) return Util.alpha(fg, 0.14)
      if (pillMouse.containsMouse) return Util.alpha(fg, 0.10)
      return Util.alpha(fg, 0.06)
    }
    borderWidth: 1
    borderColor: {
      var fg = root.bar ? root.bar.barForeground : Commons.Color.popups.text
      return Util.alpha(fg, pillMouse.containsMouse || root.opened ? 0.18 : 0.10)
    }
    scale: pillMouse.pressed ? 0.97 : 1.0

    Behavior on color { ColorAnimation { duration: Style.duration(120) } }
    Behavior on borderColor { ColorAnimation { duration: Style.duration(120) } }
    Behavior on scale { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }

    Row {
      id: pillRow
      anchors.centerIn: parent
      spacing: Style.space(6)

      // Focused source app icon (falls back to music note glyph when unavailable)
      Item {
        id: thumbBox
        width: Style.space(18)
        height: Style.space(18)
        anchors.verticalCenter: parent.verticalCenter

        Image {
          id: sourceIconImage
          anchors.fill: parent
          source: root.visible ? root.sourceIconUrl : ""
          fillMode: Image.PreserveAspectFit
          sourceSize: Qt.size(Math.ceil(width * 2), Math.ceil(height * 2))
          asynchronous: true
          smooth: true
          mipmap: true
          visible: String(source) !== "" && status === Image.Ready
        }

        SquircleRect {
          anchors.fill: parent
          visible: !sourceIconImage.visible
          radius: SquircleMath.concentricRadius(pillSurface.radius, Style.space(3), Style.space(4))
          color: Util.alpha(root.bar ? root.bar.barForeground : Commons.Color.popups.text, 0.12)

          PlainText {
            anchors.centerIn: parent
            text: "\u{F075A}"
            color: root.bar ? root.bar.barForeground : Commons.Color.popups.text
            font.family: root.bar ? root.bar.fontFamily : Style.font.family
            font.pixelSize: Style.font.caption
          }
        }
      }

      // Title — Artist (elided cleanly at max width)
      PlainText {
        id: barLabelText
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.vertical && root.pillText !== ""
        width: Math.min(implicitWidth, Style.space(220))
        text: root.pillText
        color: root.bar ? root.bar.barForeground : Commons.Color.popups.text
        font.family: root.bar ? root.bar.fontFamily : Style.font.family
        font.pixelSize: Style.font.body
        opacity: root.isPlaying ? 1.0 : 0.72

        Behavior on opacity { NumberAnimation { duration: Style.duration(150) } }
      }

      // Subtle play/pause status glyph
      PlainText {
        id: statusGlyph
        anchors.verticalCenter: parent.verticalCenter
        text: root.isPlaying ? "\u{F040A}" : "\u{F03E4}"
        color: root.bar ? root.bar.barForeground : Commons.Color.popups.text
        font.family: root.bar ? root.bar.fontFamily : Style.font.family
        font.pixelSize: Style.font.caption
        opacity: root.isPlaying ? 0.85 : 0.50

        Behavior on opacity { NumberAnimation { duration: Style.duration(150) } }
      }
    }

    MouseArea {
      id: pillMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: root.hasMedia ? Qt.PointingHandCursor : Qt.ArrowCursor
      acceptedButtons: Qt.LeftButton | Qt.RightButton

      onClicked: function(mouse) {
        if (!root.hasMedia) return
        if (mouse.button === Qt.RightButton) {
          root.togglePlayPause()
        } else {
          root.toggle()
        }
      }

      onWheel: function(wheel) {
        if (!root.hasMedia) return
        var stepped = Util.wheelSteps(root.wheelAccumulator, wheel.angleDelta.y)
        root.wheelAccumulator = stepped.remainder
        if (stepped.steps > 0) root.previousTrack()
        else if (stepped.steps < 0) root.nextTrack()
      }

      onEntered: {
        if (root.bar && root.hasMedia)
          root.bar.showTooltip(root, MediaModel.neutralizeMarkup(root.pillText))
      }
      onExited: {
        if (root.bar) root.bar.hideTooltip(root)
      }
    }
  }

  // =========================================================================
  // SLIDING MEDIA PANEL
  // =========================================================================
  SlidePanel {
    id: panel
    anchorItem: pillSurface
    owner: root
    bar: root.bar
    open: root.opened || root.previewOpen
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(360))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    onVisibleChanged: {
      if (visible) root.syncPosition()
      else root.seeking = false
    }

    content: FocusScope {
      id: contentScope
      anchors.fill: parent
      implicitHeight: panelCol.implicitHeight

      readonly property color fg: Commons.Color.popups.text
      readonly property color mutedFg: Util.alpha(fg, 0.62)
      readonly property color subtleFg: Util.alpha(fg, 0.46)
      readonly property color cardFill: Util.alpha(fg, 0.055)
      readonly property color cardBorder: Util.alpha(fg, 0.11)
      readonly property color btnHoverFill: Util.alpha(fg, 0.12)
      readonly property color btnIdleFill: Util.alpha(fg, 0.06)
      readonly property color onAccentFg: "#FFFFFF"
      readonly property real cardRadius: SquircleMath.concentricRadius(Style.cornerRadius, Style.spacing.popupPadding, Style.space(16))
      readonly property real cardPadding: Style.space(10)

      Keys.onEscapePressed: function(event) {
        event.accepted = true
        root.close()
      }

      Keys.onSpacePressed: function(event) {
        event.accepted = true
        root.togglePlayPause()
      }

      Keys.onLeftPressed: function(event) {
        event.accepted = true
        root.previousTrack()
      }

      Keys.onRightPressed: function(event) {
        event.accepted = true
        root.nextTrack()
      }

      Keys.onTabPressed: function(event) {
        if (root.displayPlayers.length > 1) {
          event.accepted = true
          root.cyclePlayer(1)
        }
      }

      Column {
        id: panelCol
        width: parent.width
        spacing: Style.space(8)

        // Main now-playing card
        SquircleRect {
          width: parent.width
          implicitHeight: mainCardCol.implicitHeight + contentScope.cardPadding * 2
          radius: contentScope.cardRadius
          color: contentScope.cardFill
          borderWidth: 1
          borderColor: contentScope.cardBorder

          Column {
            id: mainCardCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: contentScope.cardPadding
            anchors.rightMargin: contentScope.cardPadding
            spacing: Style.space(12)

            // Top horizontal split: album art left, metadata + transport right
            RowLayout {
              width: parent.width
              spacing: Style.space(12)

              // Rounded square album art (concentric continuous squircle)
              SquircleRect {
                id: artCard
                Layout.preferredWidth: Style.space(88)
                Layout.preferredHeight: Style.space(88)
                Layout.alignment: Qt.AlignVCenter
                radius: SquircleMath.concentricRadius(contentScope.cardRadius, contentScope.cardPadding, Style.space(6))
                maskContent: true
                color: Util.alpha(contentScope.fg, 0.08)
                borderWidth: 1
                borderColor: contentScope.cardBorder

                SizedImage {
                  id: panelArt
                  anchors.fill: parent
                  crop: true
                  cache: false
                  url: panel.visible && root.artUrl !== "" ? root.artUrl : ""
                  visible: String(url) !== "" && status === Image.Ready
                }

                PlainText {
                  anchors.centerIn: parent
                  visible: !panelArt.visible
                  text: "\u{F075A}"
                  color: contentScope.mutedFg
                  font.pixelSize: Style.font.displayLarge
                }
              }

              // Track metadata & controls
              ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: Style.space(2)

                PlainText {
                  Layout.fillWidth: true
                  text: root.title || root.tr("media.nothingPlaying", "Nothing playing")
                  color: contentScope.fg
                  font.pixelSize: Style.font.subtitle
                  font.bold: true
                }

                PlainText {
                  Layout.fillWidth: true
                  text: root.artist
                  color: contentScope.mutedFg
                  font.pixelSize: Style.font.bodySmall
                  visible: text !== ""
                }

                PlainText {
                  Layout.fillWidth: true
                  text: root.album
                  color: contentScope.subtleFg
                  font.pixelSize: Style.font.caption
                  visible: text !== ""
                }

                // Transport + Shuffle / Repeat row (not mirrored in RTL)
                RowLayout {
                  Layout.fillWidth: true
                  Layout.topMargin: Style.space(8)
                  spacing: Style.space(4)
                  LayoutMirroring.enabled: false
                  LayoutMirroring.childrenInherit: true

                  // Shuffle toggle
                  Rectangle {
                    id: shuffleBtn
                    Layout.preferredWidth: Style.space(28)
                    Layout.preferredHeight: Style.space(28)
                    radius: width / 2
                    color: shuffleMouse.containsMouse && root.shuffleSupported
                      ? contentScope.btnHoverFill
                      : (root.shuffleEnabled ? Util.alpha(Commons.Color.accent, 0.16) : "transparent")
                    opacity: root.shuffleSupported ? 1.0 : 0.35
                    scale: shuffleMouse.pressed && root.shuffleSupported ? 0.92 : 1.0

                    Behavior on color { ColorAnimation { duration: Style.duration(110) } }
                    Behavior on opacity { NumberAnimation { duration: Style.duration(110) } }
                    Behavior on scale { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }

                    PlainText {
                      anchors.centerIn: parent
                      text: "\u{F049F}"
                      color: root.shuffleEnabled ? Commons.Color.accent : contentScope.mutedFg
                      font.pixelSize: Style.font.body
                    }

                    MouseArea {
                      id: shuffleMouse
                      anchors.fill: parent
                      enabled: root.shuffleSupported
                      hoverEnabled: true
                      cursorShape: root.shuffleSupported ? Qt.PointingHandCursor : Qt.ArrowCursor
                      onClicked: root.toggleShuffle()
                    }
                  }

                  Item { Layout.fillWidth: true }

                  // Previous track
                  Rectangle {
                    id: prevBtn
                    Layout.preferredWidth: Style.space(30)
                    Layout.preferredHeight: Style.space(30)
                    radius: width / 2
                    color: prevMouse.containsMouse && root.canGoPrevious
                      ? contentScope.btnHoverFill
                      : "transparent"
                    opacity: root.canGoPrevious ? 1.0 : 0.35
                    scale: prevMouse.pressed && root.canGoPrevious ? 0.92 : 1.0

                    Behavior on color { ColorAnimation { duration: Style.duration(110) } }
                    Behavior on scale { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }

                    PlainText {
                      anchors.centerIn: parent
                      text: "\u{F04AE}"
                      color: contentScope.fg
                      font.pixelSize: Style.font.subtitle + 2
                    }

                    MouseArea {
                      id: prevMouse
                      anchors.fill: parent
                      hoverEnabled: true
                      cursorShape: root.canGoPrevious ? Qt.PointingHandCursor : Qt.ArrowCursor
                      onClicked: root.previousTrack()
                    }
                  }

                  // Play / Pause primary circular accent button
                  Rectangle {
                    id: playBtn
                    Layout.preferredWidth: Style.space(36)
                    Layout.preferredHeight: Style.space(36)
                    radius: width / 2
                    color: root.canPlayPause ? Commons.Color.accent : contentScope.btnIdleFill
                    opacity: root.canPlayPause ? (playMouse.containsMouse ? 0.92 : 1.0) : 0.4
                    scale: playMouse.pressed && root.canPlayPause ? 0.92 : 1.0

                    Behavior on color { ColorAnimation { duration: Style.duration(140) } }
                    Behavior on opacity { NumberAnimation { duration: Style.duration(110) } }
                    Behavior on scale { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }

                    PlainText {
                      anchors.centerIn: parent
                      text: root.isPlaying ? "\u{F03E4}" : "\u{F040A}"
                      color: root.canPlayPause ? contentScope.onAccentFg : contentScope.fg
                      font.pixelSize: Style.font.iconLarge
                    }

                    MouseArea {
                      id: playMouse
                      anchors.fill: parent
                      hoverEnabled: true
                      cursorShape: root.canPlayPause ? Qt.PointingHandCursor : Qt.ArrowCursor
                      onClicked: root.togglePlayPause()
                    }
                  }

                  // Next track
                  Rectangle {
                    id: nextBtn
                    Layout.preferredWidth: Style.space(30)
                    Layout.preferredHeight: Style.space(30)
                    radius: width / 2
                    color: nextMouse.containsMouse && root.canGoNext
                      ? contentScope.btnHoverFill
                      : "transparent"
                    opacity: root.canGoNext ? 1.0 : 0.35
                    scale: nextMouse.pressed && root.canGoNext ? 0.92 : 1.0

                    Behavior on color { ColorAnimation { duration: Style.duration(110) } }
                    Behavior on scale { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }

                    PlainText {
                      anchors.centerIn: parent
                      text: "\u{F04AD}"
                      color: contentScope.fg
                      font.pixelSize: Style.font.subtitle + 2
                    }

                    MouseArea {
                      id: nextMouse
                      anchors.fill: parent
                      hoverEnabled: true
                      cursorShape: root.canGoNext ? Qt.PointingHandCursor : Qt.ArrowCursor
                      onClicked: root.nextTrack()
                    }
                  }

                  Item { Layout.fillWidth: true }

                  // Repeat toggle (None -> Playlist -> Track)
                  Rectangle {
                    id: repeatBtn
                    Layout.preferredWidth: Style.space(28)
                    Layout.preferredHeight: Style.space(28)
                    radius: width / 2
                    readonly property bool isActive: root.loopStateValue !== MprisLoopState.None
                    color: repeatMouse.containsMouse && root.loopSupported
                      ? contentScope.btnHoverFill
                      : (isActive ? Util.alpha(Commons.Color.accent, 0.16) : "transparent")
                    opacity: root.loopSupported ? 1.0 : 0.35
                    scale: repeatMouse.pressed && root.loopSupported ? 0.92 : 1.0

                    Behavior on color { ColorAnimation { duration: Style.duration(110) } }
                    Behavior on opacity { NumberAnimation { duration: Style.duration(110) } }
                    Behavior on scale { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }

                    PlainText {
                      anchors.centerIn: parent
                      text: root.loopStateValue === MprisLoopState.Track ? "\u{F0458}" : "\u{F0456}"
                      color: repeatBtn.isActive ? Commons.Color.accent : contentScope.mutedFg
                      font.pixelSize: Style.font.body
                    }

                    MouseArea {
                      id: repeatMouse
                      anchors.fill: parent
                      enabled: root.loopSupported
                      hoverEnabled: true
                      cursorShape: root.loopSupported ? Qt.PointingHandCursor : Qt.ArrowCursor
                      onClicked: root.cycleLoop()
                    }
                  }
                }
              }
            }

            // Seekable pill progress bar + timestamps
            Column {
              width: parent.width
              spacing: Style.space(4)

              PanelSlider {
                width: parent.width
                bar: root.bar
                enabled: root.canSeek
                opacity: root.trackLength > 0 ? 1.0 : 0.45
                value: root.progressValue
                fillColor: Commons.Color.accent
                knobColor: contentScope.fg
                trackColor: Util.alpha(contentScope.fg, 0.16)
                onMoved: function(v) {
                  root.seeking = true
                  root.seekRatio = MediaModel.clamp(v, 0, 1)
                }
                onReleased: function(v) {
                  root.seekToRatio(v)
                  root.seeking = false
                }
              }

              RowLayout {
                width: parent.width

                PlainText {
                  text: root.trackLength > 0 ? MediaModel.formatTime(root.effectivePosition) : "--:--"
                  color: contentScope.mutedFg
                  font.pixelSize: Style.font.caption
                }

                Item { Layout.fillWidth: true }

                PlainText {
                  text: root.trackLength > 0 ? MediaModel.formatTime(root.trackLength) : "--:--"
                  color: contentScope.mutedFg
                  font.pixelSize: Style.font.caption
                }
              }
            }
          }
        }

        // Player switcher card (only shown when 2+ MPRIS players are active)
        SquircleRect {
          visible: root.displayPlayers.length > 1
          width: parent.width
          implicitHeight: switcherCol.implicitHeight + Style.space(16)
          radius: contentScope.cardRadius
          color: contentScope.cardFill
          borderWidth: 1
          borderColor: contentScope.cardBorder

          Column {
            id: switcherCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: Style.space(10)
            anchors.rightMargin: Style.space(10)
            spacing: Style.space(6)

            PlainText {
              text: root.tr("media.players", "Players")
              color: contentScope.mutedFg
              font.pixelSize: Style.font.caption
              font.bold: true
            }

            Flow {
              width: parent.width
              spacing: Style.space(6)

              Repeater {
                model: root.displayPlayers

                Rectangle {
                  id: playerPill
                  required property var modelData
                  implicitWidth: Math.min(playerPillRow.implicitWidth + Style.space(16), switcherCol.width)
                  implicitHeight: Style.space(26)
                  radius: height / 2
                  color: modelData.active
                    ? Commons.Color.accent
                    : (playerPillMouse.containsMouse ? contentScope.btnHoverFill : contentScope.btnIdleFill)
                  scale: playerPillMouse.pressed ? 0.96 : 1.0

                  Behavior on color { ColorAnimation { duration: Style.duration(120) } }
                  Behavior on scale { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }

                  Row {
                    id: playerPillRow
                    anchors.centerIn: parent
                    spacing: Style.space(5)

                    PlainText {
                      anchors.verticalCenter: parent.verticalCenter
                      text: playerPill.modelData.playing ? "\u{F040A}" : "\u{F03E4}"
                      color: playerPill.modelData.active ? contentScope.onAccentFg : contentScope.mutedFg
                      font.pixelSize: Style.font.caption
                    }

                    PlainText {
                      anchors.verticalCenter: parent.verticalCenter
                      text: playerPill.modelData.label
                      color: playerPill.modelData.active ? contentScope.onAccentFg : contentScope.fg
                      font.pixelSize: Style.font.caption
                      font.bold: playerPill.modelData.active
                    }
                  }

                  MouseArea {
                    id: playerPillMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selectPlayerByKey(playerPill.modelData.key)
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
