import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import qs.Ui
import qs.Commons
import qs.Commons as Commons
import "NetworkModel.js" as NetworkModel
import "BluetoothModel.js" as BluetoothModel
import "AudioModel.js" as AudioModel
import "ControlCenterModel.js" as ControlCenterModel

// Unified macOS-style Control Center bar widget merging Wi-Fi, Bluetooth, and
// Sound behind a single switch.2 icon and compact drill-down KeyboardPanel.
Panel {
  id: root

  moduleName: "max.control-center"
  ipcTarget: "max.control-center"
  manageIpc: false

  property string activeView: "home" // "home" | "wifi" | "bluetooth" | "audio"
  property bool previewOpen: false

  Commons.Translations {
    id: i18nStrings
    directory: Qt.resolvedUrl("i18n")
  }

  function tr(key, fallback) {
    var value = i18nStrings.t(key)
    return value === key && fallback !== undefined ? fallback : value
  }

  function openView(view) {
    if (view !== "home" && view !== "wifi" && view !== "bluetooth" && view !== "audio") view = "home"
    if (activeView === "wifi" && view !== "wifi") {
      cancelPasswordPrompt()
      resetNetworkTelemetry()
    }
    activeView = view
    if (view === "wifi") {
      checkConnectivity()
      refreshNetworkMeta()
      refreshWifiList()
      syncWifiScanner()
    } else {
      releaseWifiScanner()
    }
    if (view === "audio") {
      refreshAudioAvailability()
      resolveVolumeSink()
      refreshDisplayAudioModels()
    }
  }

  function goHome() {
    openView("home")
  }

  function close() {
    root.controller.hide()
    cancelPasswordPrompt()
  }

  function handleEscape() {
    var action = ControlCenterModel.escapeAction(activeView, passwordSsid !== "")
    if (action === "cancelPassword") cancelPasswordPrompt()
    else if (action === "goHome") goHome()
    else close()
  }

  // =========================================================================
  // NETWORK (Wi-Fi + Ethernet)
  // =========================================================================
  readonly property bool networkManagerAvailable: Networking.backend === NetworkBackendType.NetworkManager
  readonly property var networkDevices: Networking.devices ? Networking.devices.values : []
  readonly property var wifiDevice: findNetworkDevice(DeviceType.Wifi)
  readonly property var ethernetDevice: findNetworkDevice(DeviceType.Wired)
  readonly property var wifiNetworkObjects: wifiDevice && wifiDevice.networks ? wifiDevice.networks.values : []
  readonly property string wifiStateKey: NetworkModel.wifiStateKey(wifiNetworkObjects)
  readonly property var connectedWifiNetwork: findConnectedWifiNetwork()

  property var networkInfo: ({})
  property var wifiRows: []
  property var scannerDevice: null
  property int activeApSignal: -1

  // Live telemetry (throughput rates + ping latency / packet loss) polled while
  // the Wi-Fi view is open via `omarchy-network-status --verbose`.
  property real prevRxBytes: 0
  property real prevTxBytes: 0
  property real prevSampleTime: 0
  property string prevIface: ""
  property real downloadRate: 0
  property real uploadRate: 0
  property string pingIface: ""
  property var routerPingSamples: []
  property var internetPingSamples: []
  property real routerPingLatency: -1
  property real internetPingLatency: -1
  property int internetPingPacketLoss: 0
  readonly property int pingHistoryWindow: 24
  readonly property int pingAverageWindow: 5
  readonly property bool hasInternetPing: NetworkModel.internetPingReadable(internetPingSamples, connectivity)
  readonly property bool hasTransferStats: networkInfo.rx_bytes !== undefined
  readonly property bool hasConnectionDetails: !!networkInfo.iface || networkKind !== "disconnected" || switchingNetwork

  // Wi-Fi band pinning (`omarchy-network-band` / `omarchy-network-wifi band`).
  property string bandCurrent: ""
  property string bandSelected: "auto"
  property var bandAvailable: []
  property string pendingBand: ""
  readonly property bool bandBusy: pendingBand !== ""
  readonly property string bandEffective: pendingBand !== "" ? pendingBand : bandSelected
  readonly property bool bandPinned: bandEffective !== "auto"
  readonly property bool canSelectBand: (networkKind === "wifi" || bandBusy || switchingNetwork)
    && (bandAvailable.length > 1 || bandPinned)
  readonly property bool bandPillsVisible: canSelectBand && bandPinned
  readonly property string bandSectionTitle: NetworkModel.bandSectionTitle(
    bandEffective,
    bandCurrent,
    translateBandKey,
    Commons.I18n.formatNumber
  )

  // DNS provider selection (`omarchy-dns` + `omarchy-region`).
  property string dnsProvider: "DHCP"
  property string pendingDnsProvider: ""
  property string networkRegion: "global"
  readonly property var dnsProviders: ControlCenterModel.dnsProvidersForRegion(networkRegion)
  readonly property string dnsEffective: pendingDnsProvider !== "" ? pendingDnsProvider : dnsProvider
  readonly property bool netConfigBusy: netConfigActionProc.running

  // Share Wi-Fi QR & Speed Test overlay actions.
  property bool switchingNetwork: false
  readonly property bool canShareWifi: networkKind === "wifi"
    && ControlCenterModel.canShareWifiNetwork(connectedWifiNetwork, [WifiSecurityType.Wpa2Eap, WifiSecurityType.WpaEap])
  readonly property bool canRunSpeedTest: !!networkInfo.iface || networkKind !== "disconnected"

  // Brief click-to-copy confirmation state ("ip" | "gateway" | "").
  property string copiedField: ""

  readonly property bool wifiAvailable: networkManagerAvailable && wifiDevice !== null
  readonly property bool wifiEnabled: wifiAvailable && !!Networking.wifiEnabled
  readonly property bool canToggleWifi: wifiAvailable
  readonly property bool wifiScanning: !!(wifiDevice && wifiDevice.scannerEnabled)

  readonly property string networkKind: ControlCenterModel.networkKindFromDevices(
    !!(ethernetDevice && ethernetDevice.connected),
    !!(connectedWifiNetwork || (wifiDevice && wifiDevice.connected)),
    networkInfo.type || "",
    networkManagerAvailable
  )

  readonly property string connectedSsid: connectedWifiNetwork
    ? (connectedWifiNetwork.name || "")
    : (networkInfo.type === "wifi" ? (networkInfo.ssid || "") : "")

  readonly property int wifiSignalStrength: {
    if (connectedWifiNetwork)
      return NetworkModel.connectedSignalStrength(connectedWifiNetwork.signalStrength, activeApSignal)
    if (networkInfo.signal !== undefined && networkInfo.signal !== "")
      return parseInt(networkInfo.signal, 10)
    return -1
  }

  readonly property string ethernetSpeed: NetworkModel.headerDetail(networkInfo, Commons.I18n.formatNumber)

  readonly property bool connectivityChecksEnabled: networkManagerAvailable
    && Networking.canCheckConnectivity && Networking.connectivityCheckEnabled
  readonly property bool nativeLimited: Networking.connectivity === NetworkConnectivity.Limited
  property bool limitedSettled: false
  onNativeLimitedChanged: if (!nativeLimited) limitedSettled = false
  Timer {
    interval: 2500
    running: root.nativeLimited && !root.limitedSettled
    repeat: false
    onTriggered: root.limitedSettled = true
  }

  readonly property string connectivity: NetworkModel.connectivityState(networkKind, Networking.connectivity, {
    Portal: NetworkConnectivity.Portal,
    Limited: NetworkConnectivity.Limited,
    Full: NetworkConnectivity.Full,
    None: NetworkConnectivity.None
  }, connectivityChecksEnabled, limitedSettled)
  readonly property bool hasCaptivePortal: connectivity === "portal"
  readonly property bool networkLimited: connectivity === "limited"
  readonly property bool networkRestricted: hasCaptivePortal || networkLimited

  readonly property bool needsActiveApSignal: networkKind === "wifi"
    && !(connectedWifiNetwork && connectedWifiNetwork.signalStrength > 0)
  onNetworkKindChanged: {
    if (networkKind !== "wifi") activeApSignal = -1
    Qt.callLater(checkConnectivity)
  }

  function checkConnectivity() {
    if (connectivityChecksEnabled && networkKind !== "disconnected") Networking.checkConnectivity()
  }

  Timer {
    id: connectivityPoll
    interval: 10000
    repeat: true
    running: root.networkRestricted && root.connectivityChecksEnabled
    onTriggered: root.checkConnectivity()
  }

  function translateBandKey(key, fallback) {
    if (key === "network.bandAuto") return tr("cc.wifi.bandAuto", fallback)
    if (key === "network.wifiBand") return tr("cc.wifi.band", fallback)
    if (key === "network.wifiBandCurrent") return tr("cc.wifi.bandCurrent", fallback)
    if (key === "network.bandAutoTooltip") return tr("cc.wifi.bandAutoTooltip", fallback)
    if (key === "network.stayOnBand") return tr("cc.wifi.stayOnBand", fallback)
    return fallback
  }

  function bandLabel(band) {
    return NetworkModel.bandLabel(band, translateBandKey, Commons.I18n.formatNumber)
  }

  function bandTooltip(band) {
    return NetworkModel.bandTooltip(band, translateBandKey, Commons.I18n.formatNumber)
  }

  function formatRate(bytesPerSec) {
    return NetworkModel.formatRate(bytesPerSec, Commons.I18n.formatNumber)
  }

  function formatBytes(bytes) {
    return NetworkModel.formatBytes(bytes, Commons.I18n.formatNumber)
  }

  function formatPingLatency(ms) {
    return NetworkModel.formatPingLatency(ms, hasInternetPing, function(key, fallback) {
      if (key === "network.timeout") return tr("cc.wifi.timeout", fallback)
      return fallback
    }, Commons.I18n.formatNumber)
  }

  function formatPacketLoss(percent) {
    return NetworkModel.formatPacketLoss(percent, hasInternetPing, Commons.I18n.formatNumber)
  }

  function resetNetworkTelemetry() {
    prevRxBytes = 0
    prevTxBytes = 0
    prevSampleTime = 0
    prevIface = ""
    downloadRate = 0
    uploadRate = 0
    pingIface = ""
    routerPingSamples = []
    internetPingSamples = []
    routerPingLatency = -1
    internetPingLatency = -1
    internetPingPacketLoss = 0
    copiedField = ""
  }

  function updateNetworkDetails(raw) {
    var next = NetworkModel.parseKeyValue(raw)
    if (bandBusy && !next.iface) return
    networkInfo = next

    var tState = NetworkModel.throughputState({
      prevIface: prevIface,
      prevRxBytes: prevRxBytes,
      prevTxBytes: prevTxBytes,
      prevSampleTime: prevSampleTime,
      downloadRate: downloadRate,
      uploadRate: uploadRate
    }, next, Date.now() / 1000)
    prevIface = tState.prevIface
    prevRxBytes = tState.prevRxBytes
    prevTxBytes = tState.prevTxBytes
    prevSampleTime = tState.prevSampleTime
    downloadRate = tState.downloadRate
    uploadRate = tState.uploadRate

    var pState = NetworkModel.pingLatencyState({
      pingIface: pingIface,
      routerPingSamples: routerPingSamples,
      internetPingSamples: internetPingSamples
    }, next, pingHistoryWindow, pingAverageWindow)
    pingIface = pState.pingIface
    routerPingSamples = pState.routerPingSamples
    internetPingSamples = pState.internetPingSamples
    routerPingLatency = pState.routerPingLatency
    internetPingLatency = pState.internetPingLatency
    internetPingPacketLoss = pState.internetPingPacketLoss
  }

  function updateBandStatus(raw) {
    var status = NetworkModel.parseBandStatus(raw)
    if ((bandBusy || switchingNetwork) && status.available.length === 0) return
    bandCurrent = status.band
    bandSelected = status.selected
    bandAvailable = status.available
  }

  function updateDnsStatus(raw) {
    var parsed = ControlCenterModel.parseDnsRegionOutput(raw)
    dnsProvider = parsed.dnsProvider
    networkRegion = parsed.region
  }

  function refreshNetworkMeta() {
    if (!netStatusProc.running) netStatusProc.running = true
    if (!dnsProc.running) dnsProc.running = true
    if (!bandProc.running) bandProc.running = true
  }

  function setBand(band) {
    if (!band || netConfigActionProc.running) return
    pendingBand = band
    netConfigActionProc.command = ["omarchy-network-wifi", "band", String(band)]
    netConfigActionProc.running = true
  }

  function toggleBandAuto() {
    if (bandPinned) setBand("auto")
    else if (bandCurrent !== "") setBand(bandCurrent)
    else if (bandAvailable.length > 0) setBand(bandAvailable[0])
  }

  function setDns(provider) {
    if (!provider || netConfigActionProc.running) return
    if (provider === "Custom") {
      Quickshell.execDetached(["omarchy-launch-floating-terminal-with-presentation", "omarchy-dns Custom"])
      close()
      return
    }
    pendingDnsProvider = provider
    netConfigActionProc.command = ["omarchy-dns", String(provider)]
    netConfigActionProc.running = true
  }

  function summonWifiQr() {
    if (!canShareWifi) return
    var iface = networkInfo.type === "wifi" && networkInfo.iface
      ? networkInfo.iface
      : (wifiDevice && wifiDevice.name ? wifiDevice.name : "")
    var ssid = connectedSsid || (networkInfo.type === "wifi" ? (networkInfo.ssid || "") : "")
    var payload = ControlCenterModel.wifiQrSummonPayload("wifi", iface, ssid)
    close()
    Quickshell.execDetached(["omarchy-shell", "shell", "summon", "omarchy.wifiqr", JSON.stringify(payload)])
  }

  function summonSpeedTest() {
    if (!canRunSpeedTest) return
    var payload = ControlCenterModel.speedTestSummonPayload(
      networkKind,
      connectedSsid || networkInfo.ssid || "",
      tr("cc.ethernet", "Ethernet")
    )
    close()
    Quickshell.execDetached(["omarchy-shell", "shell", "summon", "omarchy.speedtest", JSON.stringify(payload)])
  }

  function copyNetworkValue(field, value) {
    if (!value) return
    Quickshell.execDetached(ControlCenterModel.copyClipboardArgs(value))
    copiedField = field
    copiedClearTimer.restart()
  }

  Timer {
    id: copiedClearTimer
    interval: 1500
    repeat: false
    onTriggered: root.copiedField = ""
  }

  readonly property string wifiSubtitle: ControlCenterModel.wifiSubtitle(
    networkKind,
    connectedSsid,
    wifiEnabled,
    wifiAvailable || networkKind === "ethernet",
    tr
  )

  property string wifiActionSsid: ""
  property string wifiActionKind: "" // "connect" | "disconnect" | "forget"
  property string wifiFailureSsid: ""
  property string wifiFailureKind: ""
  property string wifiFailureReason: ""
  readonly property bool wifiBusy: wifiActionKind !== ""
  readonly property string wifiBusyLabel: {
    if (wifiActionKind === "connect") return i18nStrings.t("cc.wifi.connecting")
    if (wifiActionKind === "disconnect") return i18nStrings.t("cc.wifi.disconnecting")
    if (wifiActionKind === "forget") return i18nStrings.t("cc.wifi.forgetting")
    return ""
  }

  property string passwordSsid: ""
  property string passwordText: ""
  property string identityText: ""
  readonly property bool passwordNeedsIdentity: {
    if (passwordSsid === "") return false
    var net = networkForSsid(passwordSsid)
    return !!(net && (net.security === WifiSecurityType.Wpa2Eap || net.security === WifiSecurityType.WpaEap))
  }

  readonly property var connectionFailReasons: ({
    NoSecrets: ConnectionFailReason.NoSecrets,
    WifiAuthTimeout: ConnectionFailReason.WifiAuthTimeout,
    WifiNetworkLost: ConnectionFailReason.WifiNetworkLost,
    WifiClientDisconnected: ConnectionFailReason.WifiClientDisconnected,
    WifiClientFailed: ConnectionFailReason.WifiClientFailed
  })

  function findNetworkDevice(type) {
    var fallback = null
    for (var i = 0; i < networkDevices.length; i++) {
      var d = networkDevices[i]
      if (!d || d.type !== type) continue
      if (d.connected) return d
      if (!fallback) fallback = d
    }
    return fallback
  }

  function findConnectedWifiNetwork() {
    for (var i = 0; i < wifiNetworkObjects.length; i++) {
      if (wifiNetworkObjects[i] && wifiNetworkObjects[i].connected) return wifiNetworkObjects[i]
    }
    return null
  }

  function networkForSsid(ssid) {
    for (var i = 0; i < wifiNetworkObjects.length; i++) {
      var n = wifiNetworkObjects[i]
      if (n && (n.name || "") === ssid) return n
    }
    return null
  }

  function wifiRequiresCredentials(security) {
    return NetworkModel.requiresCredentials(security, WifiSecurityType.Open, WifiSecurityType.Owe)
  }

  function toggleWifi() {
    if (!canToggleWifi) return
    cancelPasswordPrompt()
    Quickshell.execDetached(["omarchy-network-wifi", Networking.wifiEnabled ? "off" : "on"])
  }

  function openCaptivePortal() {
    Quickshell.execDetached(["omarchy-network-captive-portal", NetworkModel.captivePortalUrl])
    close()
  }

  function refreshWifiList() {
    settleWifiAction()
    var rows = []
    for (var i = 0; i < wifiNetworkObjects.length; i++) {
      var r = NetworkModel.wifiRow(wifiNetworkObjects[i])
      if (r && r.ssid !== "") rows.push(r)
    }
    var next = NetworkModel.sortWifiRows(rows, [])
    if (ControlCenterModel.shouldUpdateWifiRows(passwordSsid, next, wifiRows)) {
      wifiRows = next
    }
  }

  onWifiStateKeyChanged: {
    settleWifiAction()
    if (opened && activeView === "wifi") refreshWifiList()
  }
  onWifiDeviceChanged: {
    if (opened && activeView === "wifi") {
      refreshWifiList()
      syncWifiScanner()
    } else {
      releaseWifiScanner()
    }
  }

  function openWifiSibling() {
    if (!bar || typeof bar.moduleWidgets !== "function") return null
    var items = bar.moduleWidgets(moduleName)
    for (var i = 0; i < items.length; i++) {
      if (items[i] && items[i] !== root && items[i].opened === true && items[i].activeView === "wifi")
        return items[i]
    }
    return null
  }

  function syncWifiScanner() {
    var wantScan = opened && activeView === "wifi" && wifiEnabled && wifiDevice !== null
    var nextDevice = wantScan ? wifiDevice : null
    if (scannerDevice && scannerDevice !== nextDevice && !openWifiSibling())
      scannerDevice.scannerEnabled = false
    scannerDevice = nextDevice
    if (scannerDevice && !scannerDevice.scannerEnabled)
      scannerDevice.scannerEnabled = true
  }

  function releaseWifiScanner() {
    if (scannerDevice && !openWifiSibling())
      scannerDevice.scannerEnabled = false
    scannerDevice = null
  }

  function restorePanelFocus() {
    Qt.callLater(function() {
      if (root.opened && panel.loadedContent) panel.loadedContent.forceActiveFocus()
    })
  }

  function cancelPasswordPrompt() {
    var hadPrompt = passwordSsid !== ""
    passwordSsid = ""
    passwordText = ""
    identityText = ""
    if (opened && activeView === "wifi") refreshWifiList()
    if (hadPrompt) restorePanelFocus()
  }

  function openPasswordPrompt(ssid) {
    passwordSsid = ssid
    passwordText = ""
    identityText = ""
  }

  function submitPasswordPrompt() {
    if (!ControlCenterModel.canSubmitWifiPassword(passwordSsid, passwordText, passwordNeedsIdentity, identityText, wifiBusy))
      return
    var ssid = passwordSsid
    var secret = passwordText
    var identity = identityText.trim()
    var enterprise = passwordNeedsIdentity
    passwordSsid = ""
    passwordText = ""
    identityText = ""
    refreshWifiList()
    restorePanelFocus()
    if (enterprise) connectEnterpriseWifi(ssid, identity, secret)
    else connectWifiWithPassphrase(ssid, secret)
  }

  function activateWifiRow(row) {
    if (!row || wifiBusy) return
    if (row.connected) {
      disconnectWifiRow(row.ssid)
      return
    }
    if (wifiRequiresCredentials(row.security) && !row.known) {
      openPasswordPrompt(row.ssid)
      return
    }
    connectWifiDirectly(row.ssid)
  }

  function clearWifiAction() {
    wifiActionTimeout.stop()
    wifiActionFailDelay.stop()
    wifiActionSsid = ""
    wifiActionKind = ""
    switchingNetwork = false
    wifiFailureSsid = ""
    wifiFailureKind = ""
    wifiFailureReason = ""
    if (opened && activeView === "wifi") refreshNetworkMeta()
  }

  function settleWifiAction() {
    if (wifiActionKind === "") return
    var net = networkForSsid(wifiActionSsid)
    if (!net) {
      if (wifiActionKind === "forget") clearWifiAction()
      return
    }
    if (wifiActionKind === "connect" && net.connected) clearWifiAction()
    else if (wifiActionKind === "disconnect" && !net.connected && !net.stateChanging) clearWifiAction()
    else if (wifiActionKind === "forget" && !net.known && !net.stateChanging) clearWifiAction()
  }

  function translateWifiFailure(reason, needsCreds) {
    return NetworkModel.networkFailureReason(reason, needsCreds, connectionFailReasons, function(key, fallback) {
      if (key === "network.passphraseRequired") return i18nStrings.t("cc.wifi.passphraseRequired")
      if (key === "network.wrongPassword") return i18nStrings.t("cc.wifi.wrongPassword")
      if (key === "network.networkLost") return i18nStrings.t("cc.wifi.networkLost")
      if (key === "network.disconnected") return i18nStrings.t("cc.wifi.disconnected")
      if (key === "network.connectionFailed") return i18nStrings.t("cc.wifi.connectionFailed")
      if (key === "network.failedToConnect") return i18nStrings.t("cc.wifi.failedToConnect")
      return fallback
    })
  }

  function failWifiAction(ssid, reason) {
    if (wifiActionKind === "" || wifiActionSsid !== ssid) return
    var net = networkForSsid(ssid)
    var needsCreds = net ? wifiRequiresCredentials(net.security) : false
    var wasConnect = wifiActionKind === "connect"
    wifiActionTimeout.stop()
    wifiActionFailDelay.stop()
    wifiFailureSsid = ssid
    wifiFailureKind = wifiActionKind
    wifiFailureReason = translateWifiFailure(reason, needsCreds)
    wifiActionSsid = ""
    wifiActionKind = ""
    switchingNetwork = false
    if (wasConnect && NetworkModel.shouldRepromptPassphrase(reason, needsCreds, connectionFailReasons))
      openPasswordPrompt(ssid)
    if (opened && activeView === "wifi") refreshWifiList()
  }

  Connections {
    target: root.wifiActionSsid !== "" ? root.networkForSsid(root.wifiActionSsid) : null
    function onConnectionFailed(reason) {
      root.failWifiAction(root.wifiActionSsid, reason)
    }
  }

  function startWifiCli(kind, ssid, command, secret) {
    if (wifiBusy || wifiActionProc.running || !ssid) return
    wifiActionKind = kind
    wifiActionSsid = ssid
    switchingNetwork = kind === "connect" && networkKind !== "disconnected"
    wifiFailureSsid = ""
    wifiFailureKind = ""
    wifiFailureReason = ""
    wifiActionTimeout.restart()

    wifiActionProc.targetSsid = ssid
    wifiActionProc.sendSecret = secret !== undefined
    wifiActionProc.secret = secret !== undefined ? secret : ""
    wifiActionProc.timedOut = false
    wifiActionProc.command = command
    wifiActionProc.running = true
  }

  function connectWifiDirectly(ssid) {
    var iface = wifiDevice && wifiDevice.name ? wifiDevice.name : ""
    startWifiCli("connect", ssid, ControlCenterModel.wifiConnectArgs(ssid, iface, []))
  }

  function connectWifiWithPassphrase(ssid, passphrase) {
    var iface = wifiDevice && wifiDevice.name ? wifiDevice.name : ""
    startWifiCli("connect", ssid, ControlCenterModel.wifiConnectArgs(ssid, iface, ["--password-stdin"]), passphrase)
  }

  function connectEnterpriseWifi(ssid, identity, passphrase) {
    var iface = wifiDevice && wifiDevice.name ? wifiDevice.name : ""
    startWifiCli(
      "connect",
      ssid,
      ControlCenterModel.wifiConnectArgs(ssid, iface, ["--identity", identity, "--password-stdin"]),
      passphrase
    )
  }

  function disconnectWifiRow(ssid) {
    var net = networkForSsid(ssid)
    if (!net || !net.connected) return
    var cmd = wifiDevice && wifiDevice.name
      ? ["omarchy-network-wifi", "disconnect", "--", wifiDevice.name]
      : ["omarchy-network-wifi", "disconnect"]
    startWifiCli("disconnect", ssid, cmd)
  }

  function forgetWifiRow(row) {
    if (!row || !row.ssid) return
    startWifiCli("forget", row.ssid, ["omarchy-network-wifi", "forget", "--ssid", "--", row.ssid])
  }

  // Passphrases always travel over stdin, never argv.
  Process {
    id: wifiActionProc
    property string targetSsid: ""
    property string secret: ""
    property bool sendSecret: false
    property bool timedOut: false
    stdinEnabled: true
    stderr: StdioCollector { id: wifiActionStderr; waitForEnd: true }

    onStarted: {
      if (sendSecret) write(secret + "\n")
      secret = ""
      sendSecret = false
    }

    onExited: function(exitCode) {
      var ssid = targetSsid
      var wasTimedOut = timedOut
      var errText = String(wifiActionStderr.text || "").trim()
      targetSsid = ""
      secret = ""
      sendSecret = false
      timedOut = false
      wifiActionKillFallback.stop()
      if (wasTimedOut) {
        root.failWifiAction(ssid, -1)
        return
      }
      if (exitCode !== 0 && root.wifiActionKind !== "" && root.wifiActionSsid === ssid) {
        wifiActionFailDelay.failedSsid = ssid
        wifiActionFailDelay.failedReason = ControlCenterModel.stderrFailReason(errText, root.connectionFailReasons)
        wifiActionFailDelay.restart()
      } else if (exitCode === 0) {
        root.settleWifiAction()
        if (!netStatusProc.running) netStatusProc.running = true
      }
    }
  }

  Timer {
    id: wifiActionFailDelay
    property string failedSsid: ""
    property int failedReason: -1
    interval: 600
    repeat: false
    onTriggered: root.failWifiAction(failedSsid, failedReason)
  }

  Timer {
    id: wifiActionTimeout
    interval: 35000
    repeat: false
    onTriggered: {
      if (root.wifiActionKind === "") return
      if (wifiActionProc.running) {
        wifiActionProc.timedOut = true
        wifiActionProc.signal(15)
        wifiActionKillFallback.restart()
      } else {
        root.failWifiAction(root.wifiActionSsid, -1)
      }
    }
  }

  Timer {
    id: wifiActionKillFallback
    interval: 8000
    repeat: false
    onTriggered: {
      var ssid = root.wifiActionSsid
      if (wifiActionProc.running) wifiActionProc.running = false
      root.failWifiAction(ssid, -1)
    }
  }

  Process {
    id: netStatusProc
    command: ["omarchy-network-status", "--verbose"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.updateNetworkDetails(text)
    }
  }

  Process {
    id: dnsProc
    command: ["bash", "-c", "omarchy-dns; omarchy-region"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.updateDnsStatus(text)
    }
  }

  Process {
    id: bandProc
    command: ["omarchy-network-band"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.updateBandStatus(text)
    }
  }

  Process {
    id: netConfigActionProc
    onExited: function(exitCode) {
      if (root.pendingDnsProvider !== "") {
        if (exitCode === 0) root.dnsProvider = root.pendingDnsProvider
        root.pendingDnsProvider = ""
      }
      if (root.pendingBand !== "") {
        if (exitCode === 0) root.bandSelected = root.pendingBand
        root.pendingBand = ""
        if (root.opened && root.activeView === "wifi") root.refreshNetworkMeta()
      }
    }
  }

  Process {
    id: activeApSignalProc
    command: ["nmcli", "-t", "-f", "IN-USE,SIGNAL", "device", "wifi", "list", "ifname", root.wifiDevice ? root.wifiDevice.name : "", "--rescan", "no"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.activeApSignal = NetworkModel.parseActiveApSignal(text)
    }
  }

  Timer {
    id: activeApSignalPoll
    interval: 5000
    repeat: true
    triggeredOnStart: true
    running: root.needsActiveApSignal && root.wifiDevice !== null
    onTriggered: if (!activeApSignalProc.running) activeApSignalProc.running = true
  }

  Timer {
    id: netDetailsPoll
    interval: 1500
    repeat: true
    running: root.opened && root.activeView === "wifi"
    onTriggered: if (!netStatusProc.running) netStatusProc.running = true
  }

  Timer {
    id: netBandPoll
    interval: 4000
    repeat: true
    running: root.opened && root.activeView === "wifi"
    onTriggered: if (!bandProc.running) bandProc.running = true
  }

  // =========================================================================
  // BLUETOOTH
  // =========================================================================
  readonly property var btAdapter: Bluetooth.defaultAdapter
  readonly property bool hasBluetoothAdapter: btAdapter !== null
  readonly property bool bluetoothEnabled: !!(btAdapter && btAdapter.enabled)
  readonly property bool bluetoothDiscovering: !!(btAdapter && btAdapter.discovering)
  readonly property var btDevices: Bluetooth.devices ? Bluetooth.devices.values : []
  readonly property var btDeviceGroups: BluetoothModel.deviceLists(btDevices)
  readonly property var btConnectedDevices: btDeviceGroups.connected || []
  readonly property var btKnownDevices: btDeviceGroups.known || []
  readonly property var btDiscoveredDevices: btDeviceGroups.discovered || []
  readonly property int bluetoothConnectedCount: btConnectedDevices.length

  property bool owesDiscoveryStop: false
  property var btPendingActions: ({})
  property var expandedDiscoveryGroups: ({})

  readonly property var connectedRows: {
    var rows = []
    for (var i = 0; i < btConnectedDevices.length; i++)
      rows.push(BluetoothModel.deviceRow(btConnectedDevices[i]))
    return rows
  }

  readonly property var knownRows: {
    var rows = []
    for (var i = 0; i < btKnownDevices.length; i++)
      rows.push(BluetoothModel.deviceRow(btKnownDevices[i]))
    return rows
  }

  readonly property var discoveredRows: {
    if (!btAdapter || !btAdapter.discovering) return []
    return BluetoothModel.discoveryRows(btDiscoveredDevices, expandedDiscoveryGroups, "")
  }

  readonly property string bluetoothSubtitle: {
    var names = []
    for (var i = 0; i < connectedRows.length; i++)
      names.push(BluetoothModel.deviceLabel(connectedRows[i]))
    return ControlCenterModel.bluetoothSubtitle(
      hasBluetoothAdapter,
      bluetoothEnabled,
      names,
      tr,
      function(key, count) { return i18nStrings.tn(key, count) },
      Commons.I18n.formatNumber
    )
  }

  function btDeviceFor(row) {
    var key = BluetoothModel.rowKey(row)
    if (!key) return null
    for (var i = 0; i < btDevices.length; i++) {
      var d = btDevices[i]
      if (d && BluetoothModel.rowKey(d) === key) return d
    }
    return null
  }

  function toggleBluetooth() {
    if (!btAdapter) return
    Quickshell.execDetached(["omarchy-bluetooth", btAdapter.enabled ? "off" : "on"])
  }

  function btPendingAction(address) {
    return BluetoothModel.pendingAction(btPendingActions, address)
  }

  function btPendingLabel(action) {
    if (action === "connecting") return i18nStrings.t("cc.bt.connecting")
    if (action === "disconnecting") return i18nStrings.t("cc.bt.disconnecting")
    if (action === "forgetting") return i18nStrings.t("cc.bt.forgetting")
    return ""
  }

  function setBtPendingAction(address, action) {
    if (!address) return
    btPendingActions = BluetoothModel.withPendingAction(btPendingActions, address, action)
    if (action) btPendingTimeout.restart()
  }

  function connectBluetoothRow(row) {
    var dev = btDeviceFor(row)
    if (!dev || !dev.address || dev.connected) return
    var action = (dev.paired || dev.bonded || dev.trusted) ? "connect" : "pair"
    setBtPendingAction(dev.address, "connecting")
    Quickshell.execDetached(ControlCenterModel.bluetoothDeviceArgs(action, dev.address))
  }

  function disconnectBluetoothRow(row) {
    var dev = btDeviceFor(row)
    if (!dev || !dev.address || !dev.connected) return
    setBtPendingAction(dev.address, "disconnecting")
    if (dev.disconnect) dev.disconnect()
    Quickshell.execDetached(ControlCenterModel.bluetoothDeviceArgs("disconnect", dev.address))
  }

  function forgetBluetoothRow(row) {
    var dev = btDeviceFor(row)
    if (!dev || !dev.address) return
    setBtPendingAction(dev.address, "forgetting")
    Quickshell.execDetached(ControlCenterModel.bluetoothDeviceArgs("forget", dev.address))
  }

  function toggleDiscoveryGroup(groupKey) {
    var next = BluetoothModel.cloneMap(expandedDiscoveryGroups)
    next[groupKey] = !next[groupKey]
    expandedDiscoveryGroups = next
  }

  function syncBtPendingActions() {
    var next = BluetoothModel.cloneMap(btPendingActions)
    var changed = false
    for (var address in next) {
      var action = next[address]
      var found = null
      for (var i = 0; i < btDevices.length; i++) {
        if (btDevices[i] && btDevices[i].address === address) {
          found = btDevices[i]
          break
        }
      }
      if ((action === "connecting" && found && found.connected)
          || (action === "disconnecting" && found && !found.connected)
          || (action === "forgetting" && (!found || (!found.paired && !found.bonded && !found.trusted)))) {
        delete next[address]
        changed = true
      }
    }
    if (changed) btPendingActions = next
  }

  onBtDeviceGroupsChanged: Qt.callLater(syncBtPendingActions)

  Timer {
    id: btPendingTimeout
    interval: 15000
    repeat: false
    onTriggered: root.btPendingActions = ({})
  }

  // Only scan Bluetooth while the user is actually inside the Bluetooth sub-view.
  readonly property bool wantBluetoothDiscovery: opened && activeView === "bluetooth"

  function openBluetoothSibling() {
    if (!bar || typeof bar.moduleWidgets !== "function") return null
    var items = bar.moduleWidgets(moduleName)
    for (var i = 0; i < items.length; i++) {
      if (items[i] && items[i] !== root && items[i].wantBluetoothDiscovery === true)
        return items[i]
    }
    return null
  }

  Connections {
    target: root.btAdapter
    function onDiscoveringChanged() {
      if (root.btAdapter && !root.btAdapter.discovering) root.owesDiscoveryStop = false
    }
  }

  Timer {
    id: btDiscoveryRetry
    interval: 1000
    repeat: true
    triggeredOnStart: true
    running: root.wantBluetoothDiscovery && root.btAdapter !== null && root.btAdapter.enabled && !root.btAdapter.discovering
    onTriggered: {
      root.owesDiscoveryStop = true
      root.btAdapter.discovering = true
    }
  }

  Timer {
    id: btDiscoveryStop
    interval: 1000
    repeat: true
    property int attempts: 0
    running: ControlCenterModel.shouldStopBluetoothDiscovery(
      root.wantBluetoothDiscovery,
      root.owesDiscoveryStop,
      root.btAdapter !== null && root.btAdapter.discovering === true,
      false
    )
    onRunningChanged: if (running) attempts = 0
    onTriggered: {
      var sibling = root.openBluetoothSibling()
      if (sibling) {
        sibling.owesDiscoveryStop = true
        root.owesDiscoveryStop = false
        return
      }
      if (!root.btAdapter || !root.btAdapter.discovering) {
        root.owesDiscoveryStop = false
        return
      }
      attempts++
      root.btAdapter.discovering = false
      if (attempts >= 5) root.owesDiscoveryStop = false
    }
  }

  // =========================================================================
  // AUDIO (PipeWire Output & Input)
  // =========================================================================
  readonly property var sink: Pipewire.defaultAudioSink
  readonly property var source: Pipewire.defaultAudioSource
  readonly property var pwNodes: Pipewire.nodes ? Pipewire.nodes.values : []

  readonly property var pwNodeNames: {
    var names = []
    for (var i = 0; i < pwNodes.length; i++)
      if (pwNodes[i] && pwNodes[i].name) names.push(String(pwNodes[i].name))
    return names
  }

  function platformHides(node) {
    return !!node && AudioNodes.platformHides(node.name, pwNodeNames)
  }

  readonly property var candidateSinks: {
    var list = []
    for (var i = 0; i < pwNodes.length; i++) {
      var n = pwNodes[i]
      if (!n || !n.isSink || n.isStream || platformHides(n)) continue
      list.push(n)
    }
    return list
  }

  readonly property var candidateSources: {
    var list = []
    for (var i = 0; i < pwNodes.length; i++) {
      var n = pwNodes[i]
      if (!n || n.isSink || n.isStream) continue
      if (!AudioModel.isAudioSource(n) && !AudioModel.isUntypedSource(n, sourceAvailability)) continue
      if ((n.name || "") === "quickshell" || platformHides(n)) continue
      list.push(n)
    }
    return list
  }

  PwObjectTracker { objects: root.candidateSinks }
  PwObjectTracker { objects: root.candidateSources }

  property var sinkAvailability: ({})
  property var sourceAvailability: ({})
  property var cachedAudioSinks: []
  property var cachedAudioSources: []
  property var displayAudioSinks: []
  property var displayAudioSources: []

  readonly property var rawAudioSinks: AudioModel.availableDevices(candidateSinks, sinkAvailability, sink)
  readonly property var rawAudioSources: AudioModel.availableDevices(candidateSources, sourceAvailability, source)
  readonly property var audioSinks: rawAudioSinks.length > 0 ? rawAudioSinks : cachedAudioSinks
  readonly property var audioSources: rawAudioSources.length > 0 ? rawAudioSources : cachedAudioSources

  onRawAudioSinksChanged: if (rawAudioSinks.length > 0) cachedAudioSinks = rawAudioSinks
  onRawAudioSourcesChanged: if (rawAudioSources.length > 0) cachedAudioSources = rawAudioSources
  onAudioSinksChanged: if (opened) audioModelRefreshTimer.restart()
  onAudioSourcesChanged: if (opened) audioModelRefreshTimer.restart()

  property string volumeSinkName: ""
  property bool volumeSinkStale: false
  property int volumeSinkGeneration: 0
  property int volumeSinkRequest: -1
  property real wheelAccumulator: 0

  readonly property var volumeSink: {
    if (volumeSinkName === "" || !sink) return sink
    if (volumeSinkName === String(sink.name)) return sink
    for (var i = 0; i < pwNodes.length; i++) {
      var n = pwNodes[i]
      if (n && n.isSink && !n.isStream && String(n.name) === volumeSinkName && n.audio)
        return n
    }
    return sink
  }

  readonly property bool hasOutput: !!(volumeSink && volumeSink.audio)
  readonly property real outputVolume: hasOutput ? volumeSink.audio.volume : 0
  readonly property bool outputMuted: hasOutput ? volumeSink.audio.muted : false
  readonly property bool outputIsHeadphones: !!(sink && AudioModel.isHeadphones(sink))

  readonly property bool inputViaWpctl: UntypedInput.active
  readonly property bool hasInput: !!(source && source.audio) || (inputViaWpctl && UntypedInput.known)
  readonly property real inputVolume: inputViaWpctl
    ? UntypedInput.volume
    : (source && source.audio ? source.audio.volume : 0)
  readonly property bool inputMuted: inputViaWpctl
    ? UntypedInput.muted
    : (source && source.audio ? source.audio.muted : false)

  readonly property string audioSubtitle: ControlCenterModel.audioSubtitle(
    hasOutput,
    sink ? AudioModel.nodeLabel(sink, tr) : "",
    outputMuted,
    tr
  )

  function nodeFor(row) {
    if (!row) return null
    for (var i = 0; i < pwNodes.length; i++) {
      var n = pwNodes[i]
      if (n && n.id === row.id && String(n.name || "") === row.name) return n
    }
    return null
  }

  function sinkRowInfo(row) {
    var node = nodeFor(row)
    return {
      label: node ? AudioModel.nodeLabel(node, tr) : i18nStrings.t("cc.unknownDevice"),
      glyph: AudioModel.sinkGlyph(node),
      selected: !!(node && sink && node.id === sink.id)
    }
  }

  function sourceRowInfo(row) {
    var node = nodeFor(row)
    return {
      label: node ? AudioModel.nodeLabel(node, tr) : i18nStrings.t("cc.unknownDevice"),
      glyph: AudioModel.sourceGlyph(node),
      selected: !!(node && source && node.id === source.id)
    }
  }

  function refreshDisplayAudioModels() {
    if (!opened) {
      displayAudioSinks = []
      displayAudioSources = []
      return
    }
    displayAudioSinks = AudioModel.rowSnapshot(audioSinks)
    displayAudioSources = AudioModel.rowSnapshot(audioSources)
  }

  function setOutputVolume(v) {
    if (!volumeSink || !volumeSink.audio) return
    volumeSink.audio.volume = Math.max(0, Math.min(1, v))
  }

  function toggleOutputMute() {
    if (volumeSink && volumeSink.audio) volumeSink.audio.muted = !volumeSink.audio.muted
  }

  function setInputVolume(v) {
    if (inputViaWpctl) {
      UntypedInput.setVolume(v)
      return
    }
    if (!source || !source.audio) return
    source.audio.volume = Math.max(0, Math.min(1, v))
  }

  function toggleInputMute() {
    if (inputViaWpctl) {
      if (UntypedInput.known) UntypedInput.setMuted(!UntypedInput.muted)
    } else if (source && source.audio) {
      source.audio.muted = !source.audio.muted
    }
  }

  function selectOutputRow(row) {
    var node = nodeFor(row)
    if (!node) return
    Pipewire.preferredDefaultAudioSink = node
    if (node.id !== undefined && node.name) {
      Quickshell.execDetached(["omarchy-audio-output-set-default", String(node.id), String(node.name)])
    }
  }

  function selectInputRow(row) {
    var node = nodeFor(row)
    if (!node) return
    if (node.audio) Pipewire.preferredDefaultAudioSource = node
    if (node.id !== undefined && node.name) {
      Quickshell.execDetached(["omarchy-audio-input-set-default", String(node.id), String(node.name)])
    }
  }

  function resolveVolumeSink() {
    volumeSinkGeneration++
    if (!sink || !sink.name) {
      volumeSinkName = ""
      return
    }
    if (volumeSinkProc.running) {
      volumeSinkStale = true
      return
    }
    volumeSinkRequest = volumeSinkGeneration
    volumeSinkProc.running = true
  }

  function refreshAudioAvailability() {
    if (!sinkAvailabilityProc.running) sinkAvailabilityProc.running = true
    if (!sourceAvailabilityProc.running) sourceAvailabilityProc.running = true
  }

  onSinkChanged: resolveVolumeSink()
  onPwNodesChanged: volumeSinkResolveTimer.restart()

  Connections {
    target: Pipewire.linkGroups
    function onValuesChanged() { volumeSinkResolveTimer.restart() }
  }

  Process {
    id: sinkAvailabilityProc
    command: ["omarchy-audio-sink-availability"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.sinkAvailability = AudioModel.parseSinkAvailability(text)
    }
  }

  Process {
    id: sourceAvailabilityProc
    command: ["omarchy-audio-sink-availability", "sources"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.sourceAvailability = AudioModel.parseSinkAvailability(text)
    }
  }

  Process {
    id: volumeSinkProc
    command: ["omarchy-audio-output-sink"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        if (root.volumeSinkRequest === root.volumeSinkGeneration)
          root.volumeSinkName = String(text).trim()
      }
    }
    onExited: {
      if (!root.volumeSinkStale) return
      root.volumeSinkStale = false
      Qt.callLater(root.resolveVolumeSink)
    }
  }

  Timer {
    id: volumeSinkResolveTimer
    interval: 500
    repeat: false
    onTriggered: root.resolveVolumeSink()
  }

  Timer {
    id: audioModelRefreshTimer
    interval: 75
    repeat: false
    onTriggered: root.refreshDisplayAudioModels()
  }

  Timer {
    interval: 5000
    running: root.opened && root.activeView === "audio"
    repeat: true
    onTriggered: root.refreshAudioAvailability()
  }

  // =========================================================================
  // LIFECYCLE & IPC
  // =========================================================================
  onOpenedChanged: {
    if (opened) {
      activeView = "home"
      expandedDiscoveryGroups = ({})
      if (!netStatusProc.running) netStatusProc.running = true
      refreshWifiList()
      refreshAudioAvailability()
      resolveVolumeSink()
      refreshDisplayAudioModels()
    } else {
      cancelPasswordPrompt()
      resetNetworkTelemetry()
      if (!panel.visible) releaseWifiScanner()
      audioModelRefreshTimer.stop()
      displayAudioSinks = []
      displayAudioSources = []
    }
  }

  onPreviewOpenChanged: {
    if (previewOpen) open()
    else close()
  }

  Component.onCompleted: {
    resolveVolumeSink()
    if (!netStatusProc.running) netStatusProc.running = true
  }

  Component.onDestruction: {
    releaseWifiScanner()
    if (owesDiscoveryStop && btAdapter && btAdapter.discovering) {
      var sibling = openBluetoothSibling()
      if (sibling) sibling.owesDiscoveryStop = true
      else btAdapter.discovering = false
    }
  }

  ShellIpc {
    target: root.ipcTarget
    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.toggle() }
    function view(name: string): void {
      if (!root.opened) root.open()
      root.openView(name)
    }
  }

  // =========================================================================
  // BAR TRIGGER & POPUP
  // =========================================================================
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    labelVisible: false
    hasVisualContent: true
    fixedWidth: vertical ? -1 : Style.bar.iconSlot
    fixedHeight: vertical ? Style.bar.iconSlot : -1
    active: root.hasCaptivePortal
    tooltipText: ControlCenterModel.neutralizeMarkup(i18nStrings.t("cc.title"))

    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton)
        Quickshell.execDetached(["omarchy-audio-output-volume", "mute-toggle"])
      else
        root.toggle()
    }

    onWheelMoved: function(delta) {
      if (!root.hasOutput) return
      var wheel = Util.wheelSteps(root.wheelAccumulator, delta)
      root.wheelAccumulator = wheel.remainder
      if (wheel.steps === 0) return
      var step = wheel.steps * 5
      var arg = step > 0 ? ("+" + String(step)) : String(step)
      Quickshell.execDetached(["omarchy-audio-output-volume", arg])
    }

    MacControlCenterIcon {
      anchors.centerIn: parent
      scale: button.pressScale
      active: root.opened
      color: button.active && button.useActiveColor ? button.activeColor : button.foreground
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(root.activeView === "wifi" ? 392 : 316))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    onVisibleChanged: {
      if (!visible && !root.opened) root.releaseWifiScanner()
    }

    content: FocusScope {
      id: contentScope
      anchors.fill: parent
      implicitHeight: viewHost.implicitHeight

      Keys.onEscapePressed: function(event) {
        event.accepted = true
        root.handleEscape()
      }

      Item {
        id: viewHost
        width: parent.width
        implicitHeight: activeItem ? activeItem.implicitHeight : Style.space(120)

        readonly property Item activeItem: {
          if (root.activeView === "wifi") return wifiView
          if (root.activeView === "bluetooth") return bluetoothView
          if (root.activeView === "audio") return audioView
          return homeView
        }

        HomeView {
          id: homeView
          width: parent.width
          visible: root.activeView === "home"
          opacity: visible ? 1 : 0
          controller: root
          strings: i18nStrings
          Behavior on opacity { NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
        }

        WifiView {
          id: wifiView
          width: parent.width
          visible: root.activeView === "wifi"
          opacity: visible ? 1 : 0
          controller: root
          strings: i18nStrings
          Behavior on opacity { NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
        }

        BluetoothView {
          id: bluetoothView
          width: parent.width
          visible: root.activeView === "bluetooth"
          opacity: visible ? 1 : 0
          controller: root
          strings: i18nStrings
          Behavior on opacity { NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
        }

        AudioView {
          id: audioView
          width: parent.width
          visible: root.activeView === "audio"
          opacity: visible ? 1 : 0
          controller: root
          strings: i18nStrings
          Behavior on opacity { NumberAnimation { duration: Style.duration(140); easing.type: Easing.OutCubic } }
        }
      }
    }
  }
}
