import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Tactile ambient sound pad: click toggles, drag vertically or scroll to mix.
// Lit tiles fill subtly from the bottom in that sound's colour with a crisp level bar.
Item {
  id: root

  property string glyph: ""
  property string label: ""
  property bool lit: false
  property bool playing: false
  property bool active: true
  property bool hasCursor: false
  property real volume: 0.5
  property real tileWidth: Style.space(86)
  property real tileHeight: Style.space(66)
  property color foreground: Commons.Color.foreground
  property color accent: Commons.Color.accent
  property color tint: accent
  property string fontFamily: Style.font.family

  signal toggled()
  signal volumeAdjusted(real volume)

  readonly property real level: root.lit ? Math.max(0, Math.min(1, root.volume)) : 0
  readonly property bool hot: tileMouse.containsMouse || root.hasCursor
  readonly property color restingFill: Qt.rgba(foreground.r, foreground.g, foreground.b, hot ? 0.08 : 0.04)
  readonly property color litBorder: Qt.rgba(tint.r, tint.g, tint.b, playing ? 0.55 : 0.32)
  readonly property color idleBorder: Qt.rgba(foreground.r, foreground.g, foreground.b, hasCursor ? 0.48 : (hot ? 0.22 : 0.10))
  readonly property color labelColor: root.lit ? foreground : Qt.rgba(foreground.r, foreground.g, foreground.b, hot ? 0.90 : 0.72)

  width: tileWidth
  height: tileHeight
  implicitWidth: tileWidth
  implicitHeight: tileHeight

  property real bloomPulse: 1

  SequentialAnimation on bloomPulse {
    running: root.lit && root.playing && root.active && Style.duration(1800) > 0
    loops: Animation.Infinite
    NumberAnimation { to: 1.12; duration: Style.duration(1800); easing.type: Easing.InOutSine }
    NumberAnimation { to: 0.88; duration: Style.duration(2200); easing.type: Easing.InOutSine }
  }

  onLitChanged: if (!lit) bloomPulse = 1
  onPlayingChanged: if (!playing) bloomPulse = 1
  onActiveChanged: if (!active) bloomPulse = 1

  Rectangle {
    id: pad
    anchors.fill: parent
    radius: Style.cornerRadius
    color: root.restingFill
    border.width: Math.max(1, Style.spacing.hairline)
    border.color: root.hasCursor
      ? Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.58)
      : (root.lit ? root.litBorder : root.idleBorder)
    clip: true

    Behavior on color {
      ColorAnimation { duration: Style.duration(120); easing.type: Easing.OutCubic }
    }
    Behavior on border.color {
      ColorAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic }
    }

    // Soft tinted wash scaled to the voice's volume, matching the card's corners cleanly.
    Rectangle {
      anchors.fill: parent
      radius: pad.radius
      color: root.tint
      opacity: root.lit ? (((root.playing ? 0.08 + root.level * 0.18 : 0.05 + root.level * 0.08)) * root.bloomPulse) : 0
      visible: opacity > 0.005

      Behavior on opacity {
        NumberAnimation { duration: Style.duration(220); easing.type: Easing.OutCubic }
      }
    }

    // Subtle volume readout in the top-right corner when lit or dragging.
    Text {
      anchors.top: parent.top
      anchors.right: parent.right
      anchors.topMargin: Style.space(5)
      anchors.rightMargin: Style.space(6)
      visible: root.lit || tileMouse.dragging
      text: Math.round(root.volume * 100) + "%"
      textFormat: Text.PlainText
      color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.68)
      font.family: root.fontFamily
      font.pixelSize: Math.max(9, Style.font.caption - 1)
    }

    // Centered glyph + label.
    Column {
      anchors.centerIn: parent
      anchors.verticalCenterOffset: root.lit ? -Style.space(3) : 0
      width: parent.width - Style.space(10)
      spacing: Style.space(3)

      OpticalGlyph {
        anchors.horizontalCenter: parent.horizontalCenter
        width: Style.space(22)
        height: Style.space(22)
        text: root.glyph
        fontFamily: root.fontFamily
        fontSize: Style.font.heading + 2
        color: root.lit ? Util.mix(root.foreground, root.tint, 0.30) : root.labelColor
      }

      Text {
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        text: root.label
        textFormat: Text.PlainText
        color: root.labelColor
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
        elide: Text.ElideRight
        wrapMode: Text.NoWrap
      }
    }

    // Inset pill-ended level bar along the bottom inside the rounded card.
    Item {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      anchors.leftMargin: Style.space(8)
      anchors.rightMargin: Style.space(8)
      anchors.bottomMargin: Style.space(6)
      height: Math.max(2, Style.space(2))
      visible: root.lit

      Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.14)
      }

      Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: parent.width * root.level
        radius: height / 2
        color: Util.mix(root.foreground, root.tint, 0.55)
        opacity: root.playing ? 0.95 : 0.48

        Behavior on width {
          enabled: !tileMouse.dragging
          NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic }
        }
        Behavior on opacity {
          NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic }
        }
      }
    }
  }

  MouseArea {
    id: tileMouse
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton
    cursorShape: dragging ? Qt.SizeVerCursor : Qt.PointingHandCursor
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
    onReleased: dragging = false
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
