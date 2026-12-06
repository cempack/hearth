import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Catalog.js" as Catalog
import "Ambiance.js" as Ambiance

Panel {
  id: root
  moduleName: "io.github.cempack.hearth"
  ipcTarget: "io.github.cempack.hearth"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  property var serviceOverride: null
  readonly property var barIdentity: hostWidget || root
  readonly property var service: serviceOverride !== null ? serviceOverride
    : (bar && bar.shell && bar.shell.serviceFor
      ? bar.shell.serviceFor("io.github.cempack.hearth") : null)

  property int selectedIndex: 0
  property bool cursorActive: false

  readonly property color foreground: bar ? bar.foreground : Commons.Color.foreground
  readonly property color dim: Qt.rgba(foreground.r, foreground.g, foreground.b, 0.78)
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family
  readonly property var catalog: service ? service.catalog : Catalog.builtins()
  readonly property var groups: Catalog.groups() // Nature, Travel, Interiors, Noise
  readonly property var presets: Catalog.presets()
  readonly property int columns: 4
  readonly property real tileGap: Style.space(8)
  readonly property var wash: service && service.wash ? service.wash : Ambiance.washFromMix(null, Catalog)
  readonly property color washColor: Qt.rgba(wash.r, wash.g, wash.b, 1)
  readonly property bool mixing: service ? service.mixing === true : false

  function open() {
    setCenterHoverRevealSuppressed(false)
    root.controller.show()
  }

  function openFromHotkey() {
    root.controller.show()
    Qt.callLater(function() {
      if (root.opened) setCenterHoverRevealSuppressed(true)
    })
  }

  function close() {
    setCenterHoverRevealSuppressed(false)
    root.controller.hide()
  }

  function toggle() {
    if (root.opened) root.close()
    else root.open()
  }

  function switchPanel(direction) {
    if (root.bar && typeof root.bar.switchPanelFrom === "function")
      return root.bar.switchPanelFrom(root.barIdentity, direction)
    return false
  }

  function setCenterHoverRevealSuppressed(value) {
    if (root.bar && "centerHoverRevealSuppressed" in root.bar)
      root.bar.centerHoverRevealSuppressed = value
  }

  function clampCursor() {
    var count = catalog.length
    if (count <= 0) {
      selectedIndex = 0
      return
    }
    if (selectedIndex >= count) selectedIndex = count - 1
    if (selectedIndex < 0) selectedIndex = 0
  }

  function moveCursor(dx, dy) {
    cursorActive = true
    var count = catalog.length
    if (count <= 0) return
    var next = selectedIndex
    if (dx !== 0) next += dx
    if (dy !== 0) next += dy * columns
    if (next < 0) next = 0
    if (next >= count) next = count - 1
    selectedIndex = next
  }

  function soundIndex(id) {
    for (var i = 0; i < catalog.length; i++) {
      if (catalog[i].id === id) return i
    }
    return -1
  }

  function soundById(id) {
    for (var i = 0; i < catalog.length; i++) {
      if (catalog[i].id === id) return catalog[i]
    }
    return null
  }

  function activateCursor() {
    if (!service || catalog.length === 0) return
    clampCursor()
    var sound = catalog[selectedIndex]
    if (sound) service.toggleSound(sound.id)
  }

  function tileTint(id) {
    if (service && service.soundTint) return service.soundTint(id)
    var tint = Ambiance.tintForSound(id, Catalog)
    return Qt.rgba(tint.r, tint.g, tint.b, 1)
  }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.barIdentity
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    padding: 0
    contentWidth: panel.fittedContentWidth(Style.space(420))
    contentHeight: panel.fittedContentHeight(contentColumn.implicitHeight + Style.spacing.popupPadding * 2, Style.space(640))

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent

      onMoveRequested: function(dx, dy) {
        if (!root.cursorActive) { root.cursorActive = true; return }
        root.moveCursor(dx, dy)
      }
      onActivateRequested: if (root.cursorActive) root.activateCursor()
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }
      onTextKey: function(t) {
        if (t === "p" || t === "P") {
          if (root.service) root.service.togglePlay()
        } else if (t === " ") {
          root.activateCursor()
        } else if ((t === "+" || t === "=" || t === "-") && root.service && root.cursorActive && root.catalog.length > 0) {
          root.clampCursor()
          var sound = root.catalog[root.selectedIndex]
          if (sound) {
            var cur = root.service.soundVolume(sound.id)
            var next = Math.max(0, Math.min(1, cur + (t === "-" ? -0.05 : 0.05)))
            root.service.setVolume(sound.id, next)
          }
        } else if ((t === "[" || t === "]") && root.service) {
          var nextMaster = Math.max(0, Math.min(1, root.service.masterVolume + (t === "[" ? -0.05 : 0.05)))
          root.service.setMasterVolume(nextMaster)
        }
      }

      AmbianceWash {
        anchors.fill: parent
        wash: root.wash
        motion: root.opened
      }

      Flickable {
        id: panelFlick
        anchors.fill: parent
        anchors.margins: Style.spacing.popupPadding
        contentWidth: width
        contentHeight: contentColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height

        Column {
          id: contentColumn
          width: panelFlick.width
          spacing: Style.space(16)

          PanelHero {
            width: parent.width
            title: "Hearth"
            meta: service ? service.sceneName : "Quiet"
            detail: ""
            foreground: root.foreground
            fontFamily: root.fontFamily
            iconComponent: Component {
              HearthIcon {
                iconSize: Style.font.heading
                fontSize: Style.font.title
                fontFamily: root.fontFamily
                color: root.foreground
                washColor: root.washColor
                mixing: root.mixing
              }
            }
            trailingControl: Component {
              PlayPauseButton {
                playing: service ? service.playing === true : false
                foreground: root.foreground
                fontFamily: root.fontFamily
                onClicked: if (root.service) root.service.togglePlay()
              }
            }
          }

          Text {
            visible: service && service.mpvAvailable === false
            width: parent.width
            wrapMode: Text.WordWrap
            text: "Install mpv to hear the mix. Sounds stay in the panel until it is available."
            textFormat: Text.PlainText
            color: root.dim
            font.family: root.fontFamily
            font.pixelSize: Style.font.body
          }

          Column {
            width: parent.width
            spacing: Style.space(6)

            Item {
              width: parent.width
              implicitHeight: Math.max(masterHeader.implicitHeight, masterPercent.implicitHeight)

              Text {
                id: masterHeader
                text: "MASTER"
                textFormat: Text.PlainText
                color: root.dim
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
                font.bold: true
                font.letterSpacing: 1.2
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
              }

              Text {
                id: masterPercent
                text: Math.round((masterSlider.dragging ? masterSlider.liveValue : (service ? service.masterVolume : 1)) * 100) + "%"
                textFormat: Text.PlainText
                color: root.dim
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
                font.bold: true
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
              }
            }

            PanelSlider {
              id: masterSlider
              bar: root.bar
              width: parent.width
              minimum: 0
              maximum: 1
              step: 0.05
              value: service ? service.masterVolume : 1
              onMoved: function(v) { if (root.service) root.service.setMasterVolume(v) }
            }
          }

          Column {
            width: parent.width
            spacing: Style.space(10)

            Text {
              text: "PRESETS"
              textFormat: Text.PlainText
              color: root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
              font.bold: true
              font.letterSpacing: 1.2
            }

            Flow {
              width: parent.width
              spacing: Style.space(8)

              Repeater {
                model: root.presets
                Button {
                  required property var modelData
                  text: modelData.label
                  fontSize: Style.font.caption
                  horizontalPadding: Style.spacing.sm
                  verticalPadding: Style.spacing.controlPaddingY
                  bordered: true
                  selected: service && service.mix && service.mix.lastPreset === modelData.id && service.playing
                  foreground: root.foreground
                  accent: Commons.Color.accent
                  fontFamily: root.fontFamily
                  onClicked: if (root.service) root.service.applyPreset(modelData.id)
                }
              }
            }
          }

          Repeater {
            model: root.groups

            Column {
              required property var modelData
              width: contentColumn.width
              spacing: Style.space(10)

              Text {
                text: modelData.label.toUpperCase()
                textFormat: Text.PlainText
                color: root.dim
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
                font.bold: true
                font.letterSpacing: 1.2
              }

              Grid {
                width: parent.width
                columns: Catalog.groupColumns(modelData.soundIds.length)
                columnSpacing: root.tileGap
                rowSpacing: Style.space(14)
                horizontalItemAlignment: Grid.AlignHCenter
                verticalItemAlignment: Grid.AlignTop

                Repeater {
                  model: modelData.soundIds
                  SoundTile {
                    required property var modelData
                    readonly property var sound: root.soundById(modelData)
                    readonly property int catalogIndex: root.soundIndex(modelData)
                    readonly property int visualColumns: parent.columns
                    tileWidth: Math.max(Style.space(64), Math.floor((parent.width - (visualColumns - 1) * parent.columnSpacing) / visualColumns))
                    glyph: sound ? sound.glyph : ""
                    label: sound ? sound.label : ""
                    lit: service ? service.isSoundOn(modelData) : false
                    playing: service ? service.playing === true : false
                    active: root.opened
                    volume: service ? service.soundVolume(modelData) : 0.5
                    hasCursor: root.cursorActive && root.selectedIndex === catalogIndex
                    foreground: root.foreground
                    accent: Commons.Color.accent
                    tint: root.tileTint(modelData)
                    fontFamily: root.fontFamily
                    onToggled: {
                      root.selectedIndex = catalogIndex
                      root.cursorActive = true
                      if (root.service) root.service.toggleSound(modelData)
                    }
                    onVolumeAdjusted: function(value) {
                      root.selectedIndex = catalogIndex
                      root.cursorActive = true
                      if (root.service) root.service.setVolume(modelData, value)
                    }
                  }
                }
              }
            }
          }

          Item {
            width: 1
            height: Style.space(4)
          }
        }
      }
    }
  }
}
