import QtQuick
import QtQuick.Effects
import Quickshell.Services.UPower
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Item {
  id: root

  property string backgroundPath: ""
  property int backgroundVersion: 0
  property bool fingerprintConfigured: false
  property bool authenticatingPassword: false
  property string failureMessage: ""
  property int failedAttempts: 0
  property bool inputEnabled: true
  property bool loadBackground: true
  property string passwordText: ""
  property bool syncingPasswordText: false

  readonly property string placeholderText: "Enter Password"
  readonly property int fieldWidth: 381
  readonly property int fieldHeight: 67
  readonly property int outlineThickness: 3
  readonly property int fieldFontSize: Math.round(Style.font.heading * 1.125)
  readonly property int passwordDotFontSize: Math.round(Style.font.heading * 1.33)
  readonly property int passwordDotLetterSpacing: Math.round(Style.font.heading * 0.19)
  // Space to keep clear on each side of the field for the fingerprint icon
  // (icon width plus a gap) so the centered dots never run under it.
  readonly property real fingerprintReserve: fingerprintConfigured ? Math.round(fingerprintIcon.implicitWidth + 12) : 0
  // Shrink the dots to fit once the password outgrows the field, so every
  // keystroke stays visible — otherwise long passwords clip with no feedback.
  readonly property real passwordDotScale: dotMetrics.advanceWidth > 0
    ? Math.min(1, (passwordInput.width - 4) / dotMetrics.advanceWidth)
    : 1
  readonly property bool showPasswordCursor: inputEnabled && !authenticatingPassword && failureMessage.length === 0
  readonly property bool errorState: failureMessage.length > 0
  readonly property var inputBorderSpec: errorState
    ? Border.surfaceSpec("lock", "border-error", Commons.Color.lock.borderError, root.outlineThickness, "border-alpha")
    : Border.surfaceSpec("lock", "border-active", Commons.Color.lock.borderActive, root.outlineThickness, "border-alpha")

  signal submitPassword(string password)
  signal passwordTextEdited(string password)
  signal clearFailureRequested()
  signal wakeRequested()

  // Cache-busts the lock background by appending `?v=`. Adding a query
  // string keeps Image's loader happy while forcing it to reload when the
  // user picks a new background mid-session.
  function fileUrl(path) {
    if (!path) return ""
    var encoded = String(path).split("/").map(encodeURIComponent).join("/")
    return "file://" + encoded + "?v=" + backgroundVersion
  }

  function luminance(r, g, b) {
    function lin(c) { return c <= 0.03928 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4) }
    return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
  }

  function contrast(a, b) {
    return (Math.max(a, b) + 0.05) / (Math.min(a, b) + 0.05)
  }

  function forcePasswordFocus() {
    passwordInput.forceActiveFocus()
  }

  function clearPassword() {
    passwordTextEdited("")
  }

  function syncPasswordText() {
    if (passwordInput.text === passwordText) return
    syncingPasswordText = true
    passwordInput.text = passwordText
    syncingPasswordText = false
  }

  onPasswordTextChanged: syncPasswordText()
  onInputEnabledChanged: {
    if (inputEnabled) Qt.callLater(forcePasswordFocus)
  }
  Component.onCompleted: {
    syncPasswordText()
    if (inputEnabled) Qt.callLater(forcePasswordFocus)
  }

  // Measures the masked password at full size; passwordDotScale compares this
  // against the field width to decide how far the dots must shrink to fit.
  TextMetrics {
    id: dotMetrics
    font.family: Style.font.family
    font.pixelSize: root.passwordDotFontSize
    font.letterSpacing: root.passwordDotLetterSpacing
    text: "●".repeat(passwordInput.text.length)
  }

  Rectangle {
    anchors.fill: parent
    color: Commons.Color.background

    // Low-res copy of the wallpaper, used only to measure how bright it is
    // behind the battery indicator. Painted under the wallpaper so it's never seen.
    Canvas {
      id: wallpaperSampler
      readonly property real scale: 0.25
      anchors.fill: parent
      renderTarget: Canvas.Image
      readonly property string source: root.loadBackground ? root.fileUrl(root.backgroundPath) : ""
      onSourceChanged: if (source) loadImage(source)
      onImageLoaded: requestPaint()
      onAvailableChanged: if (available) requestPaint()
      Timer {
        interval: 300
        running: root.loadBackground && wallpaper.status === Image.Ready && batteryIndicator.backdropLuminance < 0
        repeat: true
        onTriggered: wallpaperSampler.requestPaint()
      }
      onPaint: {
        if (wallpaper.status !== Image.Ready || !batteryIndicator.visible || !source) return
        if (!isImageLoaded(source)) { loadImage(source); return }
        var ctx = getContext("2d")
        var s = scale
        ctx.reset()
        ctx.drawImage(source,
          (width - wallpaper.paintedWidth) / 2 * s, (height - wallpaper.paintedHeight) / 2 * s,
          wallpaper.paintedWidth * s, wallpaper.paintedHeight * s)
        var pad = 16
        var x = Math.max(0, Math.floor((batteryIndicator.x - pad) * s))
        var y = Math.max(0, Math.floor((batteryIndicator.y - pad) * s))
        var w = Math.max(1, Math.ceil((batteryIndicator.width + pad * 2) * s))
        var h = Math.max(1, Math.ceil((batteryIndicator.height + pad * 2) * s))
        var data = ctx.getImageData(x, y, w, h).data
        var r = 0, g = 0, b = 0
        var n = 0
        for (var i = 0; i < data.length; i += 4) {
          if (data[i + 3] === 0) continue
          r += data[i]; g += data[i + 1]; b += data[i + 2]; n++
        }
        if (n === 0) return
        batteryIndicator.backdropLuminance = root.luminance(r / n / 255, g / n / 255, b / n / 255)
      }
    }

    Image {
      id: wallpaper
      onStatusChanged: if (status === Image.Ready) wallpaperSampler.requestPaint()
      anchors.fill: parent
      source: root.loadBackground ? root.fileUrl(root.backgroundPath) : ""
      fillMode: Image.PreserveAspectCrop
      asynchronous: true
      cache: false
      sourceSize.width: width
      sourceSize.height: height
    }

    MultiEffect {
      anchors.fill: wallpaper
      source: wallpaper
      autoPaddingEnabled: false
      blurEnabled: root.loadBackground && wallpaper.status === Image.Ready
      blur: 1.0
      blurMax: 128
      blurMultiplier: 1.25
      contrast: -0.08
    }

    MouseArea {
      anchors.fill: parent
      hoverEnabled: true
      onClicked: { root.wakeRequested(); root.forcePasswordFocus() }
      onPositionChanged: root.wakeRequested()
    }

    BorderSurface {
      id: inputField
      width: root.fieldWidth
      height: root.fieldHeight
      anchors.centerIn: parent
      color: Commons.Color.lock.background
      borderSpec: root.inputBorderSpec
      radius: Style.cornerRadius
      clip: true

      TextInput {
        id: passwordInput
        anchors.fill: parent
        anchors.topMargin: inputField.borderTop
        // Reserve the fingerprint icon's width on both sides so the centered
        // dots stay symmetric and never slide under the icon as they grow.
        anchors.rightMargin: inputField.borderRight + 18 + root.fingerprintReserve
        anchors.bottomMargin: inputField.borderBottom
        anchors.leftMargin: inputField.borderLeft + 18 + root.fingerprintReserve
        verticalAlignment: TextInput.AlignVCenter
        horizontalAlignment: TextInput.AlignHCenter
        activeFocusOnPress: true
        clip: true
        enabled: root.inputEnabled && !root.authenticatingPassword
        readOnly: root.authenticatingPassword
        echoMode: TextInput.Password
        passwordCharacter: "\u25CF"
        passwordMaskDelay: 0
        color: Commons.Color.lock.text
        selectionColor: Commons.Color.lock.selection
        selectedTextColor: Commons.Color.lock.text
        font.family: Style.font.family
        font.pixelSize: text.length > 0 ? Math.max(1, Math.floor(root.passwordDotFontSize * root.passwordDotScale)) : root.fieldFontSize
        font.letterSpacing: text.length > 0 ? root.passwordDotLetterSpacing * root.passwordDotScale : 0
        cursorVisible: activeFocus && root.showPasswordCursor && text.length > 0
        cursorDelegate: Rectangle {
          width: 2
          color: Commons.Color.lock.text
          visible: passwordInput.cursorVisible
        }

        onTextChanged: {
          if (!root.syncingPasswordText) root.passwordTextEdited(text)
          if (text.length > 0) {
            root.wakeRequested()
          }
          if (text.length > 0 && root.failureMessage.length > 0) root.clearFailureRequested()
        }

        onAccepted: {
          var submitted = root.passwordText
          root.passwordTextEdited("")
          if (submitted.length > 0) root.submitPassword(submitted)
        }

        Keys.onPressed: function(event) {
          root.wakeRequested()
          if (event.key === Qt.Key_Escape || (event.modifiers & Qt.ControlModifier && event.key === Qt.Key_U)) {
            root.passwordTextEdited("")
            event.accepted = true
          }
        }
      }

      Text {
        textFormat: Text.PlainText
        anchors.fill: passwordInput
        text: root.authenticatingPassword ? "Checking…" : (root.failureMessage.length > 0 ? root.failureMessage : root.placeholderText)
        visible: passwordInput.text.length === 0
        color: root.authenticatingPassword ? Commons.Color.lock.text : (root.failureMessage.length > 0 ? Commons.Color.lock.textError : Commons.Color.lock.placeholder)
        font.family: Style.font.family
        font.pixelSize: root.fieldFontSize
        font.italic: !root.authenticatingPassword && root.failureMessage.length > 0
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
      }

      // Fingerprint hint pinned inside the field's right edge when a sensor is
      // enrolled, so the user knows they can touch to unlock instead of typing.
      // Matches hyprlock, which draws its fingerprint icon in the same spot.
      Text {
        id: fingerprintIcon
        objectName: "fingerprintIndicator"
        anchors.right: parent.right
        anchors.rightMargin: inputField.borderRight + 18
        anchors.verticalCenter: parent.verticalCenter
        visible: root.fingerprintConfigured
        text: "󰈷"
        color: Commons.Color.lock.placeholder
        font.family: Style.font.family
        font.pixelSize: Math.round(root.fieldFontSize * 1.1)
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
      }
    }

    // Battery icon and percentage below the password field. Hidden on
    // machines without a battery.
    Text {
      id: batteryIndicator
      objectName: "batteryIndicator"
      readonly property var device: UPower.displayDevice
      readonly property int level: device ? Math.round(device.percentage * 100) : 0
      readonly property bool charging: device && !UPower.onBattery
      anchors.top: inputField.bottom
      anchors.topMargin: 24
      anchors.horizontalCenter: inputField.horizontalCenter
      visible: !!(device && device.isPresent)
      text: {
        var charging = ["󰢜", "󰂆", "󰂇", "󰂈", "󰢝", "󰂉", "󰢞", "󰂊", "󰂋", "󰂅"]
        var discharging = ["󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"]
        var index = Math.max(0, Math.min(9, Math.floor(level / 10)))
        return (batteryIndicator.charging ? charging : discharging)[index] + "  " + level + "%"
      }
      // Use whichever theme colour (lock text or background) stands out more
      // against the wallpaper behind the indicator.
      property real backdropLuminance: -1
      readonly property color textColor: Commons.Color.lock.text
      readonly property color altColor: Commons.Color.background
      color: {
        if (backdropLuminance < 0) return textColor
        var t = root.contrast(root.luminance(textColor.r, textColor.g, textColor.b), backdropLuminance)
        var a = root.contrast(root.luminance(altColor.r, altColor.g, altColor.b), backdropLuminance)
        return a > t ? altColor : textColor
      }
      Behavior on color { ColorAnimation { duration: 200 } }
      onXChanged: wallpaperSampler.requestPaint()
      onYChanged: wallpaperSampler.requestPaint()
      onWidthChanged: wallpaperSampler.requestPaint()
      font.family: Style.font.family
      font.pixelSize: root.fieldFontSize
    }
  }
}
