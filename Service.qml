import QtQuick
import Quickshell
import Quickshell.Io
import "Catalog.js" as Catalog
import "Mix.js" as Mix
import "Mpv.js" as Mpv
import "Ambiance.js" as Ambiance

Item {
  id: root

  property var shell: null
  property var manifest: null
  property var settings: ({})

  property var mix: Mix.emptyMix()
  property var playerIds: []
  property bool mpvAvailable: false
  property bool applyingFile: false
  property bool mixReloadPending: false
  property string lastError: ""

  readonly property string home: Quickshell.env("HOME") || ""
  readonly property string pluginDir: pluginDirFromUrl(Qt.resolvedUrl("."))
  readonly property string stateDir: home + "/.local/state/omarchy/hearth"
  readonly property string statePath: stateDir + "/mix.json"
  readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
  readonly property string ipcScript: pluginDir + "/hearth-ipc.py"
  readonly property var catalog: Catalog.builtins()
  readonly property bool playing: mix && mix.playing === true
  readonly property int activeCount: Mix.activeSoundIds(mix).length
  readonly property string sceneName: sceneLabel()
  readonly property real masterVolume: mix ? mix.masterVolume : 1
  readonly property var wash: Ambiance.washFromMix(mix, Catalog)
  readonly property bool mixing: playing && activeCount > 0
  readonly property int maxMixBytes: Mix.maxMixText()

  function pluginDirFromUrl(url) {
    var text = String(url || "")
    if (text.indexOf("file://") === 0) text = text.slice(7)
    return text.replace(/\/$/, "")
  }

  function soundById(id) {
    var list = catalog
    for (var i = 0; i < list.length; i++) {
      if (list[i].id === id) return list[i]
    }
    return null
  }

  function sceneLabel() {
    if (!mix || mix.playing !== true) return "Quiet"
    var preset = mix.lastPreset ? Catalog.presetById(mix.lastPreset) : null
    if (preset) return preset.label
    if (activeCount === 0) return "Quiet"
    return "Mix"
  }

  function applyMix(next) {
    mix = next
    syncPlayerIds()
    persist()
  }

  function persist() {
    if (applyingFile) return
    persistTimer.restart()
  }

  function mixReadBusy() {
    return mixReadGuard.running || mixReadProc.running
  }

  function scheduleMixReload() {
    if (applyingFile || persistTimer.running) return
    if (mixReadBusy()) {
      mixReloadPending = true
      return
    }
    mixReloadGate.restart()
  }

  function applyMixFromText(raw, ok) {
    if (persistTimer.running) return
    applyingFile = true
    if (!ok || !Mix.isMixTextSafe(raw)) mix = Mix.emptyMix()
    else mix = Mix.parseMix(raw, Catalog)
    applyingFile = false
    syncPlayerIds()
  }

  function finishMixRead(raw, ok) {
    applyMixFromText(raw, ok)
    if (!mixReloadPending) return
    mixReloadPending = false
    scheduleMixReload()
  }

  function syncPlayerIds() {
    var ids = Mix.activeSoundIds(mix)
    if (JSON.stringify(ids) !== JSON.stringify(playerIds))
      playerIds = ids
  }

  function toggleSound(id) {
    var next = Mix.toggleSound(mix, id, Catalog)
    if (Mix.isSoundOn(next, id)) next = Mix.setPlaying(next, true)
    applyMix(next)
  }

  function setVolume(id, volume) {
    applyMix(Mix.applyVolumeChange(mix, id, volume, Catalog))
  }

  function applyPreset(id) {
    applyMix(Mix.applyPreset(mix, id, Catalog))
  }

  function setPlaying(playing) {
    applyMix(Mix.setPlaying(mix, playing === true))
  }

  function togglePlay() {
    setPlaying(!(mix && mix.playing))
  }

  function setMasterVolume(volume) {
    applyMix(Mix.setMasterVolume(mix, volume))
  }

  function clearMix() {
    var next = Mix.emptyMix()
    next.masterVolume = masterVolume
    applyMix(next)
  }

  function isSoundOn(id) {
    return Mix.isSoundOn(mix, id)
  }

  function soundVolume(id) {
    var row = mix && mix.sounds ? mix.sounds[id] : null
    if (row) return row.volume
    var sound = soundById(id)
    return sound ? sound.defaultVolume : 0.5
  }

  function soundTint(id) {
    var tint = Ambiance.tintForSound(id, Catalog)
    return Qt.rgba(tint.r, tint.g, tint.b, 1)
  }

  function hearthWidgets() {
    var bar = shell && shell.bar
    if (!bar || typeof bar.moduleWidgets !== "function") return []
    return bar.moduleWidgets("io.github.cempack.hearth") || []
  }

  function preferredWidget() {
    var items = hearthWidgets()
    if (!items.length) return null
    var focused = ""
    if (shell && shell.bar && typeof shell.bar.focusedScreenName === "function")
      focused = String(shell.bar.focusedScreenName() || "")
    if (focused) {
      for (var i = 0; i < items.length; i++) {
        if (items[i] && items[i].screenName === focused) return items[i]
      }
    }
    return items[0]
  }

  function openPanel() {
    var widget = preferredWidget()
    if (widget && typeof widget.open === "function") widget.open()
  }

  function closePanel() {
    var items = hearthWidgets()
    for (var i = 0; i < items.length; i++) {
      if (items[i] && typeof items[i].close === "function") items[i].close()
    }
  }

  function togglePanel() {
    var widget = preferredWidget()
    if (widget && typeof widget.togglePanel === "function") widget.togglePanel()
    else if (widget && typeof widget.toggle === "function") widget.toggle()
  }

  IpcHandler {
    target: "io.github.cempack.hearth"

    function open(): void { root.openPanel() }
    function close(): void { root.closePanel() }
    function show(): void { root.openPanel() }
    function hide(): void { root.closePanel() }
    function toggle(): void { root.togglePanel() }
    function play(): void { root.setPlaying(true) }
    function pause(): void { root.setPlaying(false) }
    function togglePlay(): void { root.togglePlay() }
  }

  Timer {
    id: persistTimer
    interval: 200
    onTriggered: mixFile.setText(Mix.serializeMix(root.mix) + "\n")
  }

  Timer {
    id: mixReloadGate
    interval: 250
    onTriggered: {
      if (root.applyingFile || persistTimer.running) return
      if (root.mixReadBusy()) {
        root.mixReloadPending = true
        return
      }
      mixReadGuard.running = true
    }
  }

  Process {
    id: ensureDirs
    command: ["mkdir", "-p", root.stateDir]
    running: true
    onExited: root.scheduleMixReload()
  }

  Process {
    id: mixReadGuard
    running: false
    command: Mix.mixGuardArgv(root.statePath)
    onExited: function(code) {
      if (code !== 0) {
        root.finishMixRead("", false)
        return
      }
      if (root.applyingFile || persistTimer.running || mixReadProc.running) {
        root.mixReloadPending = true
        return
      }
      mixReadProc.running = true
    }
  }

  Process {
    id: mixReadProc
    running: false
    command: Mix.mixReadArgv(root.statePath, root.maxMixBytes)
    stdout: StdioCollector {
      id: mixReadOut
      waitForEnd: true
    }
    onExited: function(code) {
      root.finishMixRead(String(mixReadOut.text || ""), code === 0)
    }
  }

  Process {
    id: mpvCheck
    command: ["mpv", "--version"]
    running: true
    stdout: StdioCollector { waitForEnd: true }
    onExited: function(code) {
      root.mpvAvailable = code === 0
      if (code !== 0) root.lastError = "mpv is not installed"
      else if (root.lastError === "mpv is not installed") root.lastError = ""
    }
  }

  FileView {
    id: mixFile
    path: root.statePath
    preload: false
    watchChanges: true
    atomicWrites: true
    printErrors: false
    onFileChanged: root.scheduleMixReload()
  }

  Instantiator {
    model: root.playerIds
    delegate: Item {
      id: player
      required property var modelData
      readonly property string soundId: String(modelData)
      readonly property var sound: root.soundById(soundId)
      readonly property string filePath: sound ? Catalog.resolveSoundPath(root.pluginDir, sound) : ""
      readonly property string socketPath: Mpv.ipcSocketPath(root.runtimeDir, soundId)
      readonly property int volumePercent: Mpv.volumePercent(Mix.effectiveVolume(root.mix, soundId))
      property int launchVolume: volumePercent
      property bool socketReady: false

      Process {
        id: mpvProc
        running: root.mpvAvailable && player.filePath !== "" && player.socketPath !== ""
        command: Mpv.playArgv("mpv", player.filePath, player.socketPath, player.launchVolume)
        onRunningChanged: {
          player.socketReady = false
          if (running) socketTimer.restart()
        }
      }

      Timer {
        id: socketTimer
        interval: 280
        onTriggered: {
          player.socketReady = mpvProc.running
          player.sendVolume()
        }
      }

      Timer {
        id: volDebounce
        interval: 90
        onTriggered: player.sendVolume()
      }

      Process {
        id: ipcProc
        running: false
        command: []
      }

      function sendVolume() {
        if (!player.socketReady || ipcProc.running) return
        var argv = Mpv.ipcArgv(root.ipcScript, player.socketPath, Mpv.setVolumePayload(player.volumePercent))
        if (argv.length === 0) return
        ipcProc.command = argv
        ipcProc.running = true
      }

      onVolumePercentChanged: volDebounce.restart()
    }
  }
}
