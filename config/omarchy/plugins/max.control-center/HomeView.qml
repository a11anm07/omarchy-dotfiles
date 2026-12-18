import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "SquircleMath.js" as SquircleMath

// Compact macOS-style Control Center home screen:
// Connectivity card (Wi-Fi + Bluetooth circle toggles & drill-down rows)
// above a Sound card (output volume slider, mute toggle, output switcher).
Column {
  id: root

  required property var controller
  required property var strings

  readonly property color fg: Commons.Color.popups.text
  readonly property color mutedFg: Util.alpha(fg, 0.62)
  readonly property color cardFill: Util.alpha(fg, 0.055)
  readonly property color cardBorder: Util.alpha(fg, 0.11)
  readonly property color dividerColor: Util.alpha(fg, 0.09)
  readonly property color circleOffFill: Util.alpha(fg, 0.13)
  readonly property color onAccentFg: "#FFFFFF"
  readonly property real cardRadius: SquircleMath.concentricRadius(Style.cornerRadius, Style.spacing.popupPadding, Style.space(16))
  readonly property real tileRadius: SquircleMath.concentricRadius(cardRadius, Style.space(6), Style.space(6))
  readonly property string chevronGlyph: Commons.I18n.rightToLeft ? "\u2039" : "\u203A"

  spacing: Style.space(8)

  // Connectivity card (Wi-Fi + Bluetooth)
  SquircleRect {
    width: parent.width
    implicitHeight: connCol.implicitHeight + Style.space(12)
    radius: root.cardRadius
    color: root.cardFill
    borderWidth: 1
    borderColor: root.cardBorder

    Column {
      id: connCol
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.margins: Style.space(6)
      spacing: Style.space(4)

      // Wi-Fi row
      SquircleRect {
        id: wifiTile
        width: parent.width
        height: Style.space(46)
        radius: root.tileRadius
        color: wifiRowMouse.containsMouse ? Util.alpha(root.fg, 0.07) : "transparent"

        Behavior on color { ColorAnimation { duration: Style.duration(110) } }

        MouseArea {
          id: wifiRowMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.controller.openView("wifi")
        }

        RowLayout {
          anchors.fill: parent
          anchors.leftMargin: Style.space(6)
          anchors.rightMargin: Style.space(8)
          spacing: Style.space(10)

          // Circular Wi-Fi toggle button
          Rectangle {
            id: wifiCircle
            Layout.preferredWidth: Style.space(32)
            Layout.preferredHeight: Style.space(32)
            radius: width / 2
            readonly property bool isActive: root.controller.networkKind === "wifi"
              || root.controller.networkKind === "ethernet"
              || root.controller.wifiEnabled
            color: isActive ? Commons.Color.accent : root.circleOffFill
            scale: wifiToggleMouse.pressed ? 0.92 : 1.0

            Behavior on color { ColorAnimation { duration: Style.duration(140) } }
            Behavior on scale { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }

            MacNetworkIcon {
              anchors.centerIn: parent
              kind: root.controller.networkKind === "ethernet"
                ? "ethernet"
                : (root.controller.wifiEnabled ? "wifi" : "disconnected")
              signalStrength: root.controller.networkKind === "wifi" ? root.controller.wifiSignalStrength : 100
              color: wifiCircle.isActive ? root.onAccentFg : root.fg
            }

            MouseArea {
              id: wifiToggleMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: root.controller.canToggleWifi ? Qt.PointingHandCursor : Qt.ArrowCursor
              onClicked: function(mouse) {
                mouse.accepted = true
                if (root.controller.canToggleWifi) root.controller.toggleWifi()
                else root.controller.openView("wifi")
              }
            }
          }

          Column {
            Layout.fillWidth: true
            spacing: Style.space(1)

            PlainText {
              width: parent.width
              text: root.strings.t("cc.wifi")
              color: root.fg
              font.pixelSize: Style.font.body
              font.bold: true
            }

            PlainText {
              width: parent.width
              text: root.controller.wifiSubtitle
              color: root.controller.hasCaptivePortal ? Commons.Color.warning : root.mutedFg
              font.pixelSize: Style.font.caption
            }
          }

          PlainText {
            text: root.chevronGlyph
            color: root.mutedFg
            font.pixelSize: Style.font.subtitle + 2
          }
        }
      }

      // Hairline divider
      Rectangle {
        width: parent.width - Style.space(12)
        anchors.horizontalCenter: parent.horizontalCenter
        height: 1
        color: root.dividerColor
      }

      // Bluetooth row
      SquircleRect {
        id: btTile
        width: parent.width
        height: Style.space(46)
        radius: root.tileRadius
        color: btRowMouse.containsMouse ? Util.alpha(root.fg, 0.07) : "transparent"

        Behavior on color { ColorAnimation { duration: Style.duration(110) } }

        MouseArea {
          id: btRowMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.controller.openView("bluetooth")
        }

        RowLayout {
          anchors.fill: parent
          anchors.leftMargin: Style.space(6)
          anchors.rightMargin: Style.space(8)
          spacing: Style.space(10)

          // Circular Bluetooth toggle button
          Rectangle {
            id: btCircle
            Layout.preferredWidth: Style.space(32)
            Layout.preferredHeight: Style.space(32)
            radius: width / 2
            readonly property bool isActive: root.controller.hasBluetoothAdapter && root.controller.bluetoothEnabled
            color: isActive ? Commons.Color.accent : root.circleOffFill
            scale: btToggleMouse.pressed ? 0.92 : 1.0

            Behavior on color { ColorAnimation { duration: Style.duration(140) } }
            Behavior on scale { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }

            MacBluetoothIcon {
              anchors.centerIn: parent
              enabled: btCircle.isActive
              connected: root.controller.bluetoothConnectedCount > 0
              color: btCircle.isActive ? root.onAccentFg : root.fg
            }

            MouseArea {
              id: btToggleMouse
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: root.controller.hasBluetoothAdapter ? Qt.PointingHandCursor : Qt.ArrowCursor
              onClicked: function(mouse) {
                mouse.accepted = true
                if (root.controller.hasBluetoothAdapter) root.controller.toggleBluetooth()
                else root.controller.openView("bluetooth")
              }
            }
          }

          Column {
            Layout.fillWidth: true
            spacing: Style.space(1)

            PlainText {
              width: parent.width
              text: root.strings.t("cc.bluetooth")
              color: root.fg
              font.pixelSize: Style.font.body
              font.bold: true
            }

            PlainText {
              width: parent.width
              text: root.controller.bluetoothSubtitle
              color: root.mutedFg
              font.pixelSize: Style.font.caption
            }
          }

          PlainText {
            text: root.chevronGlyph
            color: root.mutedFg
            font.pixelSize: Style.font.subtitle + 2
          }
        }
      }
    }
  }

  // Sound card
  SquircleRect {
    width: parent.width
    implicitHeight: soundCol.implicitHeight + Style.space(18)
    radius: root.cardRadius
    color: root.cardFill
    borderWidth: 1
    borderColor: root.cardBorder

    Column {
      id: soundCol
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.leftMargin: Style.space(12)
      anchors.rightMargin: Style.space(12)
      spacing: Style.space(8)

      // Sound header + output switcher drill-in
      RowLayout {
        width: parent.width
        spacing: Style.space(6)

        PlainText {
          text: root.strings.t("cc.sound")
          color: root.fg
          font.pixelSize: Style.font.body
          font.bold: true
        }

        Item { Layout.fillWidth: true }

        SquircleRect {
          Layout.maximumWidth: soundCol.width * 0.65
          implicitWidth: outputRow.implicitWidth + Style.space(10)
          implicitHeight: Style.space(22)
          radius: SquircleMath.concentricRadius(root.cardRadius, Style.space(9), Style.space(6))
          color: audioHeaderMouse.containsMouse ? Util.alpha(root.fg, 0.08) : "transparent"

          Behavior on color { ColorAnimation { duration: Style.duration(110) } }

          RowLayout {
            id: outputRow
            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width - Style.space(10))
            spacing: Style.space(4)

            PlainText {
              Layout.fillWidth: true
              text: root.controller.audioSubtitle
              color: root.mutedFg
              font.pixelSize: Style.font.caption
              horizontalAlignment: Text.AlignRight
            }

            PlainText {
              text: root.chevronGlyph
              color: root.mutedFg
              font.pixelSize: Style.font.body + 1
            }
          }

          MouseArea {
            id: audioHeaderMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.controller.openView("audio")
          }
        }
      }

      // Mute button + Output volume slider + percentage
      RowLayout {
        width: parent.width
        spacing: Style.space(8)

        Rectangle {
          Layout.preferredWidth: Style.space(28)
          Layout.preferredHeight: Style.space(28)
          radius: width / 2
          color: muteMouse.containsMouse ? Util.alpha(root.fg, 0.14) : Util.alpha(root.fg, 0.08)
          scale: muteMouse.pressed ? 0.92 : 1.0

          Behavior on color { ColorAnimation { duration: Style.duration(110) } }
          Behavior on scale { NumberAnimation { duration: Style.duration(100); easing.type: Easing.OutCubic } }

          MacAudioIcon {
            anchors.centerIn: parent
            volume: root.controller.hasOutput ? root.controller.outputVolume : 0
            muted: !root.controller.hasOutput || root.controller.outputMuted
            headphones: root.controller.outputIsHeadphones
            color: root.controller.outputMuted ? root.mutedFg : root.fg
          }

          MouseArea {
            id: muteMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: root.controller.hasOutput ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: root.controller.toggleOutputMute()
          }
        }

        PanelSlider {
          Layout.fillWidth: true
          bar: root.controller.bar
          enabled: root.controller.hasOutput
          opacity: root.controller.hasOutput ? 1.0 : 0.45
          value: root.controller.hasOutput ? root.controller.outputVolume : 0
          fillColor: root.controller.outputMuted ? root.mutedFg : Commons.Color.accent
          knobColor: root.fg
          trackColor: Util.alpha(root.fg, 0.16)
          onMoved: function(v) { root.controller.setOutputVolume(v) }
          onReleased: function(v) { root.controller.setOutputVolume(v) }
          onRightClicked: root.controller.toggleOutputMute()
        }

        PlainText {
          Layout.preferredWidth: Style.space(34)
          horizontalAlignment: Text.AlignRight
          text: root.controller.hasOutput
            ? Commons.I18n.formatNumber(Math.round(root.controller.outputVolume * 100)) + "%"
            : "--"
          color: root.mutedFg
          font.pixelSize: Style.font.caption
        }
      }
    }
  }
}
