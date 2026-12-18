import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "NetworkModel.js" as NetworkModel
import "SquircleMath.js" as SquircleMath

// Full-featured Wi-Fi / Network drill-down view inside Control Center:
// back navigation, QR share & Speed Test buttons, radio switch, live telemetry
// grid (ping, loss, rates, totals, copyable IP & gateway), Wi-Fi band selector,
// DNS provider selector, captive portal banner, and scrollable network list
// with inline passphrase + show/hide toggle.
Column {
  id: root

  required property var controller
  required property var strings

  readonly property color fg: Commons.Color.popups.text
  readonly property color mutedFg: Util.alpha(fg, 0.62)
  readonly property color cardFill: Util.alpha(fg, 0.055)
  readonly property color cardBorder: Util.alpha(fg, 0.11)
  readonly property string backGlyph: Commons.I18n.rightToLeft ? "\u203A" : "\u2039"
  readonly property real cardRadius: SquircleMath.concentricRadius(Style.cornerRadius, Style.spacing.popupPadding, Style.space(14))
  readonly property real rowRadius: SquircleMath.concentricRadius(Style.cornerRadius, Style.spacing.popupPadding, Style.space(12))
  readonly property real pillRadius: SquircleMath.concentricRadius(Style.cornerRadius, Style.spacing.popupPadding, Style.space(9))
  readonly property real innerBtnRadius: SquircleMath.concentricRadius(rowRadius, Style.space(7), Style.space(5))
  readonly property string headerTitle: {
    if (controller.networkKind === "ethernet") {
      return controller.ethernetSpeed !== ""
        ? root.strings.t("cc.ethernet") + " (" + controller.ethernetSpeed + ")"
        : root.strings.t("cc.ethernet")
    }
    if (controller.networkKind === "wifi" && controller.connectedSsid !== "")
      return controller.connectedSsid
    return root.strings.t("cc.wifi")
  }

  spacing: Style.space(8)

  // Header: Back + Title + QR Code + Speed Test + Wi-Fi ToggleSwitch
  RowLayout {
    width: parent.width
    spacing: Style.space(6)

    Rectangle {
      implicitWidth: Style.space(26)
      implicitHeight: Style.space(26)
      radius: width / 2
      color: backMouse.containsMouse ? Util.alpha(root.fg, 0.12) : Util.alpha(root.fg, 0.06)

      PlainText {
        anchors.centerIn: parent
        text: root.backGlyph
        color: root.fg
        font.pixelSize: Style.font.subtitle + 3
      }

      MouseArea {
        id: backMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.controller.goHome()
      }
    }

    PlainText {
      Layout.fillWidth: true
      text: root.headerTitle
      color: root.fg
      font.pixelSize: Style.font.subtitle
      font.bold: true
    }

    // Share Wi-Fi QR code button
    SquircleRect {
      id: qrBtn
      visible: root.controller.canShareWifi
      implicitWidth: Style.space(28)
      implicitHeight: Style.space(26)
      radius: root.pillRadius
      color: qrMouse.containsMouse ? Util.alpha(root.fg, 0.14) : Util.alpha(root.fg, 0.07)
      borderWidth: 1
      borderColor: qrMouse.containsMouse ? Util.alpha(root.fg, 0.22) : root.cardBorder

      PlainText {
        anchors.centerIn: parent
        text: "\u{F0432}"
        color: root.fg
        font.pixelSize: Style.font.subtitle + 2
      }

      MouseArea {
        id: qrMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.controller.summonWifiQr()
      }

      PanelToolTip {
        visible: qrMouse.containsMouse
        text: root.strings.t("cc.wifi.showQrCode")
        fontFamily: Style.font.family
      }
    }

    // Run Speed Test button
    SquircleRect {
      id: speedBtn
      visible: root.controller.canRunSpeedTest
      implicitWidth: Style.space(28)
      implicitHeight: Style.space(26)
      radius: root.pillRadius
      color: speedMouse.containsMouse ? Util.alpha(root.fg, 0.14) : Util.alpha(root.fg, 0.07)
      borderWidth: 1
      borderColor: speedMouse.containsMouse ? Util.alpha(root.fg, 0.22) : root.cardBorder

      PlainText {
        anchors.centerIn: parent
        text: "\u{F04C5}"
        color: root.fg
        font.pixelSize: Style.font.subtitle + 2
      }

      MouseArea {
        id: speedMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.controller.summonSpeedTest()
      }

      PanelToolTip {
        visible: speedMouse.containsMouse
        text: root.strings.t("cc.wifi.runSpeedTest")
        fontFamily: Style.font.family
      }
    }

    ToggleSwitch {
      visible: root.controller.canToggleWifi
      checked: root.controller.wifiEnabled
      trackHeight: Style.space(20)
      foreground: root.fg
      accent: Commons.Color.accent
      onToggled: root.controller.toggleWifi()
    }
  }

  // Captive portal / limited connectivity banner
  SquircleRect {
    visible: root.controller.hasCaptivePortal || root.controller.networkLimited
    width: parent.width
    height: Style.space(32)
    radius: root.rowRadius
    color: Util.alpha(Commons.Color.warning, portalMouse.containsMouse ? 0.24 : 0.15)
    borderWidth: 1
    borderColor: Util.alpha(Commons.Color.warning, 0.4)

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: Style.space(10)
      anchors.rightMargin: Style.space(10)
      spacing: Style.space(8)

      PlainText {
        Layout.fillWidth: true
        text: root.controller.hasCaptivePortal
          ? root.strings.t("cc.wifi.captivePortal")
          : root.strings.t("cc.wifi.limited")
        color: Commons.Color.warning
        font.pixelSize: Style.font.caption
        font.bold: true
      }

      PlainText {
        visible: root.controller.hasCaptivePortal
        text: Commons.I18n.rightToLeft ? "\u2039" : "\u203A"
        color: Commons.Color.warning
        font.pixelSize: Style.font.body
      }
    }

    MouseArea {
      id: portalMouse
      anchors.fill: parent
      enabled: root.controller.hasCaptivePortal
      hoverEnabled: true
      cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: root.controller.openCaptivePortal()
    }
  }

  // Live Connection Details card (Ping, Packet Loss, Rates, Totals, Copyable IP & Gateway)
  SquircleRect {
    visible: root.controller.hasConnectionDetails
    width: parent.width
    implicitHeight: detailsGrid.implicitHeight + Style.space(16)
    radius: root.cardRadius
    color: root.cardFill
    borderWidth: 1
    borderColor: root.cardBorder

    GridLayout {
      id: detailsGrid
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.leftMargin: Style.space(10)
      anchors.rightMargin: Style.space(10)
      columns: 4
      columnSpacing: Style.space(10)
      rowSpacing: Style.space(4)

      StatLabel { text: root.strings.t("cc.wifi.ping") }
      StatValue {
        text: root.controller.formatPingLatency(root.controller.internetPingLatency)
        color: root.controller.hasInternetPing && root.controller.internetPingPacketLoss > 0
          ? Commons.Color.urgent : root.fg
      }
      StatLabel { text: root.strings.t("cc.wifi.packetLoss") }
      StatValue {
        text: root.controller.formatPacketLoss(root.controller.internetPingPacketLoss)
        color: root.controller.hasInternetPing && root.controller.internetPingPacketLoss > 0
          ? Commons.Color.urgent : root.fg
      }

      StatLabel { text: root.strings.t("cc.wifi.receiving") }
      StatValue {
        text: root.controller.hasTransferStats ? root.controller.formatRate(root.controller.downloadRate) : "--"
      }
      StatLabel { text: root.strings.t("cc.wifi.sending") }
      StatValue {
        text: root.controller.hasTransferStats ? root.controller.formatRate(root.controller.uploadRate) : "--"
      }

      StatLabel { text: root.strings.t("cc.wifi.downloaded") }
      StatValue {
        text: root.controller.hasTransferStats
          ? root.controller.formatBytes(parseFloat(root.controller.networkInfo.rx_bytes || "0"))
          : "--"
      }
      StatLabel { text: root.strings.t("cc.wifi.uploaded") }
      StatValue {
        text: root.controller.hasTransferStats
          ? root.controller.formatBytes(parseFloat(root.controller.networkInfo.tx_bytes || "0"))
          : "--"
      }

      StatLabel { text: root.strings.t("cc.wifi.ipAddress") }
      CopyableStatValue {
        field: "ip"
        rawValue: root.controller.networkInfo.ip || ""
        tooltip: root.strings.t("cc.wifi.copyIp")
      }
      StatLabel { text: root.strings.t("cc.wifi.gateway") }
      CopyableStatValue {
        field: "gateway"
        rawValue: root.controller.networkInfo.gateway || ""
        tooltip: root.strings.t("cc.wifi.copyGateway")
      }
    }
  }

  // Wi-Fi Band Selector (shown when >1 band is available or a band is pinned)
  Column {
    visible: root.controller.canSelectBand
    width: parent.width
    spacing: Style.space(6)

    RowLayout {
      width: parent.width
      spacing: Style.space(6)

      PanelSectionHeader {
        Layout.fillWidth: true
        text: root.controller.bandSectionTitle
        foreground: root.fg
        topPadding: Style.space(2)
      }

      PlainText {
        text: root.strings.t("cc.wifi.bandAuto")
        color: root.mutedFg
        font.pixelSize: Style.font.caption
      }

      ToggleSwitch {
        id: bandAutoToggle
        trackHeight: Style.space(16)
        cursorPad: Style.space(2)
        checked: !root.controller.bandPinned
        busy: root.controller.bandBusy
        foreground: root.fg
        accent: Commons.Color.accent
        onToggled: root.controller.toggleBandAuto()

        PanelToolTip {
          visible: bandAutoToggle.containsMouse
          text: root.controller.bandPinned
            ? root.strings.t("cc.wifi.bandAutoTooltip")
            : root.strings.t("cc.wifi.stayOnBand").arg(root.controller.bandLabel(root.controller.bandCurrent))
          fontFamily: Style.font.family
        }
      }
    }

    Item {
      width: parent.width
      clip: true
      visible: height > 0
      height: root.controller.bandPillsVisible ? bandRow.implicitHeight : 0
      opacity: root.controller.bandPillsVisible ? 1 : 0

      Behavior on height { NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
      Behavior on opacity { NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }

      Row {
        id: bandRow
        width: parent.width
        spacing: Style.space(6)
        readonly property int count: Math.max(1, root.controller.bandAvailable.length)
        readonly property real cellW: (width - spacing * (count - 1)) / count

        Repeater {
          model: root.controller.bandAvailable

          delegate: SquircleRect {
            id: bandPill
            required property string modelData
            readonly property bool isCurrent: root.controller.bandCurrent === modelData
            readonly property bool isSelected: root.controller.bandEffective === modelData

            width: bandRow.cellW
            height: Style.space(26)
            radius: root.pillRadius
            color: isSelected
              ? Util.alpha(Commons.Color.accent, 0.24)
              : (isCurrent ? Util.alpha(Commons.Color.accent, 0.12)
                : (bandPillMouse.containsMouse ? Util.alpha(root.fg, 0.10) : root.cardFill))
            borderWidth: 1
            borderColor: isSelected
              ? Util.alpha(Commons.Color.accent, 0.55)
              : (isCurrent ? Util.alpha(Commons.Color.accent, 0.30) : root.cardBorder)

            PlainText {
              anchors.centerIn: parent
              text: root.controller.bandLabel(bandPill.modelData)
              color: bandPill.isSelected || bandPill.isCurrent ? root.fg : root.mutedFg
              font.pixelSize: Style.font.caption
              font.bold: bandPill.isSelected
            }

            MouseArea {
              id: bandPillMouse
              anchors.fill: parent
              enabled: !root.controller.netConfigBusy
              hoverEnabled: true
              cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
              onClicked: root.controller.setBand(bandPill.modelData)
            }

            PanelToolTip {
              visible: bandPillMouse.containsMouse
              text: root.controller.bandTooltip(bandPill.modelData)
              fontFamily: Style.font.family
            }
          }
        }
      }
    }
  }

  // DNS Provider Selector
  Column {
    width: parent.width
    spacing: Style.space(6)

    PanelSectionHeader {
      width: parent.width
      text: root.strings.t("cc.wifi.dnsProvider")
      foreground: root.fg
      topPadding: Style.space(2)
    }

    Row {
      id: dnsRow
      width: parent.width
      spacing: Style.space(6)
      readonly property int count: Math.max(1, root.controller.dnsProviders.length)
      readonly property real cellW: (width - spacing * (count - 1)) / count

      Repeater {
        model: root.controller.dnsProviders

        delegate: SquircleRect {
          id: dnsPill
          required property string modelData
          readonly property bool isActive: root.controller.dnsEffective === modelData

          width: dnsRow.cellW
          height: Style.space(26)
          radius: root.pillRadius
          color: isActive
            ? Util.alpha(Commons.Color.accent, 0.22)
            : (dnsMouse.containsMouse ? Util.alpha(root.fg, 0.10) : root.cardFill)
          borderWidth: 1
          borderColor: isActive ? Util.alpha(Commons.Color.accent, 0.55) : root.cardBorder

          PlainText {
            anchors.centerIn: parent
            width: parent.width - Style.space(8)
            horizontalAlignment: Text.AlignHCenter
            text: dnsPill.modelData === "Custom" ? root.strings.t("cc.wifi.dnsCustom") : dnsPill.modelData
            color: dnsPill.isActive ? root.fg : root.mutedFg
            font.pixelSize: Style.font.caption
            font.bold: dnsPill.isActive
          }

          MouseArea {
            id: dnsMouse
            anchors.fill: parent
            enabled: !root.controller.netConfigBusy
            hoverEnabled: true
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: root.controller.setDns(dnsPill.modelData)
          }
        }
      }
    }
  }

  // Empty / Off state for Wi-Fi networks
  Item {
    visible: !root.controller.wifiEnabled || root.controller.wifiRows.length === 0
    width: parent.width
    height: Style.space(44)

    PlainText {
      anchors.centerIn: parent
      text: !root.controller.wifiAvailable
        ? root.strings.t("cc.unavailable")
        : (!root.controller.wifiEnabled
          ? root.strings.t("cc.wifi.turnedOff")
          : (root.controller.wifiScanning ? root.strings.t("cc.wifi.scanning") : root.strings.t("cc.wifi.noneFound")))
      color: root.mutedFg
      font.pixelSize: Style.font.body
    }
  }

  // Scrollable Wi-Fi networks list
  Flickable {
    id: wifiFlick
    visible: root.controller.wifiEnabled && root.controller.wifiRows.length > 0
    width: parent.width
    height: Math.min(wifiListCol.implicitHeight, Style.space(220))
    contentWidth: width
    contentHeight: wifiListCol.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    WheelScroll {
      flickable: wifiFlick
      stepHeight: Style.space(42)
    }

    Column {
      id: wifiListCol
      width: wifiFlick.width
      spacing: Style.space(4)

      Repeater {
        model: root.controller.wifiEnabled ? root.controller.wifiRows : []

        delegate: Column {
          id: netDelegate
          required property var modelData
          required property int index

          width: wifiListCol.width
          spacing: Style.space(4)

          readonly property string sectionHeading: NetworkModel.wifiSectionTitle(
            root.controller.wifiRows,
            index,
            function(key, fallback) {
              if (key === "network.knownNetworks") return root.strings.t("cc.wifi.known")
              if (key === "network.otherNetworks") return root.strings.t("cc.wifi.other")
              return fallback
            }
          )
          readonly property bool isRowBusy: root.controller.wifiActionKind !== "" && root.controller.wifiActionSsid === modelData.ssid
          readonly property bool hasRowError: root.controller.wifiFailureKind !== "" && root.controller.wifiFailureSsid === modelData.ssid
          readonly property bool showPasswordBox: root.controller.passwordSsid !== "" && root.controller.passwordSsid === modelData.ssid
          readonly property bool needsCreds: root.controller.wifiRequiresCredentials(modelData.security)
          readonly property bool canForget: NetworkModel.canForgetNetwork(modelData)

          PanelSectionHeader {
            visible: netDelegate.sectionHeading !== ""
            width: parent.width
            text: netDelegate.sectionHeading
            foreground: root.fg
            topPadding: index === 0 ? Style.space(2) : Style.space(8)
          }

          SquircleRect {
            width: parent.width
            implicitHeight: rowCol.implicitHeight + Style.space(10)
            radius: root.rowRadius
            color: modelData.connected
              ? Util.alpha(Commons.Color.accent, 0.14)
              : (rowMouse.containsMouse ? Util.alpha(root.fg, 0.08) : root.cardFill)
            borderWidth: 1
            borderColor: modelData.connected
              ? Util.alpha(Commons.Color.accent, 0.35)
              : (netDelegate.showPasswordBox ? Util.alpha(Commons.Color.accent, 0.4) : root.cardBorder)

            Behavior on color { ColorAnimation { duration: Style.duration(110) } }

            Column {
              id: rowCol
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              anchors.leftMargin: Style.space(10)
              anchors.rightMargin: Style.space(8)
              spacing: Style.space(6)

              Item {
                width: parent.width
                height: Style.space(28)

                MouseArea {
                  id: rowMouse
                  anchors.fill: parent
                  enabled: !root.controller.wifiBusy
                  hoverEnabled: true
                  cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                  onClicked: root.controller.activateWifiRow(netDelegate.modelData)
                }

                RowLayout {
                  anchors.fill: parent
                  spacing: Style.space(8)

                  PlainText {
                    text: NetworkModel.connectionIcon(
                      "wifi",
                      netDelegate.modelData.signal,
                      netDelegate.modelData.connected && root.controller.networkKind === "wifi"
                        ? root.controller.connectivity : ""
                    )
                    color: netDelegate.modelData.connected
                      ? (root.controller.networkRestricted ? Commons.Color.warning : Commons.Color.accent)
                      : root.fg
                    font.pixelSize: Style.font.subtitle
                  }

                  Column {
                    Layout.fillWidth: true
                    spacing: 0

                    PlainText {
                      width: parent.width
                      text: netDelegate.modelData.ssid || root.strings.t("cc.wifi.hidden")
                      color: root.fg
                      font.pixelSize: Style.font.body
                      font.bold: netDelegate.modelData.connected
                    }

                    PlainText {
                      visible: netDelegate.isRowBusy || netDelegate.hasRowError
                      width: parent.width
                      text: netDelegate.isRowBusy
                        ? root.controller.wifiBusyLabel
                        : root.controller.wifiFailureReason
                      color: netDelegate.hasRowError ? Commons.Color.urgent : Commons.Color.accent
                      font.pixelSize: Style.font.caption - 1
                    }
                  }

                  PlainText {
                    visible: netDelegate.needsCreds && !netDelegate.modelData.known && !netDelegate.modelData.connected
                    text: "\u{F033E}"
                    color: root.mutedFg
                    font.pixelSize: Style.font.caption
                  }

                  // Disconnect button on connected network
                  SquircleRect {
                    visible: netDelegate.modelData.connected && !netDelegate.isRowBusy
                    implicitWidth: discLabel.implicitWidth + Style.space(12)
                    implicitHeight: Style.space(22)
                    radius: root.innerBtnRadius
                    color: discMouse.containsMouse ? Util.alpha(root.fg, 0.16) : Util.alpha(root.fg, 0.09)

                    PlainText {
                      id: discLabel
                      anchors.centerIn: parent
                      text: root.strings.t("cc.wifi.disconnect")
                      color: root.fg
                      font.pixelSize: Style.font.caption - 1
                    }

                    MouseArea {
                      id: discMouse
                      anchors.fill: parent
                      enabled: !root.controller.wifiBusy
                      hoverEnabled: true
                      cursorShape: Qt.PointingHandCursor
                      onClicked: function(mouse) {
                        mouse.accepted = true
                        root.controller.disconnectWifiRow(netDelegate.modelData.ssid)
                      }
                    }
                  }

                  // Forget button on known disconnected network
                  SquircleRect {
                    visible: netDelegate.canForget && !netDelegate.isRowBusy
                    implicitWidth: forgetLabel.implicitWidth + Style.space(10)
                    implicitHeight: Style.space(22)
                    radius: root.innerBtnRadius
                    color: forgetMouse.containsMouse ? Util.alpha(Commons.Color.urgent, 0.25) : Util.alpha(root.fg, 0.08)

                    PlainText {
                      id: forgetLabel
                      anchors.centerIn: parent
                      text: root.strings.t("cc.wifi.forget")
                      color: forgetMouse.containsMouse ? Commons.Color.urgent : root.mutedFg
                      font.pixelSize: Style.font.caption - 1
                    }

                    MouseArea {
                      id: forgetMouse
                      anchors.fill: parent
                      enabled: !root.controller.wifiBusy
                      hoverEnabled: true
                      cursorShape: Qt.PointingHandCursor
                      onClicked: function(mouse) {
                        mouse.accepted = true
                        root.controller.forgetWifiRow(netDelegate.modelData)
                      }
                    }
                  }
                }
              }

              // Inline passphrase prompt with show/hide password toggle
              Column {
                id: promptCol
                property bool revealed: false
                visible: netDelegate.showPasswordBox
                width: parent.width
                spacing: Style.space(6)

                onVisibleChanged: {
                  if (visible) {
                    revealed = false
                    identityField.text = root.controller.identityText
                    passField.text = root.controller.passwordText
                    Qt.callLater(function() {
                      if (!netDelegate.showPasswordBox) return
                      if (root.controller.passwordNeedsIdentity) identityField.forceActiveFocus()
                      else passField.forceActiveFocus()
                    })
                  } else {
                    revealed = false
                    identityField.text = ""
                    passField.text = ""
                  }
                }

                TextField {
                  id: identityField
                  visible: root.controller.passwordNeedsIdentity
                  width: parent.width
                  verticalPadding: Style.space(4)
                  placeholderText: root.strings.t("cc.wifi.identityPlaceholder")
                  onTextChanged: {
                    if (netDelegate.showPasswordBox && root.controller.identityText !== text)
                      root.controller.identityText = text
                  }
                  Keys.onEscapePressed: root.controller.cancelPasswordPrompt()
                  onAccepted: passField.forceActiveFocus()
                }

                RowLayout {
                  width: parent.width
                  spacing: Style.space(6)

                  TextField {
                    id: passField
                    Layout.fillWidth: true
                    password: true
                    revealed: promptCol.revealed
                    verticalPadding: Style.space(4)
                    placeholderText: root.strings.t("cc.wifi.passphrasePlaceholder")
                    onTextChanged: {
                      if (netDelegate.showPasswordBox && root.controller.passwordText !== text)
                        root.controller.passwordText = text
                    }
                    Keys.onEscapePressed: root.controller.cancelPasswordPrompt()
                    onAccepted: root.controller.submitPasswordPrompt()
                  }

                  SquircleRect {
                    implicitWidth: Style.space(26)
                    implicitHeight: Style.space(26)
                    radius: root.innerBtnRadius
                    color: eyeMouse.containsMouse ? Util.alpha(root.fg, 0.14) : Util.alpha(root.fg, 0.08)

                    PlainText {
                      anchors.centerIn: parent
                      text: promptCol.revealed ? "\u{F0209}" : "\u{F0208}"
                      color: root.fg
                      font.pixelSize: Style.font.body
                    }

                    MouseArea {
                      id: eyeMouse
                      anchors.fill: parent
                      hoverEnabled: true
                      cursorShape: Qt.PointingHandCursor
                      onClicked: promptCol.revealed = !promptCol.revealed
                    }

                    PanelToolTip {
                      visible: eyeMouse.containsMouse
                      text: promptCol.revealed
                        ? root.strings.t("cc.wifi.hidePassword")
                        : root.strings.t("cc.wifi.showPassword")
                      fontFamily: Style.font.family
                    }
                  }
                }

                RowLayout {
                  width: parent.width
                  spacing: Style.space(6)

                  Item { Layout.fillWidth: true }

                  SquircleRect {
                    implicitWidth: cancelLbl.implicitWidth + Style.space(14)
                    implicitHeight: Style.space(24)
                    radius: root.innerBtnRadius
                    color: cancelMouse.containsMouse ? Util.alpha(root.fg, 0.14) : Util.alpha(root.fg, 0.08)

                    PlainText {
                      id: cancelLbl
                      anchors.centerIn: parent
                      text: root.strings.t("cc.wifi.cancel")
                      color: root.fg
                      font.pixelSize: Style.font.caption
                    }

                    MouseArea {
                      id: cancelMouse
                      anchors.fill: parent
                      hoverEnabled: true
                      cursorShape: Qt.PointingHandCursor
                      onClicked: root.controller.cancelPasswordPrompt()
                    }
                  }

                  SquircleRect {
                    id: joinBtn
                    implicitWidth: joinLbl.implicitWidth + Style.space(16)
                    implicitHeight: Style.space(24)
                    radius: root.innerBtnRadius
                    readonly property bool canSubmit: root.controller.passwordText.length > 0
                      && (!root.controller.passwordNeedsIdentity || root.controller.identityText.trim().length > 0)
                    color: canSubmit
                      ? (joinMouse.containsMouse ? Qt.lighter(Commons.Color.accent, 1.1) : Commons.Color.accent)
                      : Util.alpha(root.fg, 0.12)

                    PlainText {
                      id: joinLbl
                      anchors.centerIn: parent
                      text: root.strings.t("cc.wifi.connect")
                      color: joinBtn.canSubmit ? "#FFFFFF" : root.mutedFg
                      font.pixelSize: Style.font.caption
                      font.bold: true
                    }

                    MouseArea {
                      id: joinMouse
                      anchors.fill: parent
                      enabled: joinBtn.canSubmit && !root.controller.wifiBusy
                      hoverEnabled: true
                      cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                      onClicked: root.controller.submitPasswordPrompt()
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

  component StatLabel: PlainText {
    color: root.mutedFg
    font.pixelSize: Style.font.caption
  }

  component StatValue: PlainText {
    Layout.fillWidth: true
    horizontalAlignment: Text.AlignRight
    color: root.fg
    font.pixelSize: Style.font.caption
  }

  component CopyableStatValue: Item {
    id: copyItem
    required property string field
    required property string rawValue
    required property string tooltip

    readonly property bool isCopied: root.controller.copiedField === field
    readonly property bool canCopy: rawValue !== ""

    Layout.fillWidth: true
    implicitHeight: valText.implicitHeight
    implicitWidth: valText.implicitWidth

    PlainText {
      id: valText
      anchors.fill: parent
      horizontalAlignment: Text.AlignRight
      text: copyItem.isCopied
        ? root.strings.t("cc.wifi.copied")
        : (copyItem.canCopy ? copyItem.rawValue : "--")
      color: copyItem.isCopied
        ? Commons.Color.accent
        : (copyMouse.containsMouse && copyItem.canCopy ? Commons.Color.accent : root.fg)
      font.pixelSize: Style.font.caption
    }

    MouseArea {
      id: copyMouse
      anchors.fill: parent
      enabled: copyItem.canCopy
      hoverEnabled: enabled
      cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: root.controller.copyNetworkValue(copyItem.field, copyItem.rawValue)
    }

    PanelToolTip {
      visible: copyMouse.containsMouse && copyItem.canCopy && !copyItem.isCopied
      text: copyItem.tooltip
      fontFamily: Style.font.family
    }
  }
}
