function parseHex(hex) {
  var h = String(hex || "").replace(/^#/, "")
  if (!/^[0-9A-Fa-f]{6}$/.test(h)) return { r: 0.55, g: 0.38, b: 0.28 }
  return {
    r: parseInt(h.slice(0, 2), 16) / 255,
    g: parseInt(h.slice(2, 4), 16) / 255,
    b: parseInt(h.slice(4, 6), 16) / 255
  }
}

function clamp01(n) {
  if (!isFinite(n)) return 0
  if (n < 0) return 0
  if (n > 1) return 1
  return n
}

function rgbToHsl(r, g, b) {
  var max = Math.max(r, g, b)
  var min = Math.min(r, g, b)
  var h = 0
  var s = 0
  var l = (max + min) / 2
  var d = max - min
  if (d > 0.00001) {
    s = l > 0.5 ? d / (2 - max - min) : d / (max + min)
    if (max === r) h = ((g - b) / d + (g < b ? 6 : 0)) / 6
    else if (max === g) h = ((b - r) / d + 2) / 6
    else h = ((r - g) / d + 4) / 6
  }
  return { h: h, s: s, l: l }
}

function hue2rgb(p, q, t) {
  if (t < 0) t += 1
  if (t > 1) t -= 1
  if (t < 1 / 6) return p + (q - p) * 6 * t
  if (t < 1 / 2) return q
  if (t < 2 / 3) return p + (q - p) * (2 / 3 - t) * 6
  return p
}

function hslToRgb(h, s, l) {
  if (s <= 0.00001) return { r: l, g: l, b: l }
  var q = l < 0.5 ? l * (1 + s) : l + s - l * s
  var p = 2 * l - q
  return {
    r: hue2rgb(p, q, h + 1 / 3),
    g: hue2rgb(p, q, h),
    b: hue2rgb(p, q, h - 1 / 3)
  }
}

function shiftHue(rgb, degrees, satBoost, lightShift) {
  var src = rgb || {}
  var hsl = rgbToHsl(Number(src.r) || 0, Number(src.g) || 0, Number(src.b) || 0)
  var h = hsl.h + (Number(degrees) || 0) / 360
  h = h - Math.floor(h)
  var s = clamp01(hsl.s + (Number(satBoost) || 0))
  var l = clamp01(hsl.l + (Number(lightShift) || 0))
  if (s < 0.22) s = 0.22
  if (l < 0.14) l = 0.14
  if (l > 0.72) l = 0.72
  return hslToRgb(h, s, l)
}

function tintForSound(id, catalog) {
  var sound = catalog && catalog.builtinById ? catalog.builtinById(id) : null
  if (sound && sound.tint) return parseHex(sound.tint)
  return parseHex("")
}

function voiceWeight(mix, id) {
  if (!mix || !mix.sounds) return 0
  var row = mix.sounds[id]
  if (!row || row.enabled !== true) return 0
  var volume = typeof row.volume === "number" ? row.volume : 0
  if (!(volume > 0)) return 0
  var master = typeof mix.masterVolume === "number" ? mix.masterVolume : 1
  var n = volume * master
  if (!(n > 0)) return 0
  if (n > 1) return 1
  return n
}

function washFromMix(mix, catalog) {
  var fields = []
  var total = 0
  var sounds = mix && mix.sounds ? mix.sounds : {}
  for (var id in sounds) {
    if (!Object.prototype.hasOwnProperty.call(sounds, id)) continue
    var weight = voiceWeight(mix, id)
    if (weight <= 0) continue
    var tint = tintForSound(id, catalog)
    fields.push({ id: id, weight: weight, r: tint.r, g: tint.g, b: tint.b })
    total += weight
  }
  fields.sort(function(a, b) { return b.weight - a.weight })

  var r = 0.55
  var g = 0.38
  var b = 0.28
  if (total > 0) {
    r = 0
    g = 0
    b = 0
    for (var i = 0; i < fields.length; i++) {
      var t = fields[i].weight / total
      r += fields[i].r * t
      g += fields[i].g * t
      b += fields[i].b * t
    }
  }

  var painted = fields.slice(0, 3)

  var live = !!(mix && mix.playing === true && total > 0)
  var intensity = 0.06
  if (total > 0) {
    intensity = live
      ? Math.min(1, 0.2 + total * 0.38)
      : Math.min(0.22, 0.08 + total * 0.14)
  }

  return {
    r: r,
    g: g,
    b: b,
    intensity: intensity,
    playing: live,
    fields: painted.slice(0, 5)
  }
}

if (typeof module !== "undefined") {
  module.exports = {
    parseHex: parseHex,
    shiftHue: shiftHue,
    tintForSound: tintForSound,
    voiceWeight: voiceWeight,
    washFromMix: washFromMix
  }
}
