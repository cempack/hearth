var MAX_MIX_TEXT = 8192
var MAX_SOUND_KEYS = 32
var MAX_PRESET_NAME = 64
var MIX_READ_DEADLINE_SEC = 2

function maxMixText() {
  return MAX_MIX_TEXT
}

function mixReadDeadlineSec() {
  return MIX_READ_DEADLINE_SEC
}

function isSafeMixPath(value) {
  var text = String(value || "")
  if (text === "") return false
  if (text.charAt(0) === "-") return false
  if (text.indexOf("\0") !== -1 || text.indexOf("\n") !== -1) return false
  return true
}

function mixGuardArgv(path) {
  if (!isSafeMixPath(path)) return []
  return ["test", "-f", String(path)]
}

function mixReadArgv(path, maxBytes) {
  if (!isSafeMixPath(path)) return []
  var n = typeof maxBytes === "number" ? maxBytes : MAX_MIX_TEXT
  if (!isFinite(n) || n < 0) n = MAX_MIX_TEXT
  return [
    "timeout",
    "--kill-after=1s",
    String(MIX_READ_DEADLINE_SEC) + "s",
    "head",
    "-c",
    String(Math.floor(n) + 1),
    "--",
    String(path)
  ]
}

function isMixTextSafe(text) {
  return String(text || "").length <= MAX_MIX_TEXT
}

function cloneMix(mix) {
  return {
    playing: mix.playing === true,
    masterVolume: clampVolume(mix.masterVolume),
    lastPreset: clampLastPreset(mix.lastPreset),
    sounds: cloneSounds(mix.sounds)
  }
}

function cloneSounds(sounds) {
  var out = {}
  if (!sounds || typeof sounds !== "object") return out
  var n = 0
  for (var id in sounds) {
    if (!Object.prototype.hasOwnProperty.call(sounds, id)) continue
    if (n >= MAX_SOUND_KEYS) break
    if (!isSafeMixSoundId(id)) continue
    var row = sounds[id]
    if (!row || typeof row !== "object") continue
    out[id] = { enabled: row.enabled === true, volume: clampVolume(row.volume) }
    n++
  }
  return out
}

function clampLastPreset(value) {
  if (typeof value !== "string") return ""
  if (value.length === 0 || value.length > MAX_PRESET_NAME) return ""
  if (!isSafeMixSoundId(value)) return ""
  return value
}

function emptyMix() {
  return {
    playing: false,
    masterVolume: 1,
    lastPreset: "",
    sounds: {}
  }
}

function clampVolume(value) {
  var n = typeof value === "number" ? value : parseFloat(value)
  if (!isFinite(n)) return 0
  if (n < 0) return 0
  if (n > 1) return 1
  return n
}

function knownSound(catalog, id) {
  if (!catalog) return false
  if (typeof catalog.isSafeSoundId === "function" && !catalog.isSafeSoundId(id)) return false
  return !!(catalog.builtinById && catalog.builtinById(id))
}

function toggleSound(mix, id, catalog) {
  var next = cloneMix(mix || emptyMix())
  if (!knownSound(catalog, id)) return next
  var current = next.sounds[id]
  var enabled = !(current && current.enabled)
  var volume = current ? current.volume : 0
  if (enabled && volume <= 0) {
    var builtin = catalog.builtinById ? catalog.builtinById(id) : null
    volume = builtin && builtin.defaultVolume ? builtin.defaultVolume : 0.5
  }
  next.sounds[id] = { enabled: enabled, volume: clampVolume(volume) }
  next.lastPreset = ""
  return next
}

function setVolume(mix, id, volume, catalog) {
  var next = cloneMix(mix || emptyMix())
  if (!knownSound(catalog, id)) return next
  next.sounds[id] = { enabled: true, volume: clampVolume(volume) }
  next.lastPreset = ""
  return next
}

function applyVolumeChange(mix, id, volume, catalog) {
  var wasOn = isSoundOn(mix, id)
  var next = setVolume(mix, id, volume, catalog)
  if (volume > 0 && !wasOn) next = setPlaying(next, true)
  return next
}

function applyPreset(mix, presetId, catalog) {
  var preset = catalog && catalog.presetById ? catalog.presetById(presetId) : null
  if (!preset) return cloneMix(mix || emptyMix())
  var next = cloneMix(mix || emptyMix())
  next.playing = true
  next.lastPreset = preset.id
  next.sounds = {}
  for (var id in preset.volumes) {
    if (!Object.prototype.hasOwnProperty.call(preset.volumes, id)) continue
    if (!knownSound(catalog, id)) continue
    next.sounds[id] = { enabled: true, volume: clampVolume(preset.volumes[id]) }
  }
  return next
}

