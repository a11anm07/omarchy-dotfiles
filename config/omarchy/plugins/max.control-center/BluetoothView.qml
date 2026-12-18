import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "BluetoothModel.js" as BluetoothModel
import "SquircleMath.js" as SquircleMath

// Bluetooth drill-down sub-view: back navigation, adapter ToggleSwitch,
// and primitives-only Connected, Known, and Discovered device lists.
Column {
  id: root

  required property var controller
  required property var strings

  readonly property color fg: Commons.Color.popups.text
  readonly property color mutedFg: Util.alpha(fg, 0.62)
  readonly property color cardFill: Util.alpha(fg, 0.055)
  readonly property color cardBorder: Util.alpha(fg, 0.11)
  readonly property string backGlyph: Commons.I18n.rightToLeft ? "\u203A" : "\u2039"
  readonly property real rowRadius: SquircleMath.concentricRadius(Style.cornerRadius, Style.spacing.popupPadding, Style.space(12))

  readonly property bool hasAnyDevices: controller.connectedRows.length > 0
    || controller.knownRows.length > 0
    || controller.discoveredRows.length > 0

  spacing: Style.space(8)

  // Header: Back + Title + Adapter ToggleSwitch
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
      text: root.strings.t("cc.bluetooth")
      color: root.fg
      font.pixelSize: Style.font.subtitle
      font.bold: true
    }

    PlainText {
      visible: root.controller.bluetoothEnabled && root.controller.bluetoothDiscovering
      text: root.strings.t("cc.bt.scanning")
      color: root.mutedFg
      font.pixelSize: Style.font.caption
    }

    ToggleSwitch {
      visible: root.controller.hasBluetoothAdapter
      checked: root.controller.bluetoothEnabled
      trackHeight: Style.space(20)
      foreground: root.fg
      accent: Commons.Color.accent
      onToggled: root.controller.toggleBluetooth()
    }
  }

  // Empty / Off / No Adapter state
  Item {
    visible: !root.controller.hasBluetoothAdapter || !root.controller.bluetoothEnabled || !root.hasAnyDevices
    width: parent.width
    height: Style.space(52)

    PlainText {
      anchors.centerIn: parent
      text: !root.controller.hasBluetoothAdapter
        ? root.strings.t("cc.bt.noAdapter")
        : (!root.controller.bluetoothEnabled
          ? root.strings.t("cc.bt.turnedOff")
          : (root.controller.bluetoothDiscovering ? root.strings.t("cc.bt.scanning") : root.strings.t("cc.bt.noneFound")))
      color: root.mutedFg
      font.pixelSize: Style.font.body
    }
  }

  // Device lists
  Flickable {
    id: btFlick
    visible: root.controller.hasBluetoothAdapter && root.controller.bluetoothEnabled && root.hasAnyDevices
    width: parent.width
    height: Math.min(btListCol.implicitHeight, Style.space(300))
    contentWidth: width
    contentHeight: btListCol.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    WheelScroll {
      flickable: btFlick
      stepHeight: Style.space(42)
    }

    Column {
      id: btListCol
      width: btFlick.width
      spacing: Style.space(4)

      // CONNECTED
      PanelSectionHeader {
        visible: root.controller.connectedRows.length > 0
        width: parent.width
        text: root.strings.t("cc.bt.connected")
        foreground: root.fg
        topPadding: Style.space(2)
      }

      Repeater {
        model: root.controller.bluetoothEnabled ? root.controller.connectedRows : []

        delegate: SquircleRect {
          id: connDev
          required property var modelData
          readonly property string pending: root.controller.btPendingAction(modelData.address)

          width: btListCol.width
          height: Style.space(36)
          radius: root.rowRadius
          color: connMouse.containsMouse ? Util.alpha(Commons.Color.accent, 0.20) : Util.alpha(Commons.Color.accent, 0.14)
          borderWidth: 1
          borderColor: Util.alpha(Commons.Color.accent, 0.35)

          MouseArea {
            id: connMouse
            anchors.fill: parent
            enabled: connDev.pending === ""
            hoverEnabled: true
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: root.controller.disconnectBluetoothRow(connDev.modelData)
          }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Style.space(10)
            anchors.rightMargin: Style.space(10)
            spacing: Style.space(8)

            Rectangle {
              Layout.preferredWidth: Style.space(7)
              Layout.preferredHeight: Style.space(7)
              radius: width / 2
              color: Commons.Color.accent
            }

            PlainText {
              Layout.fillWidth: true
              text: BluetoothModel.deviceLabel(connDev.modelData)
              color: root.fg
              font.pixelSize: Style.font.body
              font.bold: true
            }

            PlainText {
              visible: connDev.pending !== ""
              text: root.controller.btPendingLabel(connDev.pending)
              color: Commons.Color.accent
              font.pixelSize: Style.font.caption - 1
            }

            PlainText {
              visible: connDev.pending === "" && connDev.modelData.batteryAvailable
              text: Commons.I18n.formatNumber(Math.round(connDev.modelData.battery * 100)) + "%"
              color: root.mutedFg
              font.pixelSize: Style.font.caption
            }
          }
        }
      }

      // MY DEVICES (known, disconnected)
      PanelSectionHeader {
        visible: root.controller.knownRows.length > 0
        width: parent.width
        text: root.strings.t("cc.bt.known")
        foreground: root.fg
        topPadding: root.controller.connectedRows.length > 0 ? Style.space(8) : Style.space(2)
      }

      Repeater {
        model: root.controller.bluetoothEnabled ? root.controller.knownRows : []

        delegate: SquircleRect {
          id: knownDev
          required property var modelData
          readonly property string pending: root.controller.btPendingAction(modelData.address)

          width: btListCol.width
          height: Style.space(36)
          radius: root.rowRadius
          color: knownMouse.containsMouse ? Util.alpha(root.fg, 0.08) : root.cardFill
          borderWidth: 1
          borderColor: root.cardBorder

          MouseArea {
            id: knownMouse
            anchors.fill: parent
            enabled: knownDev.pending === ""
            hoverEnabled: true
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: root.controller.connectBluetoothRow(knownDev.modelData)
          }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Style.space(10)
            anchors.rightMargin: Style.space(8)
            spacing: Style.space(8)

            PlainText {
              Layout.fillWidth: true
              text: BluetoothModel.deviceLabel(knownDev.modelData)
              color: root.fg
              font.pixelSize: Style.font.body
            }

            PlainText {
              visible: knownDev.pending !== ""
              text: root.controller.btPendingLabel(knownDev.pending)
              color: Commons.Color.accent
              font.pixelSize: Style.font.caption - 1
            }

            SquircleRect {
              visible: knownDev.pending === ""
              implicitWidth: btForgetLbl.implicitWidth + Style.space(10)
              implicitHeight: Style.space(22)
              radius: SquircleMath.concentricRadius(root.rowRadius, Style.space(7), Style.space(5))
              color: btForgetMouse.containsMouse ? Util.alpha(Commons.Color.urgent, 0.25) : Util.alpha(root.fg, 0.08)

              PlainText {
                id: btForgetLbl
                anchors.centerIn: parent
                text: root.strings.t("cc.bt.forget")
                color: btForgetMouse.containsMouse ? Commons.Color.urgent : root.mutedFg
                font.pixelSize: Style.font.caption - 1
              }

              MouseArea {
                id: btForgetMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: function(mouse) {
                  mouse.accepted = true
                  root.controller.forgetBluetoothRow(knownDev.modelData)
                }
              }
            }
          }
        }
      }

      // OTHER DEVICES (discovered while scanning)
      PanelSectionHeader {
        visible: root.controller.discoveredRows.length > 0
        width: parent.width
        text: root.strings.t("cc.bt.discovered")
        foreground: root.fg
        topPadding: (root.controller.connectedRows.length > 0 || root.controller.knownRows.length > 0) ? Style.space(8) : Style.space(2)
      }

      Repeater {
        model: root.controller.bluetoothEnabled ? root.controller.discoveredRows : []

        delegate: SquircleRect {
          id: discDev
          required property var modelData
          readonly property bool isGroup: !!modelData.groupKey
          readonly property string pending: isGroup ? "" : root.controller.btPendingAction(modelData.address)

          width: btListCol.width
          height: Style.space(34)
          radius: root.rowRadius
          color: discDevMouse.containsMouse ? Util.alpha(root.fg, 0.08) : root.cardFill
          borderWidth: 1
          borderColor: root.cardBorder

          MouseArea {
            id: discDevMouse
            anchors.fill: parent
            enabled: discDev.pending === ""
            hoverEnabled: true
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
              if (discDev.isGroup) root.controller.toggleDiscoveryGroup(discDev.modelData.groupKey)
              else root.controller.connectBluetoothRow(discDev.modelData)
            }
          }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: discDev.modelData.showAddress ? Style.space(18) : Style.space(10)
            anchors.rightMargin: Style.space(10)
            spacing: Style.space(8)

            PlainText {
              Layout.fillWidth: true
              text: discDev.isGroup
                ? discDev.modelData.name
                : (discDev.modelData.showAddress ? discDev.modelData.address : BluetoothModel.deviceLabel(discDev.modelData))
              color: discDev.modelData.showAddress ? root.mutedFg : root.fg
              font.pixelSize: discDev.modelData.showAddress ? Style.font.caption : Style.font.body
            }

            PlainText {
              visible: discDev.isGroup
              text: root.strings.tn("cc.bt.groupCount", discDev.modelData.groupCount || 0)
                .arg(Commons.I18n.formatNumber(discDev.modelData.groupCount || 0))
              color: root.mutedFg
              font.pixelSize: Style.font.caption
            }

            PlainText {
              visible: discDev.pending !== ""
              text: root.controller.btPendingLabel(discDev.pending)
              color: Commons.Color.accent
              font.pixelSize: Style.font.caption - 1
            }
          }
        }
      }
    }
  }
}
