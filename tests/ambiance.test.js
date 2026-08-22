const test = require("node:test")
const assert = require("node:assert/strict")
const Catalog = require("../Catalog.js")
const Mix = require("../Mix.js")
const Ambiance = require("../Ambiance.js")

test("every builtin has a six-digit wash tint", () => {
  for (const sound of Catalog.builtins()) {
    assert.match(sound.tint, /^#[0-9A-Fa-f]{6}$/, sound.id + " missing tint")
  }
})

test("nature and travel tints lean toward their LG-ambiance hues", () => {
  const rain = Ambiance.parseHex(Catalog.builtinById("rain").tint)
  const fire = Ambiance.parseHex(Catalog.builtinById("fireplace").tint)
  const birds = Ambiance.parseHex(Catalog.builtinById("birds").tint)
  const waves = Ambiance.parseHex(Catalog.builtinById("waves").tint)
  assert.ok(rain.b > rain.r, "rain should be cool / blue-slate")
  assert.ok(fire.r > fire.b, "fireplace should be ember orange")
  assert.ok(birds.g > birds.r && birds.g > birds.b, "birds should be leaf green")
  assert.ok(waves.g > waves.r && waves.b > waves.r, "waves should be teal")
})

test("washFromMix blends active voices by volume", () => {
  let mix = Mix.emptyMix()
  mix = Mix.setVolume(mix, "fireplace", 1, Catalog)
  mix = Mix.setVolume(mix, "rain", 0.2, Catalog)
  mix = Mix.setPlaying(mix, true)
  const wash = Ambiance.washFromMix(mix, Catalog)
  assert.equal(wash.playing, true)
  assert.ok(wash.intensity > 0.3)
  assert.ok(wash.fields.length >= 2)
  assert.equal(wash.fields[0].id, "fireplace")
  assert.ok(wash.r > wash.b, "fireplace-heavy mix stays warm")
})

test("paused mix keeps a dim wash instead of going dark", () => {
  let mix = Mix.applyPreset(Mix.emptyMix(), "sleep", Catalog)
  const live = Ambiance.washFromMix(mix, Catalog)
  mix = Mix.setPlaying(mix, false)
  const rest = Ambiance.washFromMix(mix, Catalog)
  assert.equal(live.playing, true)
  assert.equal(rest.playing, false)
  assert.ok(rest.intensity > 0.04)
  assert.ok(rest.intensity < live.intensity)
  assert.ok(rest.fields.length >= 2)
})

test("quiet mix settles to a faint ember rather than vanishing", () => {
  const wash = Ambiance.washFromMix(Mix.emptyMix(), Catalog)
  assert.equal(wash.playing, false)
  assert.equal(wash.fields.length, 0)
  assert.ok(wash.intensity > 0)
  assert.ok(wash.intensity < 0.12)
})

test("shiftHue rotates a tint without collapsing it to grey", () => {
  const rain = Ambiance.parseHex("#3D8EC9")
  const warm = Ambiance.shiftHue(rain, 40, 0.1, 0.05)
  const cool = Ambiance.shiftHue(rain, -50, 0.05, -0.04)
  const delta = Math.abs(warm.r - rain.r) + Math.abs(warm.g - rain.g) + Math.abs(warm.b - rain.b)
  assert.ok(delta > 0.12)
  assert.ok(Math.abs(warm.r - cool.r) + Math.abs(warm.g - cool.g) + Math.abs(warm.b - cool.b) > 0.12)
  assert.ok(warm.r >= 0 && warm.r <= 1)
})

test("wash fields stay as the real voices, not extra companion hues", () => {
  let mix = Mix.setVolume(Mix.emptyMix(), "rain", 1, Catalog)
  mix = Mix.setPlaying(mix, true)
  const wash = Ambiance.washFromMix(mix, Catalog)
  assert.equal(wash.fields.length, 1)
  assert.equal(wash.fields[0].id, "rain")
})
