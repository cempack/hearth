import QtQuick
import qs.Commons
import qs.Ui

Item {
  id: root

  property real iconSize: Style.font.icon
  property real fontSize: iconSize
  property color color: Color.foreground
  property color washColor: Color.accent
  property bool mixing: false
  property string fontFamily: Style.font.family
  property string glyph: "󰈸"

  width: iconSize
  height: iconSize
  implicitWidth: iconSize
  implicitHeight: iconSize

  property real glowPulse: 0.28

  Rectangle {
    anchors.centerIn: parent
    width: Math.max(2, root.fontSize * 0.92)
    height: width
    radius: width / 2
    color: root.washColor
    opacity: root.mixing ? root.glowPulse : 0
    visible: opacity > 0.01

    Behavior on opacity {
      NumberAnimation { duration: 280; easing.type: Easing.OutCubic }
    }
    Behavior on color {
      ColorAnimation { duration: 500; easing.type: Easing.InOutSine }
    }
  }

  SequentialAnimation on glowPulse {
    running: root.mixing
    loops: Animation.Infinite
    NumberAnimation { to: 0.14; duration: 1800; easing.type: Easing.InOutSine }
    NumberAnimation { to: 0.28; duration: 2200; easing.type: Easing.InOutSine }
  }

  onMixingChanged: if (!root.mixing) root.glowPulse = 0.28

  OpticalGlyph {
    anchors.fill: parent
    text: root.glyph
    fontFamily: root.fontFamily
    fontSize: root.fontSize
    color: root.color
  }
}
