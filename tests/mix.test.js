const test = require("node:test")
const assert = require("node:assert/strict")
const { spawnSync } = require("node:child_process")
const fs = require("node:fs")
const os = require("node:os")
const path = require("node:path")
const Mix = require("../Mix.js")
const Catalog = require("../Catalog.js")

test("clampVolume keeps values between 0 and 1", () => {
  assert.equal(Mix.clampVolume(0.4), 0.4)
  assert.equal(Mix.clampVolume(-1), 0)
  assert.equal(Mix.clampVolume(2), 1)
  assert.equal(Mix.clampVolume("0.25"), 0.25)
  assert.equal(Mix.clampVolume("nope"), 0)
  assert.equal(Mix.clampVolume(undefined), 0)
})

test("emptyMix starts paused with master up and no sounds on", () => {
  const mix = Mix.emptyMix()
  assert.equal(mix.playing, false)
  assert.equal(mix.masterVolume, 1)
  assert.equal(mix.lastPreset, "")
  assert.deepEqual(mix.sounds, {})
})

test("toggleSound turns a builtin on at default volume, then off", () => {
  let mix = Mix.emptyMix()
  mix = Mix.toggleSound(mix, "rain", Catalog)
  assert.equal(Mix.isSoundOn(mix, "rain"), true)
  assert.equal(mix.sounds.rain.volume, Catalog.builtinById("rain").defaultVolume)
  mix = Mix.toggleSound(mix, "rain", Catalog)
  assert.equal(Mix.isSoundOn(mix, "rain"), false)
})

test("toggleSound ignores unknown ids", () => {
  const mix = Mix.toggleSound(Mix.emptyMix(), "../etc", Catalog)
  assert.deepEqual(mix.sounds, {})
})

test("setVolume enables the sound and clamps", () => {
  let mix = Mix.setVolume(Mix.emptyMix(), "storm", 1.4, Catalog)
  assert.equal(Mix.isSoundOn(mix, "storm"), true)
  assert.equal(mix.sounds.storm.volume, 1)
  mix = Mix.setVolume(mix, "storm", 0, Catalog)
  assert.equal(Mix.isSoundOn(mix, "storm"), true)
  assert.equal(mix.sounds.storm.volume, 0)
})

test("manual mix edits drop a stale lastPreset name", () => {
  let mix = Mix.applyPreset(Mix.emptyMix(), "cafe", Catalog)
  assert.equal(mix.lastPreset, "cafe")
  mix = Mix.toggleSound(mix, "rain", Catalog)
  assert.equal(mix.lastPreset, "")
  mix = Mix.applyPreset(mix, "sleep", Catalog)
  mix = Mix.setVolume(mix, "rain", 0.9, Catalog)
  assert.equal(mix.lastPreset, "")
})

test("applyVolumeChange starts playback only when lighting a new sound", () => {
  let mix = Mix.toggleSound(Mix.emptyMix(), "rain", Catalog)
  mix = Mix.setPlaying(mix, false)
  mix = Mix.applyVolumeChange(mix, "rain", 0.8, Catalog)
  assert.equal(mix.playing, false)
  assert.equal(mix.sounds.rain.volume, 0.8)
  mix = Mix.applyVolumeChange(mix, "storm", 0.4, Catalog)
  assert.equal(mix.playing, true)
  assert.equal(Mix.isSoundOn(mix, "storm"), true)
})

test("enabledSoundIds ignores pause so a resting wash still has voices", () => {
  let mix = Mix.setVolume(Mix.emptyMix(), "rain", 0.5, Catalog)
  mix = Mix.setVolume(mix, "wind", 0, Catalog)
  mix = Mix.setPlaying(mix, false)
  assert.deepEqual(Mix.enabledSoundIds(mix), ["rain"])
  assert.deepEqual(Mix.activeSoundIds(mix), [])
})

test("applyPreset enables only the preset voices and starts playback", () => {
  let mix = Mix.toggleSound(Mix.emptyMix(), "train", Catalog)
  mix = Mix.applyPreset(mix, "sleep", Catalog)
  assert.equal(mix.playing, true)
  assert.equal(mix.lastPreset, "sleep")
  assert.equal(Mix.isSoundOn(mix, "train"), false)
  assert.equal(Mix.isSoundOn(mix, "rain"), true)
  assert.equal(Mix.isSoundOn(mix, "fireplace"), true)
  const sleep = Catalog.presetById("sleep")
  assert.equal(mix.sounds.rain.volume, sleep.volumes.rain)
})