function setPlaying(mix, playing) {
  var next = cloneMix(mix || emptyMix())
  next.playing = playing === true
  return next
}

function setMasterVolume(mix, volume) {
  var next = cloneMix(mix || emptyMix())
  next.masterVolume = clampVolume(volume)
  return next
}

function isSoundOn(mix, id) {
  if (!mix || !mix.sounds) return false
  var row = mix.sounds[id]
  return !!(row && row.enabled)
}

function effectiveVolume(mix, id) {
  if (!mix || mix.playing !== true) return 0
  var row = mix.sounds ? mix.sounds[id] : null
  if (!row || row.enabled !== true) return 0
  return clampVolume(mix.masterVolume * row.volume)
}

function enabledSoundIds(mix) {
  if (!mix || !mix.sounds) return []
  var ids = []
  for (var id in mix.sounds) {
    if (!Object.prototype.hasOwnProperty.call(mix.sounds, id)) continue
    var row = mix.sounds[id]
    if (row && row.enabled && row.volume > 0) ids.push(id)
  }
  return ids
}

function activeSoundIds(mix) {
  if (!mix || mix.playing !== true) return []
  return enabledSoundIds(mix)
}

function catalogSoundIds(catalog) {
  var ids = []
  var list = catalog && typeof catalog.builtins === "function" ? catalog.builtins() : []
  for (var i = 0; i < list.length && ids.length < MAX_SOUND_KEYS; i++) {
    var id = list[i] && list[i].id
    if (id && isSafeMixSoundId(id)) ids.push(id)
  }
  return ids
}

function parseLastPreset(value, catalog) {
  var name = clampLastPreset(value)
  if (!name) return ""
  if (catalog && typeof catalog.presetById === "function") {
    var preset = catalog.presetById(name)
    return preset ? preset.id : ""
  }
  return name
}

function parseMix(text, catalog) {
  var src = String(text || "")
  if (src.length > MAX_MIX_TEXT) return emptyMix()
  var raw = null
  try {
    raw = JSON.parse(src)
  } catch (e) {
    return emptyMix()
  }
  if (!raw || typeof raw !== "object") return emptyMix()
  var mix = emptyMix()
  mix.playing = raw.playing === true
  mix.masterVolume = raw.masterVolume === undefined ? 1 : clampVolume(raw.masterVolume)
  mix.lastPreset = parseLastPreset(raw.lastPreset, catalog)
  mix.sounds = {}
  var sounds = raw.sounds && typeof raw.sounds === "object" ? raw.sounds : {}
  var ids = catalogSoundIds(catalog)
  for (var i = 0; i < ids.length; i++) {
    var id = ids[i]
    var row = sounds[id]
    if (!row || typeof row !== "object") continue
    mix.sounds[id] = { enabled: row.enabled === true, volume: clampVolume(row.volume) }
  }
  return mix
}

function isSafeMixSoundId(id) {
  var key = String(id || "")
  if (!key || key.indexOf("..") !== -1 || key.indexOf("/") !== -1 || key.indexOf("\\") !== -1)
    return false
  return /^[A-Za-z0-9]+(?:-[A-Za-z0-9]+)*$/.test(key)
}

function serializeMix(mix) {
  return JSON.stringify(cloneMix(mix || emptyMix()))
}

if (typeof module !== "undefined") {
  module.exports = {
    emptyMix: emptyMix,
    clampVolume: clampVolume,
    toggleSound: toggleSound,
    setVolume: setVolume,
    applyVolumeChange: applyVolumeChange,
    applyPreset: applyPreset,
    setPlaying: setPlaying,
    setMasterVolume: setMasterVolume,
    isSoundOn: isSoundOn,
    effectiveVolume: effectiveVolume,
    enabledSoundIds: enabledSoundIds,
    activeSoundIds: activeSoundIds,
    parseMix: parseMix,
    serializeMix: serializeMix,
    maxMixText: maxMixText,
    isMixTextSafe: isMixTextSafe,
    mixReadDeadlineSec: mixReadDeadlineSec,
    mixGuardArgv: mixGuardArgv,
    mixReadArgv: mixReadArgv
  }
}
