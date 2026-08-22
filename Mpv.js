function clampPercent(value) {
  var n = typeof value === "number" ? value : parseFloat(value)
  if (!isFinite(n)) return 0
  if (n < 0) return 0
  if (n > 100) return 100
  return Math.round(n)
}

function volumePercent(fraction) {
  var n = typeof fraction === "number" ? fraction : parseFloat(fraction)
  if (!isFinite(n)) return 0
  return clampPercent(n * 100)
}

function isSafePath(value) {
  var text = String(value || "")
  if (text === "") return false
  if (text.indexOf("\0") !== -1 || text.indexOf("\n") !== -1) return false
  if (/[;|&$<>`]/.test(text)) return false
  return true
}

function isSafeRuntimeDir(value) {
  var text = String(value || "")
  if (!isSafePath(text)) return false
  if (text.indexOf("..") !== -1) return false
  return true
}

function socketName(soundId) {
  var key = String(soundId || "")
  if (!key || key.indexOf("..") !== -1 || key.indexOf("/") !== -1 || key.indexOf("\\") !== -1)
    return ""
  if (!/^[A-Za-z0-9]+(?:-[A-Za-z0-9]+)*$/.test(key)) return ""
  return "hearth-" + key.replace(/:/g, "-") + ".sock"
}

function ipcSocketPath(runtimeDir, soundId) {
  if (!isSafeRuntimeDir(runtimeDir)) return ""
  var name = socketName(soundId)
  if (!name) return ""
  return String(runtimeDir).replace(/\/$/, "") + "/" + name
}

function playArgv(mpvBin, filePath, socketPath, volume) {
  var bin = String(mpvBin || "")
  if (!bin || /[;|&$<>`\s]/.test(bin)) return []
  if (!isSafePath(filePath) || !isSafePath(socketPath)) return []
  var percent = clampPercent(volume)
  return [
    bin,
    "--no-input-terminal",
    "--no-video",
    "--really-quiet",
    "--loop=inf",
    "--input-ipc-server=" + socketPath,
    "--volume=" + percent,
    "--",
    filePath
  ]
}

function setVolumePayload(volume) {
  return '{"command":["set_property","volume",' + clampPercent(volume) + "]}\n"
}

function ipcArgv(scriptPath, socketPath, payload) {
  if (!isSafePath(scriptPath) || !isSafePath(socketPath)) return []
  if (typeof payload !== "string" || payload === "") return []
  return ["python3", scriptPath, socketPath, payload]
}

if (typeof module !== "undefined") {
  module.exports = {
    volumePercent: volumePercent,
    ipcSocketPath: ipcSocketPath,
    playArgv: playArgv,
    setVolumePayload: setVolumePayload,
    ipcArgv: ipcArgv
  }
}