test("applyPreset ignores unknown preset ids", () => {
  const before = Mix.emptyMix()
  const after = Mix.applyPreset(before, "nope", Catalog)
  assert.deepEqual(after, before)
})

test("setPlaying and setMasterVolume update those fields only", () => {
  let mix = Mix.setPlaying(Mix.emptyMix(), true)
  assert.equal(mix.playing, true)
  mix = Mix.setMasterVolume(mix, 0.3)
  assert.equal(mix.masterVolume, 0.3)
  mix = Mix.setMasterVolume(mix, 9)
  assert.equal(mix.masterVolume, 1)
})

test("effectiveVolume is zero unless the mix is playing and the sound is on", () => {
  let mix = Mix.toggleSound(Mix.emptyMix(), "rain", Catalog)
  mix = Mix.setMasterVolume(mix, 0.5)
  assert.equal(Mix.effectiveVolume(mix, "rain"), 0)
  mix = Mix.setPlaying(mix, true)
  assert.equal(Mix.effectiveVolume(mix, "rain"), Mix.clampVolume(0.5 * Catalog.builtinById("rain").defaultVolume))
  assert.equal(Mix.effectiveVolume(mix, "storm"), 0)
})

test("activeSoundIds lists enabled sounds with volume above zero", () => {
  let mix = Mix.toggleSound(Mix.emptyMix(), "rain", Catalog)
  mix = Mix.setVolume(mix, "storm", 0.2, Catalog)
  mix = Mix.setVolume(mix, "wind", 0, Catalog)
  mix = Mix.setPlaying(mix, true)
  assert.deepEqual(Mix.activeSoundIds(mix), ["rain", "storm"])
  mix = Mix.setPlaying(mix, false)
  assert.deepEqual(Mix.activeSoundIds(mix), [])
})

test("parseMix recovers a valid document and falls back on garbage", () => {
  const parsed = Mix.parseMix(JSON.stringify({
    playing: true,
    masterVolume: 0.8,
    lastPreset: "cafe",
    sounds: { rain: { enabled: true, volume: 0.4 } }
  }), Catalog)
  assert.equal(parsed.playing, true)
  assert.equal(parsed.masterVolume, 0.8)
  assert.equal(parsed.lastPreset, "cafe")
  assert.equal(parsed.sounds.rain.volume, 0.4)
  assert.deepEqual(Mix.parseMix("nope"), Mix.emptyMix())
  assert.deepEqual(Mix.parseMix(""), Mix.emptyMix())
})

test("parseMix drops unknown and custom sound ids", () => {
  const parsed = Mix.parseMix(JSON.stringify({
    sounds: {
      rain: { enabled: true, volume: 0.2 },
      "../x": { enabled: true, volume: 1 },
      "custom:lo-fi": { enabled: true, volume: 0.5 }
    }
  }), Catalog)
  assert.equal(parsed.sounds.rain.volume, 0.2)
  assert.equal(parsed.sounds["../x"], undefined)
  assert.equal(parsed.sounds["custom:lo-fi"], undefined)
})

test("parseMix rejects oversized documents before walking sounds", () => {
  const huge = "x".repeat(Mix.maxMixText() + 1)
  assert.deepEqual(Mix.parseMix(huge, Catalog), Mix.emptyMix())
})

test("parseMix only copies catalog voices from a crowded sounds object", () => {
  const sounds = { rain: { enabled: true, volume: 0.4 } }
  for (let i = 0; i < 40; i++) sounds["junk-" + i] = { enabled: true, volume: 1 }
  const parsed = Mix.parseMix(JSON.stringify({ playing: true, sounds }), Catalog)
  assert.equal(parsed.playing, true)
  assert.equal(parsed.sounds.rain.volume, 0.4)
  assert.equal(Object.keys(parsed.sounds).length, 1)
  assert.equal(parsed.sounds["junk-0"], undefined)
})

test("parseMix drops oversized lastPreset names", () => {
  const parsed = Mix.parseMix(JSON.stringify({ lastPreset: "x".repeat(200) }), Catalog)
  assert.equal(parsed.lastPreset, "")
})

