import QtQuick
import QtQuick.Shapes
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Item {
  id: root

  property string glyph: ""
  property string label: ""
  property bool lit: false
  property bool playing: false
  property bool active: true
  property bool hasCursor: false
  property real volume: 0.5
  property real tileWidth: Style.space(80)
  property color foreground: Commons.Color.foreground
  property color accent: Commons.Color.accent
  property color tint: accent
  property string fontFamily: Style.font.family

  signal toggled()
  signal volumeAdjusted(real volume)

  readonly property real idleAlpha: tileMouse.containsMouse || root.hasCursor ? 0.96 : 0.88
  readonly property color idle: Qt.rgba(foreground.r, foreground.g, foreground.b, idleAlpha)
  readonly property color mark: lit ? foreground : idle
  readonly property real emberSize: Math.min(Style.space(48), Math.max(Style.space(40), tileWidth - Style.space(20)))
  readonly property real ringWidth: Math.max(2, Style.normalBorderWidth + 1)
  readonly property real ringRadius: emberSize / 2 - ringWidth / 2 - 1
  readonly property real ringSweep: root.lit ? Math.max(0, Math.min(360, root.volume * 360)) : 0
  readonly property real bloom: root.lit ? (root.playing ? 0.16 + root.volume * 0.18 : 0.1) : 0
  readonly property real trackAlpha: root.lit ? 0.42 : (tileMouse.containsMouse || root.hasCursor ? 0.46 : 0.4)

  width: tileWidth
  implicitWidth: tileWidth
  implicitHeight: tileColumn.implicitHeight

  property real bloomPulse: 1

  SequentialAnimation on bloomPulse {
    running: root.lit && root.playing && root.active && Style.duration(1800) > 0
    loops: Animation.Infinite
    NumberAnimation { to: 1.08; duration: Style.duration(1800); easing.type: Easing.InOutSine }
    NumberAnimation { to: 0.94; duration: Style.duration(2200); easing.type: Easing.InOutSine }
  }

  onLitChanged: if (!lit) bloomPulse = 1
  onPlayingChanged: if (!playing) bloomPulse = 1
  onActiveChanged: if (!active) bloomPulse = 1

  Column {
    id: tileColumn
    width: parent.width
    spacing: Style.space(8)

    Item {
      id: ember
      width: root.emberSize
      height: root.emberSize
      anchors.horizontalCenter: parent.horizontalCenter

      Rectangle {
        anchors.centerIn: parent
        width: root.ringRadius * 1.6
        height: width
        radius: width / 2
        color: root.tint
        opacity: root.bloom * root.bloomPulse
        visible: opacity > 0.02

        Behavior on opacity {
          NumberAnimation { duration: Style.duration(280); easing.type: Easing.OutCubic }
        }
        Behavior on color {
          ColorAnimation { duration: Style.duration(420); easing.type: Easing.InOutSine }
        }
      }

      Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        antialiasing: true

        ShapePath {
          strokeWidth: root.ringWidth
          strokeColor: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, root.trackAlpha)
          fillColor: "transparent"
          capStyle: ShapePath.FlatCap

          PathAngleArc {
            centerX: ember.width / 2
            centerY: ember.height / 2
            radiusX: root.ringRadius
            radiusY: root.ringRadius
            startAngle: 0
            sweepAngle: 360
          }
        }

        ShapePath {
          strokeWidth: root.ringWidth
          strokeColor: root.lit ? root.foreground : "transparent"
          fillColor: "transparent"
          capStyle: ShapePath.FlatCap

          PathAngleArc {
            centerX: ember.width / 2
            centerY: ember.height / 2
            radiusX: root.ringRadius
            radiusY: root.ringRadius
            startAngle: -90
            sweepAngle: root.ringSweep
          }
        }
      }

      OpticalGlyph {
        anchors.fill: parent
        text: root.glyph
        fontFamily: root.fontFamily
        fontSize: Style.font.heading
        color: root.mark
      }

      Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: root.hasCursor ? root.ringWidth : 0
        border.color: root.accent
      }
    }

    Text {
      width: parent.width
      horizontalAlignment: Text.AlignHCenter
      text: root.label
      textFormat: Text.PlainText
      color: root.mark
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
      font.bold: true
      elide: Text.ElideRight
      wrapMode: Text.NoWrap
    }
  }

  MouseArea {
    id: tileMouse
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton
    property real dragStartY: 0
    property real dragStartVolume: 0
    property bool dragging: false

    onPressed: function(mouse) {
      dragStartY = mouse.y
      dragStartVolume = root.volume
      dragging = false
    }
    onPositionChanged: function(mouse) {
      if (!(mouse.buttons & Qt.LeftButton)) return
      var dy = dragStartY - mouse.y
      if (!dragging && Math.abs(dy) < 4) return
      dragging = true
      root.volumeAdjusted(Math.max(0, Math.min(1, dragStartVolume + dy / 90)))
    }
    onClicked: function() {
      if (!dragging) root.toggled()
    }
    onWheel: function(wheel) {
      var delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05
      root.volumeAdjusted(Math.max(0, Math.min(1, root.volume + delta)))
      wheel.accepted = true
    }
  }
}
