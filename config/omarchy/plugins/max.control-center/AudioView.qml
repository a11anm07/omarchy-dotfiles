import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "SquircleMath.js" as SquircleMath

// Sound drill-down sub-view: back navigation, output volume slider,
// primitives-only Output & Input device pickers, and microphone mute/volume.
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

  spacing: Style.space(8)

  // Header: Back + Sound title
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
      text: root.strings.t("cc.sound")
      color: root.fg
      font.pixelSize: Style.font.subtitle
      font.bold: true
    }
  }

  // Output volume bar
  SquircleRect {
    width: parent.width
    height: Style.space(42)
    radius: root.rowRadius
    color: root.cardFill
    borderWidth: 1
    borderColor: root.cardBorder

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: Style.space(10)
      anchors.rightMargin: Style.space(10)
      spacing: Style.space(8)

      Rectangle {
        Layout.preferredWidth: Style.space(26)
        Layout.preferredHeight: Style.space(26)
        radius: width / 2
        color: outMuteMouse.containsMouse ? Util.alpha(root.fg, 0.14) : Util.alpha(root.fg, 0.08)

        MacAudioIcon {
          anchors.centerIn: parent
          volume: root.controller.hasOutput ? root.controller.outputVolume : 0
          muted: !root.controller.hasOutput || root.controller.outputMuted
          headphones: root.controller.outputIsHeadphones
          color: root.controller.outputMuted ? root.mutedFg : root.fg
        }

        MouseArea {
          id: outMuteMouse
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

  // Output & Input device lists
  Flickable {
    id: audioFlick
    width: parent.width
    height: Math.min(devicesCol.implicitHeight, Style.space(240))
    contentWidth: width
    contentHeight: devicesCol.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    WheelScroll {
      flickable: audioFlick
      stepHeight: Style.space(40)
    }

    Column {
      id: devicesCol
      width: audioFlick.width
      spacing: Style.space(4)

      PanelSectionHeader {
        width: parent.width
        text: root.strings.t("cc.audio.outputs")
        foreground: root.fg
        topPadding: Style.space(2)
      }

      PlainText {
        visible: root.controller.displayAudioSinks.length === 0
        width: parent.width
        text: root.strings.t("cc.audio.noDevices")
        color: root.mutedFg
        font.pixelSize: Style.font.caption
        leftPadding: Style.space(6)
      }

      Repeater {
        model: root.controller.displayAudioSinks

        delegate: SquircleRect {
          id: sinkRow
          required property var modelData
          readonly property var info: root.controller.sinkRowInfo(modelData)

          width: devicesCol.width
          height: Style.space(34)
          radius: root.rowRadius
          color: info.selected
            ? Util.alpha(Commons.Color.accent, 0.14)
            : (sinkMouse.containsMouse ? Util.alpha(root.fg, 0.08) : root.cardFill)
          borderWidth: 1
          borderColor: info.selected ? Util.alpha(Commons.Color.accent, 0.35) : root.cardBorder

          MouseArea {
            id: sinkMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.controller.selectOutputRow(sinkRow.modelData)
          }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Style.space(10)
            anchors.rightMargin: Style.space(10)
            spacing: Style.space(8)

            PlainText {
              text: sinkRow.info.glyph
              color: sinkRow.info.selected ? Commons.Color.accent : root.mutedFg
              font.pixelSize: Style.font.body
            }

            PlainText {
              Layout.fillWidth: true
              text: sinkRow.info.label
              color: root.fg
              font.pixelSize: Style.font.body
              font.bold: sinkRow.info.selected
            }

            PlainText {
              visible: sinkRow.info.selected
              text: "\u2713"
              color: Commons.Color.accent
              font.pixelSize: Style.font.body
              font.bold: true
            }
          }
        }
      }

      PanelSectionHeader {
        width: parent.width
        text: root.strings.t("cc.audio.inputs")
        foreground: root.fg
        topPadding: Style.space(8)
      }

      PlainText {
        visible: root.controller.displayAudioSources.length === 0
        width: parent.width
        text: root.strings.t("cc.audio.noDevices")
        color: root.mutedFg
        font.pixelSize: Style.font.caption
        leftPadding: Style.space(6)
      }

      Repeater {
        model: root.controller.displayAudioSources

        delegate: SquircleRect {
          id: sourceRow
          required property var modelData
          readonly property var info: root.controller.sourceRowInfo(modelData)

          width: devicesCol.width
          height: Style.space(34)
          radius: root.rowRadius
          color: info.selected
            ? Util.alpha(Commons.Color.accent, 0.14)
            : (sourceMouse.containsMouse ? Util.alpha(root.fg, 0.08) : root.cardFill)
          borderWidth: 1
          borderColor: info.selected ? Util.alpha(Commons.Color.accent, 0.35) : root.cardBorder

          MouseArea {
            id: sourceMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.controller.selectInputRow(sourceRow.modelData)
          }

          RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Style.space(10)
            anchors.rightMargin: Style.space(10)
            spacing: Style.space(8)

            PlainText {
              text: sourceRow.info.glyph
              color: sourceRow.info.selected ? Commons.Color.accent : root.mutedFg
              font.pixelSize: Style.font.body
            }

            PlainText {
              Layout.fillWidth: true
              text: sourceRow.info.label
              color: root.fg
              font.pixelSize: Style.font.body
              font.bold: sourceRow.info.selected
            }

            PlainText {
              visible: sourceRow.info.selected
              text: "\u2713"
              color: Commons.Color.accent
              font.pixelSize: Style.font.body
              font.bold: true
            }
          }
        }
      }
    }
  }

  // Microphone mute & volume bar
  SquircleRect {
    visible: root.controller.hasInput
    width: parent.width
    height: Style.space(42)
    radius: root.rowRadius
    color: root.cardFill
    borderWidth: 1
    borderColor: root.cardBorder

    RowLayout {
      anchors.fill: parent
      anchors.leftMargin: Style.space(10)
      anchors.rightMargin: Style.space(10)
      spacing: Style.space(8)

      Rectangle {
        Layout.preferredWidth: Style.space(26)
        Layout.preferredHeight: Style.space(26)
        radius: width / 2
        color: micMuteMouse.containsMouse ? Util.alpha(root.fg, 0.14) : Util.alpha(root.fg, 0.08)

        PlainText {
          anchors.centerIn: parent
          text: root.controller.inputMuted ? "\u{F036D}" : "\u{F036C}"
          color: root.controller.inputMuted ? Commons.Color.urgent : root.fg
          font.pixelSize: Style.font.body
        }

        MouseArea {
          id: micMuteMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: root.controller.toggleInputMute()
        }
      }

      PanelSlider {
        Layout.fillWidth: true
        bar: root.controller.bar
        value: root.controller.inputVolume
        fillColor: root.controller.inputMuted ? root.mutedFg : Commons.Color.accent
        knobColor: root.fg
        trackColor: Util.alpha(root.fg, 0.16)
        onMoved: function(v) { root.controller.setInputVolume(v) }
        onReleased: function(v) { root.controller.setInputVolume(v) }
        onRightClicked: root.controller.toggleInputMute()
      }

      PlainText {
        Layout.preferredWidth: Style.space(34)
        horizontalAlignment: Text.AlignRight
        text: Commons.I18n.formatNumber(Math.round(root.controller.inputVolume * 100)) + "%"
        color: root.mutedFg
        font.pixelSize: Style.font.caption
      }
    }
  }
}
