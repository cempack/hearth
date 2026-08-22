function sound(spec) {
  return {
    id: spec.id,
    label: spec.label,
    glyph: spec.glyph,
    file: spec.id + ".ogg",
    defaultVolume: 0.5,
    tint: spec.tint
  }
}

function builtins() {
  return [
    sound({ id: "rain", label: "Rain", glyph: "󰖗", tint: "#4E7FA8" }),
    sound({ id: "storm", label: "Storm", glyph: "󰖓", tint: "#4A5878" }),
    sound({ id: "wind", label: "Wind", glyph: "󰖝", tint: "#7A9AAA" }),
    sound({ id: "waves", label: "Waves", glyph: "󰞍", tint: "#2AA0A4" }),
    sound({ id: "stream", label: "Stream", glyph: "󱡉", tint: "#3AAB90" }),
    sound({ id: "birds", label: "Birds", glyph: "󱗆", tint: "#5C9A48" }),
    sound({ id: "summer-night", label: "Summer Night", glyph: "󰖔", tint: "#6A5498" }),
    sound({ id: "train", label: "Train", glyph: "󰔬", tint: "#B08A50" }),
    sound({ id: "boat", label: "Boat", glyph: "󰻈", tint: "#3A8498" }),
    sound({ id: "city", label: "City", glyph: "󰅆", tint: "#C49258" }),
    sound({ id: "coffee-shop", label: "Coffee Shop", glyph: "󰅶", tint: "#B06A38" }),
    sound({ id: "fireplace", label: "Fireplace", glyph: "󰸮", tint: "#D05A22" }),
    sound({ id: "pink-noise", label: "Pink Noise", glyph: "󰺢", tint: "#B86880" }),
    sound({ id: "white-noise", label: "White Noise", glyph: "󰥛", tint: "#8A96A0" })
  ]
}

function groups() {
  return [
    { id: "nature", label: "Nature", soundIds: ["rain", "storm", "wind", "waves", "stream", "birds", "summer-night"] },
    { id: "travel", label: "Travel", soundIds: ["train", "boat", "city"] },
    { id: "interiors", label: "Interiors", soundIds: ["coffee-shop", "fireplace"] },
    { id: "noise", label: "Noise", soundIds: ["pink-noise", "white-noise"] }
  ]
}

function groupColumns(count) {
  var n = Math.floor(Number(count) || 0)
  if (n === 1) return 1
  if (n === 2) return 2
  if (n === 3) return 3
  return 4
}

function builtinById(id) {
  var key = String(id || "")
  var list = builtins()
  for (var i = 0; i < list.length; i++) {
    if (list[i].id === key) return list[i]
  }
  return null
}

function presets() {
  return [
    {
      id: "storm-night",
      label: "Storm night",
      volumes: { rain: 0.7, storm: 0.55, wind: 0.35 }
    },
    {
      id: "deep-work",
      label: "Deep work",
      volumes: { rain: 0.4, "pink-noise": 0.5, "coffee-shop": 0.25 }
    },
    {
      id: "cafe",
      label: "Cafe",
      volumes: { "coffee-shop": 0.7, city: 0.35, birds: 0.2 }
    },
    {
      id: "sleep",
      label: "Sleep",
      volumes: { rain: 0.45, stream: 0.3, fireplace: 0.4, "pink-noise": 0.25 }
    },
    {
      id: "shore",
      label: "Shore",
      volumes: { waves: 0.7, wind: 0.35, boat: 0.25 }
    },
    {
      id: "forest",
      label: "Forest",
      volumes: { birds: 0.55, stream: 0.5, wind: 0.2 }
    },
    {
      id: "hearth",
      label: "Hearth",
      volumes: { fireplace: 0.7, rain: 0.3, "summer-night": 0.25 }
    },
    {
      id: "commute",
      label: "Commute",
      volumes: { train: 0.65, city: 0.3, rain: 0.25 }
    }
  ]
}

function presetById(id) {
  var key = String(id || "")
  var list = presets()
  for (var i = 0; i < list.length; i++) {
    if (list[i].id === key) return list[i]
  }
  return null
}

function isSafeRelativeFile(file) {
  return /^[a-z0-9-]+\.ogg$/.test(String(file || ""))
}

function resolveSoundPath(pluginDir, soundRef) {
  if (!soundRef || typeof soundRef !== "object") return ""
  var file = String(soundRef.file || "")
  if (!isSafeRelativeFile(file)) return ""
  var root = String(pluginDir || "")
  if (!root) return ""
  return root.replace(/\/$/, "") + "/sounds/" + file
}

function isSafeSoundId(id) {
  var key = String(id || "")
  if (!key || key.indexOf("..") !== -1 || key.indexOf("/") !== -1 || key.indexOf("\\") !== -1)
    return false
  return /^[A-Za-z0-9]+(?:-[A-Za-z0-9]+)*$/.test(key)
}

if (typeof module !== "undefined") {
  module.exports = {
    builtins: builtins,
    groups: groups,
    groupColumns: groupColumns,
    builtinById: builtinById,
    presets: presets,
    presetById: presetById,
    resolveSoundPath: resolveSoundPath,
    isSafeSoundId: isSafeSoundId
  }
}
