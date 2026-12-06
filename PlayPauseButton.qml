import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BorderSurface {
  id: root

  property bool playing: false
  property color foreground: Commons.Color.foreground
  property string fontFamily: Style.font.family

  signal clicked()

  implicitWidth: Style.space(32)
  implicitHeight: Style.space(32)
  width: implicitWidth
  height: implicitHeight
  radius: Style.cornerRadius

  readonly property bool hot: mouse.containsMouse
  color: hot ? Style.hoverFillFor(root.foreground, Commons.Color.accent) : "transparent"
  borderSpec: Border.controlSpec(root.hot ? "hover-cursor" : "normal", root.foreground, Commons.Color.accent)

  OpticalGlyph {
    anchors.fill: parent
    text: root.playing ? "󰏤" : "󰐊"
    fontFamily: root.fontFamily
    fontSize: Style.font.icon
    color: root.foreground
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: root.clicked()
  }

  PanelToolTip {
    visible: mouse.containsMouse
    text: root.playing ? "Pause mix" : "Play mix"
    fontFamily: root.fontFamily
  }
}
