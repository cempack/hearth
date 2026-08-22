const test = require("node:test")
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const Catalog = require("../Catalog.js")

const EXPECTED_IDS = [
  "rain", "storm", "wind", "waves", "stream",
  "birds", "summer-night", "train", "boat", "city",
  "coffee-shop", "fireplace", "pink-noise", "white-noise"
]

test("glyphs are the named Material icons, not lookalikes", () => {
  const expected = {
    rain: 0xF0597,          // md-weather-rainy
    storm: 0xF0593,         // md-weather-lightning
    wind: 0xF059D,          // md-weather-windy
    waves: 0xF078D,         // md-waves
    stream: 0xF1849,        // md-waterfall
    birds: 0xF15C6,         // md-bird
    "summer-night": 0xF0594, // md-weather-night
    train: 0xF052C,         // md-train
    boat: 0xF0EC8,          // md-sail-boat
    city: 0xF0146,          // md-city
    "coffee-shop": 0xF0176, // md-coffee
    fireplace: 0xF0E2E,     // md-fireplace
    "pink-noise": 0xF0EA2,  // md-equalizer
    "white-noise": 0xF095B  // md-sine-wave
  }
  for (const [id, code] of Object.entries(expected)) {
    const glyph = Catalog.builtinById(id).glyph
    assert.equal(glyph.codePointAt(0), code, id + " was U+" + glyph.codePointAt(0).toString(16).toUpperCase())
  }
})

test("builtins follow Blanket's fourteen sounds in the same order", () => {
  const sounds = Catalog.builtins()
  assert.equal(sounds.length, 14)
  assert.deepEqual(sounds.map((s) => s.id), EXPECTED_IDS)
  for (const sound of sounds) {
    assert.equal(typeof sound.label, "string")
    assert.ok(sound.label.length > 0)
    assert.equal(typeof sound.glyph, "string")
    assert.ok(sound.glyph.length > 0)
    assert.equal(sound.file, sound.id + ".ogg")
    assert.match(sound.tint, /^#[0-9A-Fa-f]{6}$/)
    assert.equal(sound.custom, undefined)
    assert.equal(sound.defaultVolume, 0.5)
  }
})

test("groups match Blanket's Nature, Travel, Interiors, and Noise sections", () => {
  const groups = Catalog.groups()
  assert.deepEqual(groups.map((g) => g.id), ["nature", "travel", "interiors", "noise"])
  assert.deepEqual(groups[0].soundIds, ["rain", "storm", "wind", "waves", "stream", "birds", "summer-night"])
  assert.deepEqual(groups[1].soundIds, ["train", "boat", "city"])
  assert.deepEqual(groups[2].soundIds, ["coffee-shop", "fireplace"])
  assert.deepEqual(groups[3].soundIds, ["pink-noise", "white-noise"])
  assert.deepEqual(groups.flatMap((g) => g.soundIds), EXPECTED_IDS)
})

test("builtinById finds rain and returns null for unknown ids", () => {
  const rain = Catalog.builtinById("rain")
  assert.equal(rain.label, "Rain")
  assert.equal(rain.file, "rain.ogg")
  assert.equal(Catalog.builtinById("nope"), null)
  assert.equal(Catalog.builtinById("../rain"), null)
  assert.equal(Catalog.builtinById("custom:lo-fi"), null)
})

test("groupColumns packs short categories instead of leaving a four-wide hole", () => {
  assert.equal(Catalog.groupColumns(1), 1)
  assert.equal(Catalog.groupColumns(2), 2)
  assert.equal(Catalog.groupColumns(3), 3)
  assert.equal(Catalog.groupColumns(4), 4)
  assert.equal(Catalog.groupColumns(7), 4)
  assert.equal(Catalog.groupColumns(0), 4)
})

test("presets cover weather, work, travel, and rest mixes", () => {
  const presets = Catalog.presets()
  const ids = presets.map((p) => p.id)
  assert.deepEqual(ids, [
    "storm-night",
    "deep-work",
    "cafe",
    "sleep",
    "shore",
    "forest",
    "hearth",
    "commute"
  ])
  for (const preset of presets) {
    assert.ok(preset.label.length > 0)
    assert.ok(Object.keys(preset.volumes).length >= 2)
    for (const id of Object.keys(preset.volumes)) {
      assert.ok(Catalog.builtinById(id), "preset references unknown sound " + id)
      assert.ok(preset.volumes[id] > 0 && preset.volumes[id] <= 1)
    }
  }
})

test("resolveSoundPath stays inside plugin sounds", () => {
  const pluginDir = "/opt/hearth"
  const rain = Catalog.builtinById("rain")
  assert.equal(Catalog.resolveSoundPath(pluginDir, rain), path.join(pluginDir, "sounds", "rain.ogg"))
  assert.equal(Catalog.resolveSoundPath(pluginDir, { file: "../x.ogg" }), "")
  assert.equal(Catalog.resolveSoundPath(pluginDir, { file: "a/b.ogg" }), "")
  assert.equal(Catalog.resolveSoundPath("", rain), "")
})

test("catalog has no custom-file helpers", () => {
  assert.equal(Catalog.parseCustomListing, undefined)
  assert.equal(Catalog.mergeCatalog, undefined)
  assert.equal(Catalog.isSafeFileName, undefined)
})

test("bundled oggs exist for every builtin", () => {
  const soundsDir = path.join(__dirname, "..", "sounds")
  for (const sound of Catalog.builtins()) {
    const file = path.join(soundsDir, sound.file)
    assert.ok(fs.existsSync(file), "missing " + sound.file)
    assert.ok(fs.statSync(file).size > 50 * 1024, sound.file + " looks too small to be Blanket's loop")
  }
})
