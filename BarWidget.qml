import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "io.github.cempack.hearth"

  readonly property var service: bar && bar.shell && bar.shell.serviceFor
    ? bar.shell.serviceFor("io.github.cempack.hearth") : null
  readonly property bool mixing: service ? service.mixing === true : false
  readonly property bool opened: panelLoader.item ? panelLoader.item.opened === true : false
  readonly property bool popoutSwitchClosing: panelLoader.item ? panelLoader.item.popoutSwitchClosing === true : false
  readonly property var windowScreen: QsWindow.window ? QsWindow.window.screen : null
  readonly property string screenName: windowScreen ? String(windowScreen.name || "") : ""
  readonly property var wash: service && service.wash ? service.wash : null
  readonly property color washColor: wash
    ? Qt.rgba(wash.r, wash.g, wash.b, 1)
    : Commons.Color.accent

  function injectPanel() {
    var target = panelLoader.item
    if (!target) return
    if ("bar" in target) target.bar = root.bar
    if ("settings" in target) target.settings = root.settings
    if ("anchorItem" in target) target.anchorItem = button
    if ("hostWidget" in target) target.hostWidget = root
  }

  function open() {
    if (panelLoader.item && panelLoader.item.openFromHotkey) panelLoader.item.openFromHotkey()
    else if (panelLoader.item) panelLoader.item.open()
  }

  function close() {
    if (panelLoader.item) panelLoader.item.close()
  }

  function togglePanel() {
    if (panelLoader.item) panelLoader.item.toggle()
  }

  function closeForPopoutSwitch() {
    if (panelLoader.item) panelLoader.item.closeForPopoutSwitch()
  }

  function play() {
    if (service && service.setPlaying) service.setPlaying(true)
  }

  function pause() {
    if (service && service.setPlaying) service.setPlaying(false)
  }

  function togglePlay() {
    if (service && service.togglePlay) service.togglePlay()
  }

  // A top or bottom bar gives the widget one icon slot of width and the bar's
  // thickness of height; a left or right bar (root.vertical) swaps the two.
  implicitWidth: root.vertical ? Math.max(button.implicitWidth, root.barSize) : button.implicitWidth
  implicitHeight: root.vertical ? button.implicitHeight : Math.max(button.implicitHeight, root.barSize)

  onBarChanged: injectPanel()
  onSettingsChanged: injectPanel()

  Loader {
    id: panelLoader
    active: true
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: {
      root.injectPanel()
      Qt.callLater(root.injectPanel)
    }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: ""
    active: root.mixing
    activeColor: root.washColor
    useActiveColor: false
    tooltipText: service ? ("Hearth — " + service.sceneName) : "Hearth"
    iconComponent: Component {
      HearthIcon {
        iconSize: parent ? parent.width : Style.bar.iconCanvas
        fontSize: Style.bar.iconFont
        fontFamily: button.fontFamily
        color: button.foreground
        washColor: root.washColor
        mixing: root.mixing
      }
    }

    onPressed: function(buttonCode) {
      if (buttonCode === Qt.MiddleButton) root.togglePlay()
      else root.togglePanel()
    }
  }
}
