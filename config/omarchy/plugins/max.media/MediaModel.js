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
  return String(player.dbusName || player.desktopEntry || player.identity || "")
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

function filterDisplayPlayers(players) {
  var list = []
  if (!players || !players.length) return list
  for (var i = 0; i < players.length; i++) {
    var p = players[i]
    if (hasTrackMetadata(p)) list.push(p)
  }
  return list
}

function resolveActivePlayer(players, preferredKey, fallbackPlayer, keyFn) {
  var list = players && players.length ? players : []
  var keyOf = typeof keyFn === "function" ? keyFn : playerKey
  var wanted = preferredKey ? String(preferredKey) : ""

  if (wanted !== "") {
    for (var i = 0; i < list.length; i++) {
      if (keyOf(list[i]) === wanted) return list[i]
    }
  }

  if (fallbackPlayer && hasTrackMetadata(fallbackPlayer)) {
    var fbKey = keyOf(fallbackPlayer)
    for (var j = 0; j < list.length; j++) {
      if (list[j] === fallbackPlayer || (fbKey !== "" && keyOf(list[j]) === fbKey))
        return list[j]
    }
    if (list.length === 0) return fallbackPlayer
  }

  for (var k = 0; k < list.length; k++) {
    if (list[k] && list[k].isPlaying) return list[k]
  }

  return list.length > 0 ? list[0] : null
}

function nextPlayerKey(players, currentKey, delta, keyFn) {
  if (!players || players.length < 2) return ""
  var keyOf = typeof keyFn === "function" ? keyFn : playerKey
  var step = Number(delta)
  if (!isFinite(step) || step === 0) step = 1

  var currentIdx = 0
  var active = currentKey ? String(currentKey) : ""
  for (var i = 0; i < players.length; i++) {
    if (active !== "" && keyOf(players[i]) === active) {
      currentIdx = i
      break
    }
  }

  var len = players.length
  var nextIdx = ((currentIdx + step) % len + len) % len
  return keyOf(players[nextIdx])
}

function iconSlug(text) {
  return String(text || "").slice(0, 256).toLowerCase()
    .replace(/[^a-z0-9._-]+/g, "-")
    .replace(/^[-.]+|[-.]+$/g, "")
    .slice(0, 100)
}

function playerIconCandidates(player) {
  if (!player) return []
  var raw = []
  if (player.desktopEntry) raw.push(String(player.desktopEntry).trim())
  if (player.dbusName) {
    var dbus = String(player.dbusName).trim()
      .replace(/^org\.mpris\.MediaPlayer2\./i, "")
      .replace(/\.instance\d+$/i, "")
    if (dbus) raw.push(dbus)
  }
  if (player.identity) raw.push(String(player.identity).trim())

  var out = []
  for (var i = 0; i < raw.length; i++) {
    var name = raw[i]
    if (!name) continue
    if (out.indexOf(name) === -1) out.push(name)
    var slug = iconSlug(name)
    if (slug && out.indexOf(slug) === -1) out.push(slug)
  }
  return out
}

var sharedPreferredKey = ""

function getPreferredKey() {
  return sharedPreferredKey
}

function setPreferredKey(key) {
  sharedPreferredKey = key ? String(key) : ""
}

function prunePreferredKey(rawPlayers, keyFn) {
  if (!sharedPreferredKey) return false
  var list = rawPlayers && rawPlayers.length ? rawPlayers : []
  var keyOf = typeof keyFn === "function" ? keyFn : playerKey
  for (var i = 0; i < list.length; i++) {
    if (keyOf(list[i]) === sharedPreferredKey) return false
  }
  sharedPreferredKey = ""
  return true
}

function osdMessage(player, fallback) {
  if (!player) return fallback ? String(fallback) : ""
  var title = player.trackTitle ? String(player.trackTitle).trim() : ""
  var artist = player.trackArtist ? String(player.trackArtist).trim() : ""
  if (title && artist) return title + " - " + artist
  if (title) return title
  if (artist) return artist
  var label = playerLabel(player)
  return label || (fallback ? String(fallback) : "")
}

function sanitizeIconName(name) {
  var value = String(name || "").trim()
  if (!value || value.indexOf("..") !== -1) return ""
  return /^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$/.test(value) ? value : ""
}

var stockIconCache = {}

function hasStockIcon(cacheKey) {
  var key = String(cacheKey || "")
  return key !== "" && Object.prototype.hasOwnProperty.call(stockIconCache, key)
}

function getStockIcon(cacheKey) {
  var key = String(cacheKey || "")
  return hasStockIcon(key) ? stockIconCache[key] : ""
}

function setStockIcon(cacheKey, path) {
  var key = String(cacheKey || "")
  if (!key) return
  stockIconCache[key] = path ? String(path).trim() : ""
}
