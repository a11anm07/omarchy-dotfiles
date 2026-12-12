import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "NetworkModel.js" as NetworkModel

// Wi-Fi drill-down sub-view: back navigation, radio switch, optional Ethernet
// and captive-portal banners, and scrollable Known/Other networks with inline
// passphrase entry. Consumes primitives-only `controller.wifiRows`.
Column {
  id: root

  required property var controller
  required property var strings

  readonly property color fg: Commons.Color.popups.text
  readonly property color mutedFg: Util.alpha(fg, 0.62)
  readonly property color cardFill: Util.alpha(fg, 0.055)
  readonly property color cardBorder: Util.alpha(fg, 0.11)
  readonly property string backGlyph: Commons.I18n.rightToLeft ? "\u203A" : "\u2039"

  spacing: Style.space(8)

  // Header: Back button + Title + Wi-Fi ToggleSwitch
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
      text: root.strings.t("cc.wifi")
      color: root.fg
      font.pixelSize: Style.font.subtitle
      font.bold: true
    }

    PlainText {
      visible: root.controller.wifiScanning && root.controller.wifiEnabled
      text: root.strings.t("cc.wifi.scanning")
      color: root.mutedFg
      font.pixelSize: Style.font.caption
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

  // Ethernet active banner
  Rectangle {
    visible: root.controller.networkKind === "ethernet"
    width: parent.width
    height: Style.space(34)
    radius: Math.max(Style.cornerRadius, Style.space(8))
    color: Util.alpha(Commons.Color.accent, 0.14)
    border.width: 1
    border.color: Util.alpha(Commons.Color.accent, 0.32)

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: Style.space(10)
      anchors.rightMargin: Style.space(10)
      spacing: Style.space(8)

      MacNetworkIcon {
        kind: "ethernet"
        color: Commons.Color.accent
      }

      PlainText {
        Layout.fillWidth: true
        text: root.strings.t("cc.ethernet")
        color: root.fg
        font.pixelSize: Style.font.body
        font.bold: true
      }

      PlainText {
        visible: root.controller.ethernetSpeed !== ""
        text: root.controller.ethernetSpeed
        color: root.mutedFg
        font.pixelSize: Style.font.caption
      }
    }
  }

  // Captive portal / limited connectivity banner
  Rectangle {
    visible: root.controller.hasCaptivePortal || root.controller.networkLimited
    width: parent.width
    height: Style.space(34)
    radius: Math.max(Style.cornerRadius, Style.space(8))
    color: Util.alpha(Commons.Color.warning, portalMouse.containsMouse ? 0.24 : 0.15)
    border.width: 1
    border.color: Util.alpha(Commons.Color.warning, 0.4)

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

  // Empty / Off state
  Item {
    visible: !root.controller.wifiEnabled || root.controller.wifiRows.length === 0
    width: parent.width
    height: Style.space(52)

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

  // Networks list
  Flickable {
    id: wifiFlick
    visible: root.controller.wifiEnabled && root.controller.wifiRows.length > 0
    width: parent.width
    height: Math.min(wifiListCol.implicitHeight, Style.space(300))
    contentWidth: width
    contentHeight: wifiListCol.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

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

          Rectangle {
            width: parent.width
            implicitHeight: rowCol.implicitHeight + Style.space(10)
            radius: Math.max(Style.cornerRadius, Style.space(8))
            color: modelData.connected
              ? Util.alpha(Commons.Color.accent, 0.14)
              : (rowMouse.containsMouse ? Util.alpha(root.fg, 0.08) : root.cardFill)
            border.width: 1
            border.color: modelData.connected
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
                    text: NetworkModel.wifiIconFor(netDelegate.modelData.signal)
                    color: netDelegate.modelData.connected ? Commons.Color.accent : root.fg
                    font.pixelSize: Style.font.subtitle
                  }

                  Column {
                    Layout.fillWidth: true
                    spacing: 0

                    PlainText {
                      width: parent.width
                      text: netDelegate.modelData.ssid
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
                  Rectangle {
                    visible: netDelegate.modelData.connected && !netDelegate.isRowBusy
                    implicitWidth: discLabel.implicitWidth + Style.space(12)
                    implicitHeight: Style.space(22)
                    radius: Style.space(6)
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
                  Rectangle {
                    visible: netDelegate.canForget && !netDelegate.isRowBusy
                    implicitWidth: forgetLabel.implicitWidth + Style.space(10)
                    implicitHeight: Style.space(22)
                    radius: Style.space(6)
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

              // Inline passphrase prompt
              Column {
                id: promptCol
                visible: netDelegate.showPasswordBox
                width: parent.width
                spacing: Style.space(6)

                onVisibleChanged: {
                  if (visible) {
                    identityField.text = root.controller.identityText
                    passField.text = root.controller.passwordText
                    Qt.callLater(function() {
                      if (!netDelegate.showPasswordBox) return
                      if (root.controller.passwordNeedsIdentity) identityField.forceActiveFocus()
                      else passField.forceActiveFocus()
                    })
                  } else {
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

                TextField {
                  id: passField
                  width: parent.width
                  password: true
                  verticalPadding: Style.space(4)
                  placeholderText: root.strings.t("cc.wifi.passphrasePlaceholder")
                  onTextChanged: {
                    if (netDelegate.showPasswordBox && root.controller.passwordText !== text)
                      root.controller.passwordText = text
                  }
                  Keys.onEscapePressed: root.controller.cancelPasswordPrompt()
                  onAccepted: root.controller.submitPasswordPrompt()
                }

                RowLayout {
                  width: parent.width
                  spacing: Style.space(6)

                  Item { Layout.fillWidth: true }

                  Rectangle {
                    implicitWidth: cancelLbl.implicitWidth + Style.space(14)
                    implicitHeight: Style.space(24)
                    radius: Style.space(6)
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

                  Rectangle {
                    implicitWidth: joinLbl.implicitWidth + Style.space(16)
                    implicitHeight: Style.space(24)
                    radius: Style.space(6)
                    readonly property bool canSubmit: root.controller.passwordText.length > 0
                      && (!root.controller.passwordNeedsIdentity || root.controller.identityText.trim().length > 0)
                    color: canSubmit
                      ? (joinMouse.containsMouse ? Qt.lighter(Commons.Color.accent, 1.1) : Commons.Color.accent)
                      : Util.alpha(root.fg, 0.12)

                    PlainText {
                      id: joinLbl
                      anchors.centerIn: parent
                      text: root.strings.t("cc.wifi.connect")
                      color: parent.canSubmit ? "#FFFFFF" : root.mutedFg
                      font.pixelSize: Style.font.caption
                      font.bold: true
                    }

                    MouseArea {
                      id: joinMouse
                      anchors.fill: parent
                      enabled: parent.canSubmit && !root.controller.wifiBusy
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
}
