.pragma library

function neutralizeMarkup(value) {
  if (value === undefined || value === null) return ""
  return String(value)
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
}

function clamp(value, lo, hi) {
  var n = Number(value)
  if (!isFinite(n)) return lo
  if (n < lo) return lo
  if (n > hi) return hi
  return n
}

function formatTime(seconds) {
  var total = Math.floor(Number(seconds))
  if (!isFinite(total) || total < 0) total = 0
  var hours = Math.floor(total / 3600)
  var mins = Math.floor((total % 3600) / 60)
  var secs = total % 60
  var secStr = secs < 10 ? ("0" + secs) : String(secs)
  if (hours > 0) {
    var minStr = mins < 10 ? ("0" + mins) : String(mins)
    return hours + ":" + minStr + ":" + secStr
  }
  return mins + ":" + secStr
}

function barLabel(title, artist) {
  var t = title ? String(title).trim() : ""
  var a = artist ? String(artist).trim() : ""
  if (t && a) return t + " — " + a
  return t || a
}

function playerKey(player) {
  if (!player) return ""
  return String(player.dbusName || player.identity || player.desktopEntry || "")
}

function isSpotifyDesktop(player) {
  if (!player) return false
  var dbus = player.dbusName ? String(player.dbusName).toLowerCase() : ""
  var entry = player.desktopEntry ? String(player.desktopEntry).toLowerCase() : ""
  var ident = player.identity ? String(player.identity).toLowerCase() : ""
  return dbus === "org.mpris.mediaplayer2.spotify"
    || dbus.indexOf("org.mpris.mediaplayer2.spotify.") === 0
    || entry === "spotify"
    || entry === "com.spotify.client"
    || ident === "spotify"
}

function playerLabel(player) {
  if (!player) return ""
  var raw = String(player.identity || player.desktopEntry || player.dbusName || "").trim()
  if (!raw) return "Player"
  raw = raw.replace(/^org\.mpris\.MediaPlayer2\./i, "")
  raw = raw.replace(/\.instance\d+$/i, "")
  return raw.length > 0 ? raw.charAt(0).toUpperCase() + raw.slice(1) : "Player"
}

function hasTrackMetadata(player) {
  if (!player) return false
  var t = player.trackTitle ? String(player.trackTitle).trim() : ""
  var a = player.trackArtist ? String(player.trackArtist).trim() : ""
  return t !== "" || a !== ""
}

function nextLoopState(currentState, noneVal, playlistVal, trackVal) {
  if (currentState === noneVal) return playlistVal
  if (currentState === playlistVal) return trackVal
  return noneVal
}

function progressRatio(position, length) {
  var len = Number(length)
  if (!isFinite(len) || len <= 0) return 0
  return clamp(Number(position) / len, 0, 1)
}
