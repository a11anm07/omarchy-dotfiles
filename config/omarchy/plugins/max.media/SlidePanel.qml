import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Ui
import qs.Commons
import qs.Commons as Commons

// Curtain-sliding layer-shell panel anchored to a bar widget.
// Mirrors qs.Ui's KeyboardPanel (focus priming, outside-click dismissal,
// multi-monitor dismiss twins, bar click forwarding, popout coordination, and
// "omarchy-keyboard-panel" blur namespace) while sliding the whole card
// smoothly out from under the bar edge instead of only fading/scaling in place.
PanelWindow {
  id: root

  required property Item anchorItem
  required property QtObject bar
  property var owner: null
  property int margin: Style.gapsOut
  property int padding: Style.spacing.popupPadding
  property int contentWidth: Style.space(280)
  property int contentHeight: Style.space(200)

  property int slideInDuration: 360
  property int slideOutDuration: 260

  property real drawnHeight: contentHeight
  property bool heightLive: false
  Behavior on drawnHeight {
    enabled: root.heightLive && root.morph >= 1
    NumberAnimation {
      duration: Style.duration(200)
      easing.type: Easing.Bezier
      easing.bezierCurve: Style.easeOut
    }
  }

  Timer {
    id: heightSettle
    interval: 60
    onTriggered: root.heightLive = root.open
  }

  property var borderSpec: Border.surfaceSpec("popups", "border", Commons.Color.popups.border, Math.max(1, Style.space(2)))
  property bool centerOnBar: false
  property bool open: false
  property int gap: Style.gapsOut
  property bool popoutSwitching: false
  property bool popoutSwitchClosing: false
  property bool focusPrimed: false
  property bool yielding: false

  onYieldingChanged: {
    if (yielding || !open) return
    focusPrimed = false
    beginFocusPrime()
    if (focusTarget) Qt.callLater(function() {
      if (root.open && !root.yielding && root.focusTarget) root.focusTarget.forceActiveFocus()
    })
  }

  property Item focusTarget: null
  default property alias contentItem: contentHolder.children

  property Component content: null
  property bool contentRequested: false
  readonly property Item loadedContent: contentLoader.item
  readonly property real loadedContentHeight: contentLoader.item ? contentLoader.item.implicitHeight : 0

  function ensureContent() {
    if (content) contentRequested = true
    return contentLoader.item
  }

  readonly property var coordinatorKey: owner || root
  readonly property var anchorWindow: anchorItem ? anchorItem.QsWindow.window : null
  readonly property string barPos: bar ? bar.position : "top"

  function close() {
    if (owner && "close" in owner) owner.close()
    else root.open = false
  }

  function beginFocusPrime() {
    if (open && backingWindowVisible) focusPrimeTimer.restart()
  }

  // --- screen + lifetime ---------------------------------------------------

  screen: anchorWindow ? anchorWindow.screen : null
  visible: open || card.shown > 0.001 || popoutSwitching
  color: "transparent"
  exclusionMode: ExclusionMode.Ignore

  WlrLayershell.namespace: "omarchy-keyboard-panel"
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: open && !yielding
    ? (focusPrimed ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.Exclusive)
    : WlrKeyboardFocus.None

  onBackingWindowVisibleChanged: beginFocusPrime()

  anchors {
    top: true
    bottom: true
    left: true
    right: true
  }

  readonly property real _barStripSize: bar ? barThickness + gap : 0
  mask: Region {
    item: root.yielding ? card : null
    width: root.screenW
    height: root.screenH
  }

  TransformWatcher {
    id: anchorWatcher
    a: anchorWindow ? anchorWindow.contentItem : null
    b: anchorItem
  }

  readonly property point anchorScreenPos: {
    const _ = anchorWatcher.transform
    if (!anchorItem || !anchorWindow) return Qt.point(0, 0)
    return anchorItem.mapToItem(anchorWindow.contentItem, 0, 0)
  }
  readonly property real anchorW: anchorItem ? anchorItem.width : 0
  readonly property real anchorH: anchorItem ? anchorItem.height : 0
  readonly property real screenW: screen ? screen.width : 0
  readonly property real screenH: screen ? screen.height : 0
  readonly property real availableCardWidth: screenW > 0
    ? Math.max(120, screenW - ((barPos === "left" || barPos === "right") ? barThickness + gap + margin : margin * 2))
    : 0
  readonly property real availableCardHeight: screenH > 0
    ? Math.max(120, screenH - ((barPos === "top" || barPos === "bottom") ? barThickness + gap + margin : margin * 2))
    : 0
  readonly property real verticalContentInset: padding * 2 + Border.top(borderSpec) + Border.bottom(borderSpec)

  function fittedContentWidth(width, cap) {
    var desired = Math.max(1, Number(width) || 1)
    var maxWidth = root.availableCardWidth > 0 ? root.availableCardWidth : desired
    if (cap !== undefined && Number(cap) > 0) maxWidth = Math.min(maxWidth, Number(cap))
    return Math.round(Math.min(desired, maxWidth))
  }

  function fittedContentHeight(implicitHeight, cap) {
    var desired = Math.max(root.verticalContentInset, (Number(implicitHeight) || 0) + root.verticalContentInset)
    var maxHeight = root.availableCardHeight > 0 ? root.availableCardHeight : desired
    if (cap !== undefined && Number(cap) > 0) maxHeight = Math.min(maxHeight, Number(cap))
    return Math.round(Math.min(desired, maxHeight))
  }

  function cappedContentHeight(height) {
    var desired = Math.max(root.padding * 2, Number(height) || root.padding * 2)
    var maxHeight = root.availableCardHeight > 0 ? root.availableCardHeight : desired
    return Math.round(Math.min(desired, maxHeight))
  }

  readonly property real barThickness: !bar ? 0
    : (typeof bar.barSizeFor === "function" && screen ? bar.barSizeFor(screen.name) : bar.barSize)
  readonly property real barW: anchorWindow ? anchorWindow.width : screenW
  readonly property real barH: anchorWindow ? anchorWindow.height : 0

  readonly property point cardOrigin: {
    if (!anchorItem || !bar) return Qt.point(margin, margin)
    var x = 0, y = 0
    if (centerOnBar && (barPos === "top" || barPos === "bottom")) {
      x = screenW / 2 - contentWidth / 2
      y = barPos === "bottom" ? screenH - barThickness - drawnHeight - gap : barThickness + gap
    } else if (centerOnBar) {
      x = barPos === "left" ? barThickness + gap : screenW - barThickness - contentWidth - gap
      y = screenH / 2 - drawnHeight / 2
    } else if (barPos === "bottom") {
      x = anchorScreenPos.x + anchorW / 2 - contentWidth / 2
      y = screenH - barThickness - drawnHeight - gap
    } else if (barPos === "left") {
      x = barThickness + gap
      y = anchorScreenPos.y + anchorH / 2 - drawnHeight / 2
    } else if (barPos === "right") {
      x = screenW - barThickness - contentWidth - gap
      y = anchorScreenPos.y + anchorH / 2 - drawnHeight / 2
    } else {
      x = anchorScreenPos.x + anchorW / 2 - contentWidth / 2
      y = barThickness + gap
    }
    x = Math.max(margin, Math.min(x, screenW - contentWidth - margin))
    y = Math.max(margin, Math.min(y, screenH - drawnHeight - margin))
    return Qt.point(Math.round(x), Math.round(y))
  }

  // --- popout coordination -------------------------------------------------

  onOpenChanged: {
    heightLive = false
    if (open) {
      heightSettle.restart()
      if (content) contentRequested = true
      focusPrimed = false
      beginFocusPrime()
      if (focusTarget) Qt.callLater(function() {
        if (root.open && root.focusTarget) root.focusTarget.forceActiveFocus()
      })
    } else {
      focusPrimeTimer.stop()
      focusPrimed = false
    }
    if (!bar) return
    if (open) {
      popoutSwitchClosing = false
      popoutSwitching = bar.activePopout && bar.activePopout !== coordinatorKey
      if (popoutSwitching) morphFromLastCard()
      bar.requestPopout(coordinatorKey)
      publishCard()
      if (popoutSwitching) popoutSwitchTimer.restart()
    } else {
      popoutSwitchClosing = !!(owner && owner.popoutSwitchClosing)
      popoutSwitching = false
      if (bar.activePopout === coordinatorKey) bar.releasePopout(coordinatorKey)
      if (popoutSwitchClosing) closeSwitchTimer.restart()
    }
  }

  Timer {
    id: focusPrimeTimer
    interval: 75
    onTriggered: if (root.open) root.focusPrimed = true
  }

  Timer {
    id: popoutSwitchTimer
    interval: 250
    onTriggered: root.popoutSwitching = false
  }

  // --- switching between panels --------------------------------------------

  readonly property rect cardTarget: Qt.rect(cardOrigin.x, cardOrigin.y, contentWidth, drawnHeight)
  onCardTargetChanged: publishCard()

  function publishCard() {
    if (!open || !bar || !screen || typeof bar.notePopoutCard !== "function") return
    bar.notePopoutCard({ screen: screen.name, x: cardTarget.x, y: cardTarget.y,
                         width: cardTarget.width, height: cardTarget.height })
  }

  readonly property bool takingOver: !!bar && !!bar.activePopout && bar.activePopout !== coordinatorKey
    && typeof bar.popoutCardFor === "function" && !!bar.popoutCardFor(coordinatorKey)

  property rect morphFrom: Qt.rect(0, 0, 0, 0)
  property real morph: 1

  function morphFromLastCard() {
    var last = bar && typeof bar.popoutCardFor === "function" ? bar.popoutCardFor(coordinatorKey) : null
    if (!last || !screen || last.screen !== screen.name) return
    morphFrom = Qt.rect(last.x, last.y, last.width, last.height)
    morphRun.restart()
  }

  NumberAnimation {
    id: morphRun
    target: root; property: "morph"; from: 0; to: 1
    duration: Style.duration(220)
    easing.type: Easing.Bezier
    easing.bezierCurve: Style.easeOut
  }

  function morphed(from, to) {
    return morph >= 1 ? to : from + (to - from) * morph
  }

  Timer {
    id: closeSwitchTimer
    interval: 1
    onTriggered: root.popoutSwitchClosing = false
  }

  // --- outside-click dismissal ---------------------------------------------

  MouseArea {
    id: dismissArea
    anchors.fill: parent
    enabled: root.open
    acceptedButtons: Qt.AllButtons
    hoverEnabled: true
    property bool hoveringBar: false
    cursorShape: hoveringBar ? Qt.PointingHandCursor : Qt.ArrowCursor

    function inBarRegion(px, py) {
      if (root.barPos === "bottom") return py >= root.screenH - root._barStripSize
      if (root.barPos === "left") return px <= root._barStripSize
      if (root.barPos === "right") return px >= root.screenW - root._barStripSize
      return py <= root._barStripSize
    }

    function barPoint(px, py) {
      if (root.barPos === "bottom") return Qt.point(px, py - (root.screenH - root.barH))
      if (root.barPos === "right") return Qt.point(px - (root.screenW - root.barW), py)
      return Qt.point(px, py)
    }

    function pressTargetAt(px, py) {
      if (!root.anchorWindow || !root.anchorWindow.contentItem || !root.bar || !root.bar.clickTargets) return null
      var p = barPoint(px, py)
      var targets = root.bar.clickTargets
      for (var i = targets.length - 1; i >= 0; i--) {
        var target = targets[i]
        if (!target || !target.triggerPress || target.visible === false || target.opacity === 0 || !target.mapToItem) continue
        if (root.bar.targetBelongsToWindow && !root.bar.targetBelongsToWindow(target, root.anchorWindow)) continue
        if (Util.itemContainsPoint(target, root.anchorWindow.contentItem, p.x, p.y)) return target
      }
      return null
    }

    function forwardBarClick(px, py, button) {
      if (button !== Qt.LeftButton && button !== Qt.RightButton && button !== Qt.MiddleButton) return false
      var target = pressTargetAt(px, py)
      if (!target) return false
      target.triggerPress(button)
      return true
    }

    property var heldTarget: null
    function hold(target, button) {
      if (heldTarget && heldTarget !== target && "heldButtons" in heldTarget) heldTarget.heldButtons = Qt.NoButton
      heldTarget = target && "heldButtons" in target ? target : null
      if (heldTarget) heldTarget.heldButtons = button
    }

    onPressed: function(mouse) {
      hold(root.focusPrimed && inBarRegion(mouse.x, mouse.y) ? pressTargetAt(mouse.x, mouse.y) : null, mouse.buttons)
    }
    onReleased: function(mouse) { hold(mouse.buttons ? heldTarget : null, mouse.buttons) }
    onCanceled: hold(null)
    onEnabledChanged: if (!enabled) hold(null)

    onPositionChanged: function(mouse) { hoveringBar = inBarRegion(mouse.x, mouse.y) }
    onExited: hoveringBar = false
    onClicked: function(mouse) {
      if (root.focusPrimed && inBarRegion(mouse.x, mouse.y) && forwardBarClick(mouse.x, mouse.y, mouse.button)) return
      root.close()
    }
  }

  Variants {
    model: root.open && !root.yielding ? Quickshell.screens : []

    delegate: Component {
      PanelWindow {
        required property var modelData

        screen: modelData
        visible: root.open && !!root.screen && modelData.name !== root.screen.name
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore

        WlrLayershell.namespace: "omarchy-keyboard-panel-dismiss"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
          top: true
          bottom: true
          left: true
          right: true
        }

        MouseArea {
          anchors.fill: parent
          acceptedButtons: Qt.AllButtons
          onPressed: root.close()
        }
      }
    }
  }

  // --- curtain viewport + sliding card -------------------------------------
  // Clipped along the bar's inner edge while animating so the panel glides
  // cleanly out from under the bar (and back behind it on close) without ever
  // overlapping the bar pill.
  Item {
    id: slideViewport
    x: root.barPos === "left" ? root.barThickness : 0
    y: root.barPos === "top" ? root.barThickness : 0
    width: (root.barPos === "left" || root.barPos === "right")
      ? Math.max(0, root.screenW - root.barThickness)
      : root.screenW
    height: (root.barPos === "top" || root.barPos === "bottom")
      ? Math.max(0, root.screenH - root.barThickness)
      : root.screenH
    clip: card.shown < 1

    BorderSurface {
      id: card
      x: root.morphed(root.morphFrom.x, root.cardOrigin.x) - slideViewport.x
      y: root.morphed(root.morphFrom.y, root.cardOrigin.y) - slideViewport.y
      width: root.morphed(root.morphFrom.width, root.contentWidth)
      height: root.morphed(root.morphFrom.height, root.drawnHeight)
      clip: root.morph < 1 || root.drawnHeight < root.contentHeight - 0.5
      color: Commons.Color.popups.background
      borderSpec: root.borderSpec
      padding: root.padding
      radius: Style.cornerRadius

      property real shown: root.open || root.popoutSwitching ? 1 : 0
      Behavior on shown {
        id: showing
        enabled: !root.takingOver && !(root.popoutSwitching && root.morph < 1)
        NumberAnimation {
          duration: Style.duration(showing.targetValue > 0 ? root.slideInDuration : root.slideOutDuration)
          easing.type: Easing.OutCubic
        }
      }

      // Soft feather-in as the card emerges from behind the bar, reaching full
      // opacity early so Hyprland's frosted glass blur stays consistent.
      opacity: Math.min(1, card.shown * 1.6)

      readonly property real slideProgress: 1 - card.shown
      readonly property real slideOffsetX: root.barPos === "left"
        ? -(card.width + card.x) * slideProgress
        : (root.barPos === "right" ? (slideViewport.width - card.x) * slideProgress : 0)
      readonly property real slideOffsetY: root.barPos === "top"
        ? -(card.height + card.y) * slideProgress
        : (root.barPos === "bottom" ? (slideViewport.height - card.y) * slideProgress : 0)

      transform: Translate {
        x: card.slideOffsetX
        y: card.slideOffsetY
      }

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
      }

      Item {
        id: contentHolder
        anchors.top: parent.top
        anchors.left: parent.left
        width: root.contentWidth - card.contentLeftInset - card.contentRightInset
        height: root.contentHeight - card.contentTopInset - card.contentBottomInset
        LayoutMirroring.enabled: Commons.I18n.rightToLeft
        LayoutMirroring.childrenInherit: true
        anchors.topMargin: card.contentTopInset
        anchors.leftMargin: card.contentLeftInset
        opacity: Math.min(1, root.morph * 1.6)

        Loader {
          id: contentLoader
          anchors.fill: parent
          focus: true
          active: !!root.content && (root.open || root.contentRequested)
          sourceComponent: root.content
        }
      }
    }
  }
}
