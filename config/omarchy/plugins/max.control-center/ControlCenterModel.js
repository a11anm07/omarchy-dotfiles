function neutralizeMarkup(text) {
  return String(text === undefined || text === null ? "" : text)
    .replace(/[\u0000-\u001f\u007f]/g, "")
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&#39;")
}

function wifiSubtitle(kind, ssid, wifiEnabled, wifiAvailable, tr) {
  var t = typeof tr === "function" ? tr : function(key, fallback) { return fallback || key }
  if (kind === "wifi") {
    var name = String(ssid || "").trim()
    return name !== "" ? name : t("cc.on", "On")
  }
  if (kind === "ethernet") return t("cc.ethernet", "Ethernet")
  if (!wifiAvailable) return t("cc.unavailable", "Unavailable")
  if (!wifiEnabled) return t("cc.off", "Off")
  return t("cc.notConnected", "Not connected")
}

function bluetoothSubtitle(adapterAvailable, enabled, connectedNames, tr, tn, fmt) {
  var t = typeof tr === "function" ? tr : function(key, fallback) { return fallback || key }
  var plural = typeof tn === "function" ? tn : function(key, count) { return count === 1 ? "%1 device" : "%1 devices" }
  var formatNum = typeof fmt === "function" ? fmt : function(v) { return String(v) }
  if (!adapterAvailable) return t("cc.unavailable", "Unavailable")
  if (!enabled) return t("cc.off", "Off")
  var names = Array.isArray(connectedNames) ? connectedNames.filter(function(n) { return String(n || "").trim() !== "" }) : []
  if (names.length === 0) return t("cc.on", "On")
  if (names.length === 1) return String(names[0])
  return String(plural("cc.deviceCount", names.length)).replace("%1", formatNum(names.length))
}

function audioSubtitle(hasOutput, sinkLabel, muted, tr) {
  var t = typeof tr === "function" ? tr : function(key, fallback) { return fallback || key }
  if (!hasOutput) return t("cc.noOutput", "No output")
  if (muted) return t("cc.muted", "Muted")
  var label = String(sinkLabel || "").trim()
  return label !== "" ? label : t("cc.unknownDevice", "Unknown")
}

function escapeAction(activeView, hasPasswordPrompt) {
  if (hasPasswordPrompt) return "cancelPassword"
  if (activeView && activeView !== "home") return "goHome"
  return "close"
}

function wifiConnectArgs(ssid, iface, extraArgs) {
  var cmd = ["omarchy-network-wifi", "connect"]
  if (Array.isArray(extraArgs)) {
    for (var i = 0; i < extraArgs.length; i++) cmd.push(String(extraArgs[i]))
  }
  if (iface) {
    cmd.push("--interface")
    cmd.push(String(iface))
  }
  cmd.push("--")
  cmd.push(String(ssid || ""))
  return cmd
}

function bluetoothDeviceArgs(action, address) {
  return ["omarchy-bluetooth", String(action || ""), "--", String(address || "")]
}

function networkKindFromDevices(wiredConnected, wifiConnected, fallbackType, nmAvailable) {
  if (wiredConnected) return "ethernet"
  if (wifiConnected) return "wifi"
  if (!nmAvailable && (fallbackType === "ethernet" || fallbackType === "wifi")) return fallbackType
  return "disconnected"
}

function shouldUpdateWifiRows(passwordSsid, nextRows, currentRows) {
  if (String(passwordSsid || "") !== "") return false
  var next = Array.isArray(nextRows) ? nextRows : []
  var curr = Array.isArray(currentRows) ? currentRows : []
  if (next.length !== curr.length) return true
  for (var i = 0; i < next.length; i++) {
    var a = next[i]
    var b = curr[i]
    if (!a || !b) return true
    if (a.ssid !== b.ssid || a.connected !== b.connected || a.known !== b.known
        || a.signal !== b.signal || a.security !== b.security) {
      return true
    }
  }
  return false
}

function canSubmitWifiPassword(passwordSsid, passwordText, needsIdentity, identityText, busy) {
  if (busy) return false
  if (String(passwordSsid || "") === "") return false
  if (String(passwordText || "").length === 0) return false
  if (needsIdentity && String(identityText || "").trim().length === 0) return false
  return true
}

function stderrFailReason(errText, reasons) {
  var r = reasons || {}
  var text = String(errText || "").toLowerCase()
  if (text.indexOf("secrets were required") >= 0) return r.NoSecrets !== undefined ? r.NoSecrets : -1
  if (text.indexOf("timeout") >= 0 || text.indexOf("secrets") >= 0
      || text.indexOf("psk") >= 0 || text.indexOf("passphrase") >= 0) {
    return r.WifiAuthTimeout !== undefined ? r.WifiAuthTimeout : -1
  }
  return -1
}

function shouldStopBluetoothDiscovery(wantDiscovery, owesDiscoveryStop, adapterDiscovering, siblingWantsDiscovery) {
  return !wantDiscovery && !!owesDiscoveryStop && !!adapterDiscovering && !siblingWantsDiscovery
}

function wifiQrSummonPayload(infoType, iface, ssid) {
  var payload = {}
  if (infoType === "wifi" && iface) {
    payload.iface = String(iface)
    if (ssid) payload.ssid = String(ssid)
  }
  return payload
}

function speedTestSummonPayload(infoType, ssid, ethernetLabel) {
  if (infoType === "wifi") return { connection: ssid ? String(ssid) : "Wi-Fi" }
  if (infoType === "ethernet") return { connection: ethernetLabel ? String(ethernetLabel) : "Ethernet" }
  return {}
}

function canShareWifiNetwork(connectedNet, eapTypes) {
  if (!connectedNet || !connectedNet.connected) return false
  var blocked = Array.isArray(eapTypes) ? eapTypes : []
  return blocked.indexOf(connectedNet.security) === -1
}

function dnsProvidersForRegion(region) {
  return String(region || "global") === "cn"
    ? ["DHCP", "AliDNS", "Custom"]
    : ["DHCP", "Cloudflare", "Google", "Custom"]
}

function parseDnsRegionOutput(raw) {
  var lines = String(raw || "").trim().split("\n")
  return {
    dnsProvider: (lines[0] || "").trim() || "DHCP",
    region: (lines[1] || "").trim() || "global"
  }
}

function copyClipboardArgs(value) {
  return ["wl-copy", "--trim-newline", "--", String(value || "")]
}

if (typeof module !== "undefined") {
  module.exports = {
    neutralizeMarkup: neutralizeMarkup,
    wifiSubtitle: wifiSubtitle,
    bluetoothSubtitle: bluetoothSubtitle,
    audioSubtitle: audioSubtitle,
    escapeAction: escapeAction,
    wifiConnectArgs: wifiConnectArgs,
    bluetoothDeviceArgs: bluetoothDeviceArgs,
    networkKindFromDevices: networkKindFromDevices,
    shouldUpdateWifiRows: shouldUpdateWifiRows,
    canSubmitWifiPassword: canSubmitWifiPassword,
    stderrFailReason: stderrFailReason,
    shouldStopBluetoothDiscovery: shouldStopBluetoothDiscovery,
    wifiQrSummonPayload: wifiQrSummonPayload,
    speedTestSummonPayload: speedTestSummonPayload,
    canShareWifiNetwork: canShareWifiNetwork,
    dnsProvidersForRegion: dnsProvidersForRegion,
    parseDnsRegionOutput: parseDnsRegionOutput,
    copyClipboardArgs: copyClipboardArgs
  }
}