test("mixGuardArgv is test -f on a single path argument", () => {
  assert.deepEqual(Mix.mixGuardArgv("/tmp/hearth/mix.json"), ["test", "-f", "/tmp/hearth/mix.json"])
  assert.deepEqual(Mix.mixGuardArgv(""), [])
  assert.deepEqual(Mix.mixGuardArgv("-mix.json"), [])
  assert.deepEqual(Mix.mixGuardArgv("/tmp/mix.json\n/etc/passwd"), [])
})

test("mixReadArgv wraps head -c in timeout with a kill-after deadline", () => {
  assert.deepEqual(Mix.mixReadArgv("/tmp/hearth/mix.json", Mix.maxMixText()), [
    "timeout",
    "--kill-after=1s",
    String(Mix.mixReadDeadlineSec()) + "s",
    "head",
    "-c",
    String(Mix.maxMixText() + 1),
    "--",
    "/tmp/hearth/mix.json"
  ])
  assert.deepEqual(Mix.mixReadArgv("", Mix.maxMixText()), [])
  assert.deepEqual(Mix.mixReadArgv("-mix.json", Mix.maxMixText()), [])
})

function makeFifo(fifoPath) {
  const made = spawnSync("mkfifo", [fifoPath])
  assert.equal(made.status, 0, "mkfifo should create " + fifoPath)
}

test("mixGuardArgv rejects a FIFO and accepts a regular file", () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "hearth-mix-"))
  const fifo = path.join(dir, "fifo.json")
  const file = path.join(dir, "mix.json")
  makeFifo(fifo)
  fs.writeFileSync(file, "{\"playing\":false}\n")
  try {
    const fifoArgv = Mix.mixGuardArgv(fifo)
    const fileArgv = Mix.mixGuardArgv(file)
    const fifoResult = spawnSync(fifoArgv[0], fifoArgv.slice(1))
    const fileResult = spawnSync(fileArgv[0], fileArgv.slice(1))
    assert.notEqual(fifoResult.status, 0)
    assert.equal(fileResult.status, 0)
  } finally {
    fs.rmSync(dir, { recursive: true, force: true })
  }
})

test("mixReadArgv exits on a FIFO instead of blocking", () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "hearth-mix-"))
  const fifo = path.join(dir, "mix.json")
  makeFifo(fifo)
  const argv = Mix.mixReadArgv(fifo, Mix.maxMixText())
  const started = Date.now()
  const result = spawnSync(argv[0], argv.slice(1), { timeout: 8000, encoding: "utf8" })
  const elapsed = Date.now() - started
  fs.rmSync(dir, { recursive: true, force: true })
  assert.ok(elapsed < 5000, "FIFO read must return before 5s, took " + elapsed + "ms")
  assert.notEqual(result.status, 0)
})

test("mixReadArgv returns a regular file and stops past the byte cap", () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "hearth-mix-"))
  const file = path.join(dir, "mix.json")
  const body = JSON.stringify({ playing: true, masterVolume: 0.5, sounds: {} })
  fs.writeFileSync(file, body)
  try {
    const argv = Mix.mixReadArgv(file, Mix.maxMixText())
    const result = spawnSync(argv[0], argv.slice(1), { encoding: "utf8" })
    assert.equal(result.status, 0)
    assert.equal(result.stdout, body)
    const huge = path.join(dir, "huge.json")
    fs.writeFileSync(huge, "x".repeat(Mix.maxMixText() + 40))
    const capped = Mix.mixReadArgv(huge, Mix.maxMixText())
    const cut = spawnSync(capped[0], capped.slice(1), { encoding: "utf8" })
    assert.equal(cut.status, 0)
    assert.equal(cut.stdout.length, Mix.maxMixText() + 1)
  } finally {
    fs.rmSync(dir, { recursive: true, force: true })
  }
})

test("serializeMix round-trips through parseMix", () => {
  let mix = Mix.applyPreset(Mix.emptyMix(), "cafe", Catalog)
  mix = Mix.setMasterVolume(mix, 0.6)
  const again = Mix.parseMix(Mix.serializeMix(mix), Catalog)
  assert.equal(again.playing, true)
  assert.equal(again.lastPreset, "cafe")
  assert.equal(again.masterVolume, 0.6)
  assert.equal(Mix.isSoundOn(again, "coffee-shop"), true)
})
