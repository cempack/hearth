const test = require("node:test")
const assert = require("node:assert/strict")
const Mpv = require("../Mpv.js")

test("playArgv loops a file quietly with an ipc socket and volume", () => {
  const argv = Mpv.playArgv(
    "mpv",
    "/opt/hearth/sounds/rain.ogg",
    "/run/user/1000/hearth-rain.sock",
    42
  )
  assert.deepEqual(argv, [
    "mpv",
    "--no-input-terminal",
    "--no-video",
    "--really-quiet",
    "--loop=inf",
    "--input-ipc-server=/run/user/1000/hearth-rain.sock",
    "--volume=42",
    "--",
    "/opt/hearth/sounds/rain.ogg"
  ])
})

test("playArgv clamps volume percent and rejects unsafe paths", () => {
  const high = Mpv.playArgv("mpv", "/tmp/a.ogg", "/tmp/s.sock", 200)
  assert.ok(high.indexOf("--volume=100") >= 0)
  assert.deepEqual(Mpv.playArgv("mpv", "", "/tmp/s.sock", 40), [])
  assert.deepEqual(Mpv.playArgv("mpv", "/tmp/a.ogg", "", 40), [])
  assert.deepEqual(Mpv.playArgv("mpv", "/tmp/a.ogg;rm", "/tmp/s.sock", 40), [])
})

test("ipcSocketPath keeps only a safe id in the runtime dir", () => {
  assert.equal(
    Mpv.ipcSocketPath("/run/user/1000", "rain"),
    "/run/user/1000/hearth-rain.sock"
  )
  assert.equal(
    Mpv.ipcSocketPath("/run/user/1000", "summer-night"),
    "/run/user/1000/hearth-summer-night.sock"
  )
  assert.equal(Mpv.ipcSocketPath("/run/user/1000", "../x"), "")
  assert.equal(Mpv.ipcSocketPath("/run/user/1000", "custom:lo-fi"), "")
  assert.equal(Mpv.ipcSocketPath("", "rain"), "")
})

test("setVolumePayload is a JSON ipc command with a trailing newline", () => {
  assert.equal(
    Mpv.setVolumePayload(33),
    '{"command":["set_property","volume",33]}\n'
  )
  assert.equal(
    Mpv.setVolumePayload(150),
    '{"command":["set_property","volume",100]}\n'
  )
})

test("ipcArgv sends the payload over a unix socket without a shell", () => {
  const argv = Mpv.ipcArgv(
    "/opt/hearth/hearth-ipc.py",
    "/run/user/1000/hearth-rain.sock",
    Mpv.setVolumePayload(40)
  )
  assert.deepEqual(argv, [
    "python3",
    "/opt/hearth/hearth-ipc.py",
    "/run/user/1000/hearth-rain.sock",
    '{"command":["set_property","volume",40]}\n'
  ])
  assert.deepEqual(Mpv.ipcArgv("/opt/hearth/hearth-ipc.py", "", "x"), [])
  assert.deepEqual(Mpv.ipcArgv("", "/tmp/s.sock", "x"), [])
})

test("volumePercent maps 0-1 mix volume onto mpv's 0-100 scale", () => {
  assert.equal(Mpv.volumePercent(0), 0)
  assert.equal(Mpv.volumePercent(1), 100)
  assert.equal(Mpv.volumePercent(0.42), 42)
  assert.equal(Mpv.volumePercent(2), 100)
})
