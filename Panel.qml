import QtQuick
import QtQuick.Layouts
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
  readonly property color dim: Qt.rgba(foreground.r, foreground.g, foreground.b, 0.62)
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family
  readonly property var catalog: service ? service.catalog : Catalog.builtins()
  readonly property var groups: Catalog.groups() // Nature, Travel, Interiors, Noise
  readonly property var presets: Catalog.presets()
  readonly property int columns: 4
  readonly property real tileGap: Style.space(6)
  readonly property var wash: service && service.wash ? service.wash : Ambiance.washFromMix(null, Catalog)
  readonly property color washColor: Qt.rgba(wash.r, wash.g, wash.b, 1)
  readonly property bool mixing: service ? service.mixing === true : false
  readonly property int activeCount: {
    if (!service) return 0
    if (service.activeCount !== undefined) return Number(service.activeCount) || 0
    var n = 0
    for (var i = 0; i < catalog.length; i++) if (service.isSoundOn(catalog[i].id)) n += 1
    return n
  }
  readonly property string heroMeta: {
    if (!service) return "Quiet"
    var name = String(service.sceneName || "Quiet")
    if (activeCount <= 0) return "Quiet"
    return name + " · " + activeCount + (activeCount === 1 ? " sound" : " sounds")
  }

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

  function masterGlyph(v) {
    if (v <= 0.001) return "󰝟"
    if (v < 0.45) return "󰖀"
    return "󰕾"
  }

  function groupById(id) {
    for (var i = 0; i < groups.length; i++) if (groups[i].id === id) return groups[i]
    return { id: id, label: "", soundIds: [] }
  }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.barIdentity
    bar: root.bar
    open: root.opened
    focusTarget: keyCatcher
    padding: 0
    contentWidth: panel.fittedContentWidth(Style.space(396))
    contentHeight: panel.fittedContentHeight(contentColumn.implicitHeight + Style.spacing.popupPadding * 2, Style.space(660))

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
        } else if ((t === "x" || t === "X") && root.service && root.service.clearMix) {
          root.service.clearMix()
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

        readonly property real cellWidth: Math.max(Style.space(64), Math.floor((width - (root.columns - 1) * root.tileGap) / root.columns))

        Column {
          id: contentColumn
          width: panelFlick.width
          spacing: Style.space(12)

          // ── Header ──────────────────────────────────────────────────────────
          PanelHero {
            width: parent.width
            title: "Hearth"
            meta: root.heroMeta
            detail: ""
            foreground: root.foreground
            fontFamily: root.fontFamily
            iconComponent: Component {
              HearthIcon {
                iconSize: Style.font.display
                fontSize: Style.font.display
                fontFamily: root.fontFamily
                color: root.foreground
                washColor: root.washColor
                mixing: root.mixing
              }
            }
            trailingControl: Component {
              Row {
                spacing: Style.space(6)

                PanelActionButton {
                  anchors.verticalCenter: parent.verticalCenter
                  visible: root.activeCount > 0 && root.service && typeof root.service.clearMix === "function"
                  iconText: "󰅖"
                  tooltipText: "Clear mix (x)"
                  foreground: root.dim
                  hoverColor: root.foreground
                  fontFamily: root.fontFamily
                  onClicked: if (root.service && root.service.clearMix) root.service.clearMix()
                }

                PlayPauseButton {
                  anchors.verticalCenter: parent.verticalCenter
                  playing: service ? service.playing === true : false
                  foreground: root.foreground
                  fontFamily: root.fontFamily
                  onClicked: if (root.service) root.service.togglePlay()
                }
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
            font.pixelSize: Style.font.caption
          }

          // ── Master volume ───────────────────────────────────────────────────
          RowLayout {
            width: parent.width
            spacing: Style.space(8)

            Text {
              readonly property real val: masterSlider.dragging ? masterSlider.liveValue : (service ? service.masterVolume : 1)
              text: root.masterGlyph(val)
              textFormat: Text.PlainText
              color: root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.body
            }

            PanelSlider {
              id: masterSlider
              Layout.fillWidth: true
              bar: root.bar
              minimum: 0
              maximum: 1
              step: 0.05
              value: service ? service.masterVolume : 1
              onMoved: function(v) { if (root.service) root.service.setMasterVolume(v) }
            }

            Text {
              id: masterPercent
              Layout.minimumWidth: Style.space(32)
              horizontalAlignment: Text.AlignRight
              text: Math.round((masterSlider.dragging ? masterSlider.liveValue : (service ? service.masterVolume : 1)) * 100) + "%"
              textFormat: Text.PlainText
              color: root.dim
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
          }

          // ── Presets: balanced 4×2 grid aligned with the 4 sound columns ─────
          Grid {
            width: parent.width
            columns: root.columns
            columnSpacing: root.tileGap
            rowSpacing: root.tileGap

            Repeater {
              model: root.presets
              Button {
                required property var modelData
                readonly property bool isCurrent: !!(service && service.mix && service.mix.lastPreset === modelData.id && service.playing)
                width: panelFlick.cellWidth
                text: modelData.label
                fontSize: Style.font.caption
                horizontalPadding: Style.space(4)
                verticalPadding: Style.space(5)
                bordered: isCurrent
                selected: isCurrent
                background: isCurrent ? "transparent" : Qt.rgba(root.foreground.r, root.foreground.g, root.foreground.b, 0.04)
                foreground: root.foreground
                accent: Commons.Color.accent
                fontFamily: root.fontFamily
                onClicked: if (root.service) root.service.applyPreset(modelData.id)
              }
            }
          }

          // ── Nature (7) & Travel (3) on the same 4-column grid ───────────────
          SoundGroupBlock {
            width: parent.width
            group: root.groupById("nature")
            cellWidth: panelFlick.cellWidth
          }

          SoundGroupBlock {
            width: parent.width
            group: root.groupById("travel")
            cellWidth: panelFlick.cellWidth
          }

          // ── Interiors (2) + Noise (2) side by side on the 4-column grid ─────
          Row {
            width: parent.width
            spacing: root.tileGap

            SoundGroupBlock {
              width: panelFlick.cellWidth * 2 + root.tileGap
              group: root.groupById("interiors")
              groupCols: 2
              cellWidth: panelFlick.cellWidth
            }

            SoundGroupBlock {
              width: panelFlick.cellWidth * 2 + root.tileGap
              group: root.groupById("noise")
              groupCols: 2
              cellWidth: panelFlick.cellWidth
            }
          }

          // ── Quiet footer hints ──────────────────────────────────────────────
          PanelSeparator {
            width: parent.width
            foreground: root.foreground
            strength: 0.08
          }

          Row {
            width: parent.width
            spacing: Style.space(10)

            Repeater {
              model: [["␣", "toggle"], ["±", "volume"], ["[ ]", "master"], ["p", service && service.playing ? "pause" : "play"]]
              Row {
                required property var modelData
                spacing: Style.space(4)
                Text {
                  text: modelData[0]
                  textFormat: Text.PlainText
                  color: root.foreground
                  opacity: 0.85
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                  font.bold: true
                }
                Text {
                  text: modelData[1]
                  textFormat: Text.PlainText
                  color: root.dim
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                }
              }
            }
          }
        }
      }
    }
  }

  component SoundGroupBlock: Column {
    id: groupBlock
    property var group: ({ label: "", soundIds: [] })
    property int groupCols: root.columns
    property real cellWidth: Style.space(86)
    spacing: Style.space(6)

    PanelSectionHeader {
      width: parent.width
      text: String(groupBlock.group.label || "")
      foreground: root.foreground
      fontFamily: root.fontFamily
    }

    Grid {
      width: parent.width
      columns: groupBlock.groupCols
      columnSpacing: root.tileGap
      rowSpacing: root.tileGap

      Repeater {
        model: groupBlock.group.soundIds || []
        SoundTile {
          required property var modelData
          readonly property var sound: root.soundById(modelData)
          readonly property int catalogIndex: root.soundIndex(modelData)
          tileWidth: groupBlock.cellWidth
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
