import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Notifications
import Quickshell.Services.Pam
import Quickshell.Services.SystemTray
import Quickshell.Wayland

ShellRoot {
    id: root

    property bool panelTop: false
    property bool darkTheme: true
    property bool roundedCorners: true
    property bool panelTransparent: false
    property var customTheme: ({})
    readonly property var theme: ({
        barBg: customTheme.barBg || (darkTheme ? (panelTransparent ? "#cc141418" : "#141418") : (panelTransparent ? "#ccf4f4f7" : "#f4f4f7")),
        surface: customTheme.surface || (darkTheme ? "#1c1c22" : "#ffffff"),
        surfaceElevated: customTheme.surfaceElevated || (darkTheme ? "#22222a" : "#ebebf0"),
        surfaceHover: customTheme.surfaceHover || (darkTheme ? "#2e2e38" : "#e0e0e8"),
        accent: customTheme.accent || (darkTheme ? "#5b8af5" : "#3b6ee8"),
        text: customTheme.text || (darkTheme ? "#f2f2f5" : "#18181c"),
        textMuted: customTheme.textMuted || (darkTheme ? "#a0a0ad" : "#60606e"),
        border: customTheme.border || (darkTheme ? "#2e2e38" : "#d8d8e2")
    })
    readonly property var primaryScreen: Quickshell.screens.length > 0 ? Quickshell.screens[0] : null
    property bool surfaceRecovering: false
    property bool sessionLocked: false
    property bool menuOpen: false
    property bool alertsOpen: false
    property bool calendarOpen: false
    property bool desktopProcessReady: false
    property bool desktopReadyTimedOut: false
    readonly property bool desktopReady: desktopReadyTimedOut || (desktopProcessReady && initialStatusLoaded && initialSnapshotLoaded && Quickshell.screens.length > 0 && (!dockVisible || redbeanDock.visible))
    property bool osdVisible: false
    property bool caffeineActive: false
    property bool gameMode: false
    property bool nightLightActive: false
    property bool wifiEnabled: true
    property bool btEnabled: true
    property bool dockVisible: true
    property bool dockHovered: false
    property int battery: -1
    property string netName: ""
    property var toastNotification: null
    property string mode: "windows"
    property string category: "All apps"
    property string query: ""
    property var pins: []
    property var results: []
    property string clock: "--:--"
    property string workspace: "WS -"
    property int volume: -1
    property bool muted: false
    property int memPercent: -1
    property bool quickSettingsOpen: false
    property int brightnessPercent: 100
    property int micVolume: 100
    property bool micMuted: false
    property bool clipboardMode: false
    property var clipboardHistory: []
    property int dockIconSize: 32
    property bool dockMagnify: true
    property bool dockAutoHide: true
    property var hoveredDockItem: null
    readonly property var hoveredDockToplevels: (dockVisible && hoveredDockItem && hoveredDockItem.id)
        ? toplevelsForApp(hoveredDockItem.id)
        : []
    property bool dockPreviewHovered: false
    property bool dockEdgeRevealed: false
    property string message: "Ready"
    property int selectedIndex: 0
    property var actionQueue: []
    property var activeAction: null
    property string snapshotQuery: ""
    property string snapshotCategory: ""
    property bool snapshotPending: false
    property bool initialSnapshotLoaded: false
    property bool initialStatusLoaded: false
    property bool launchingApp: false
    property int launchStartToplevelCount: 0
    readonly property int currentToplevelCount: ToplevelManager.toplevels.values.length
    readonly property bool showBusyCursor: !desktopReady || launchingApp
    onCurrentToplevelCountChanged: {
        if (launchingApp && currentToplevelCount > launchStartToplevelCount) {
            launchingApp = false
            launchCursorTimer.stop()
        }
    }
    readonly property int panelHeight: 52
    readonly property var categories: ["All apps", "Internet", "Office", "Graphics", "Media", "System", "Utilities"]
    readonly property var commands: ({
        "lock": "session.lock", "logout": "session.logout", "shutdown": "session.shutdown",
        "restart": "session.restart", "volume up": "audio.volume_up",
        "volume down": "audio.volume_down", "mute": "audio.toggle_mute",
        "brightness up": "display.brightness_up", "brightness down": "display.brightness_down",
        "network": "system.network", "bluetooth": "system.bluetooth",
        "audio": "system.audio", "packages": "system.packages",
        "control center": "system.controls", "notifications": "notifications.open"
    })
    readonly property var quickActions: [
        { label: "Volume −", id: "audio.volume_down" }, { label: "Volume +", id: "audio.volume_up" },
        { label: "Mute", id: "audio.toggle_mute" }, { label: "Bright −", id: "display.brightness_down" },
        { label: "Bright +", id: "display.brightness_up" }, { label: "Network", id: "system.network" },
        { label: "Bluetooth", id: "system.bluetooth" }, { label: "Audio", id: "system.audio" },
        { label: "Packages", id: "system.packages" }, { label: "Controls", id: "system.controls" }
    ]

    function applyStatusJson(raw) {
        if (!raw || raw.trim().length === 0) return
        root.initialStatusLoaded = true
        try {
            var state = JSON.parse(raw)
            if (state.clock !== undefined) root.clock = String(state.clock || "--:--")
            if (state.workspace !== undefined) root.workspace = String(state.workspace || "WS -")
            if (state.volume !== undefined) root.volume = Number(state.volume)
            if (state.muted !== undefined) root.muted = state.muted === true
        } catch (error) { root.message = "Status unavailable" }
    }
    function requestSnapshot() { snapshotPending = true; snapshotDelay.restart() }
    function refreshStatus() {
        memFile.reload()
        if (statusDaemon.running) {
            statusDaemon.write("status\n")
        } else if (!statusProcess.running) {
            statusProcess.exec(["/usr/bin/redbeanctl", "status"])
        }
    }
    function runNextAction() {
        if (actionProcess.running || actionQueue.length === 0) return
        activeAction = actionQueue.shift()
        if (activeAction.argv[0] === "action" &&
            (activeAction.argv[1] === "app.launch" || activeAction.argv[1] === "settings.open" ||
             activeAction.argv[1] === "launcher.files" || activeAction.argv[1] === "file.open")) {
            Quickshell.execDetached(["/usr/bin/redbeanctl"].concat(activeAction.argv))
            if (activeAction.close) menuOpen = false
            runNextAction()
            return
        }
        actionProcess.exec(["/usr/bin/redbeanctl"].concat(activeAction.argv))
    }
    function runAction(id, argument, closeMenu, refresh) {
        if (id === "session.lock") {
            menuOpen = false
            quickSettingsOpen = false
            calendarOpen = false
            sessionLocked = true
            return
        }
        if (id.indexOf("app.") === 0 || id.indexOf("file.") === 0 ||
            id.indexOf("settings.") === 0 || id.indexOf("launcher.") === 0 ||
            id.indexOf("system.") === 0) {
            launchStartToplevelCount = ToplevelManager.toplevels.values.length
            launchingApp = true
            launchCursorTimer.restart()
        }
        actionQueue.push({ argv: argument === undefined ? ["action", id] : ["action", id, String(argument)],
                           close: closeMenu === true, refresh: refresh === true })
        runNextAction()
    }
    function changeMode() {
        actionQueue.push({ argv: ["mode", mode === "windows" ? "flow" : "windows"], refresh: true })
        runNextAction()
    }
    function togglePin(id) {
        actionQueue.push({ argv: ["pin", id], refresh: true })
        runNextAction()
    }
    function openResult(item) {
        if (!item) return
        var kind = String(item.kind).toLowerCase()
        if (kind === "file") runAction("file.open", item.id, true)
        else if (kind === "setting" || kind === "settings") runAction("settings.open", item.id, true)
        else runAction("app.launch", item.id, true)
    }
    function launchFirst() {
        var command = commands[query.trim().toLowerCase()]
        if (command) {
            if (command === "notifications.open") {
                alertsOpen = true
            } else {
                runAction(command)
            }
        } else if (results.length > 0) {
            openResult(results[Math.min(selectedIndex, results.length - 1)])
        }
    }
    function toggleMenu(showAlerts) {
        if (!menuOpen) {
            alertsOpen = showAlerts === true
            menuOpen = true
            requestSnapshot()
        } else if (showAlerts === true && !alertsOpen) {
            alertsOpen = true
        } else {
            menuOpen = false
        }
    }
    function pinLabel(id) {
        if (id === "pcmanfm-qt.desktop" || id === "pcmanfm.desktop") return "Files"
        if (id === "org.dinx.Deetty.desktop" || id === "qhostty.desktop" || id === "qterminal.desktop") return "Terminal"
        if (id === "firefox.desktop") return "Browser"
        if (id === "org.dinx.Dintor.desktop") return "Editor"
        if (id === "octopi.desktop") return "Packages"
        if (id === "dinxpanel.desktop") return "Controls"
        return id.replace(/\.desktop$/, "")
    }
    function normalizeAppId(raw) {
        return (raw || "").replace(/\.desktop$/i, "").trim().toLowerCase()
    }
    function appIdMatches(a, b) {
        var na = normalizeAppId(a)
        var nb = normalizeAppId(b)
        if (!na || !nb) return false
        if (na === nb) return true
        var sa = na.split(".").pop()
        var sb = nb.split(".").pop()
        if (sa && sb && sa === sb) return true
        if (sa.length >= 3 && sb.length >= 3 && (sa.indexOf(sb) >= 0 || sb.indexOf(sa) >= 0)) return true
        return false
    }
    function toplevelsForApp(appId) {
        var matched = []
        var list = ToplevelManager.toplevels.values
        for (var i = 0; i < list.length; i++) {
            var tl = list[i]
            if (tl && appIdMatches(tl.appId, appId))
                matched.push(tl)
        }
        return matched
    }
    function unpinnedRunningApps() {
        var list = ToplevelManager.toplevels.values
        var groups = []
        for (var i = 0; i < list.length; i++) {
            var tl = list[i]
            var rawId = tl && tl.appId ? String(tl.appId) : ""
            var norm = normalizeAppId(rawId)
            if (!norm) continue
            var isPinned = false
            for (var p = 0; p < root.pins.length; p++) {
                if (appIdMatches(root.pins[p], rawId)) {
                    isPinned = true
                    break
                }
            }
            if (isPinned) continue
            var existing = null
            for (var g = 0; g < groups.length; g++) {
                if (appIdMatches(groups[g].appId, rawId)) {
                    existing = groups[g]
                    break
                }
            }
            if (existing) {
                existing.toplevels.push(tl)
            } else {
                var entry = DesktopEntries.byId(rawId) || DesktopEntries.byId(norm)
                var iconName = entry && entry.icon ? entry.icon : norm
                var label = entry && entry.name ? entry.name : (tl.title || rawId)
                groups.push({
                    appId: rawId,
                    desktopId: entry && entry.id ? (entry.id.endsWith(".desktop") ? entry.id : entry.id + ".desktop") : "",
                    title: label,
                    icon: iconName,
                    toplevels: [tl]
                })
            }
        }
        return groups
    }
    function activateOrLaunchDockApp(desktopId, appId) {
        var matched = toplevelsForApp(appId || desktopId)
        if (matched.length > 0) {
            var activeIdx = -1
            for (var i = 0; i < matched.length; i++) {
                if (matched[i].activated) {
                    activeIdx = i
                    break
                }
            }
            if (matched.length === 1) {
                if (matched[0].activated) {
                    matched[0].minimized = !matched[0].minimized
                } else {
                    if (matched[0].minimized) matched[0].minimized = false
                    matched[0].activate()
                }
            } else {
                var nextTl = matched[(activeIdx + 1) % matched.length]
                if (nextTl.minimized) nextTl.minimized = false
                nextTl.activate()
            }
            root.hoveredDockItem = null
        } else if (desktopId) {
            root.runAction("app.launch", desktopId)
        }
    }
    function scheduleDockPreviewHide() { dockPreviewHideTimer.restart() }
    function cancelDockPreviewHide() { dockPreviewHideTimer.stop() }
    function scheduleDockAutoHide() { dockAutoHideTimer.restart() }
    function cancelDockAutoHide() { dockAutoHideTimer.stop() }

    Component.onCompleted: { requestSnapshot(); refreshStatus() }
    onQueryChanged: { selectedIndex = 0; requestSnapshot() }
    onCategoryChanged: { selectedIndex = 0; requestSnapshot() }
    onMenuOpenChanged: if (menuOpen) { hoveredDockItem = null; dockPreviewHovered = false }
    onDockVisibleChanged: if (!dockVisible) { hoveredDockItem = null; dockPreviewHovered = false; dockEdgeRevealed = false }
    onPrimaryScreenChanged: {
        if (primaryScreen !== null) {
            surfaceRecovering = true
            surfaceRecoveryTimer.restart()
        }
    }

    Timer {
        id: surfaceRecoveryTimer
        interval: 80
        onTriggered: {
            root.surfaceRecovering = false
            root.refreshStatus()
        }
    }
    Timer {
        id: dockPreviewHideTimer
        interval: 220
        onTriggered: {
            if (!root.dockPreviewHovered)
                root.hoveredDockItem = null
        }
    }
    Timer {
        id: dockAutoHideTimer
        interval: 450
        onTriggered: {
            if (!root.dockHovered && !root.dockPreviewHovered)
                root.dockEdgeRevealed = false
        }
    }

    Timer {
        id: snapshotDelay
        interval: 150
        onTriggered: {
            if (snapshotProcess.running) return
            root.snapshotPending = false
            root.snapshotQuery = root.query
            root.snapshotCategory = root.mode === "flow" ? "All apps" : root.category
            snapshotProcess.exec(["/usr/bin/redbeanctl", "snapshot", root.snapshotQuery,
                                  root.snapshotCategory, "200"])
        }
    }
    Timer {
        id: launchCursorTimer
        interval: 4000
        onTriggered: root.launchingApp = false
    }
    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: root.refreshStatus()
    }
    Process {
        id: snapshotProcess
        stdout: StdioCollector { id: snapshotOutput }
        onExited: (code, status) => {
            if (code === 0) {
                try {
                    var state = JSON.parse(snapshotOutput.text)
                    if (state.mode === "windows" || state.mode === "flow") root.mode = state.mode
                    root.panelTop = state.panelTop === true
                    if (state.darkTheme !== undefined) root.darkTheme = state.darkTheme === true
                    if (state.roundedCorners !== undefined) root.roundedCorners = state.roundedCorners === true
                    root.pins = Array.isArray(state.pins) ? state.pins : []
                    if (root.snapshotQuery === root.query &&
                        root.snapshotCategory === (root.mode === "flow" ? "All apps" : root.category)) {
                        root.results = Array.isArray(state.results) ? state.results : []
                        root.selectedIndex = Math.min(root.selectedIndex, Math.max(0, root.results.length - 1))
                    }
                } catch (error) { root.message = "Unable to read launcher data" }
            } else root.message = "Launcher data unavailable"
            root.initialSnapshotLoaded = true
            if (root.snapshotPending || root.snapshotQuery !== root.query ||
                root.snapshotCategory !== (root.mode === "flow" ? "All apps" : root.category))
                Qt.callLater(root.requestSnapshot)
        }
    }
    // Persistent NDJSON status daemon (eliminates 5s redbeanctl fork+exec churn)
    Process {
        id: statusDaemon
        command: ["/usr/bin/redbeanctl", "serve"]
        running: true
        stdinEnabled: true
        stdout: SplitParser {
            onRead: data => root.applyStatusJson(data)
        }
    }
    Process {
        id: statusProcess
        stdout: StdioCollector { id: statusOutput }
        onExited: (code, status) => {
            root.initialStatusLoaded = true
            if (code !== 0) return
            root.applyStatusJson(statusOutput.text)
        }
    }
    Process {
        id: actionProcess
        stdout: StdioCollector { id: actionOutput }
        onExited: (code, status) => {
            var ok = false
            try {
                var response = JSON.parse(actionOutput.text)
                ok = code === 0 && response.ok === true
                root.message = String(response.status || (ok ? "Done" : "Action unavailable"))
            } catch (error) { root.message = "Action unavailable" }
            if (ok && root.activeAction && root.activeAction.close) root.menuOpen = false
            if (root.activeAction && root.activeAction.refresh) root.requestSnapshot()
            root.refreshStatus()
            root.activeAction = null
            Qt.callLater(root.runNextAction)
        }
    }

    FileView {
        id: memFile
        path: "/proc/meminfo"
        onLoaded: {
            var txt = text()
            var totalM = txt.match(/MemTotal:\s+(\d+)/)
            var availM = txt.match(/MemAvailable:\s+(\d+)/)
            if (totalM && availM) {
                var total = Number(totalM[1])
                var avail = Number(availM[1])
                if (total > 0) root.memPercent = Math.round(((total - avail) * 100) / total)
            }
        }
    }
    FileView {
        id: themeFile
        path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/dinx/theme.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                var parsed = JSON.parse(text())
                if (parsed && typeof parsed === "object") root.customTheme = parsed
            } catch (e) {}
        }
    }
    // Live hot-reload of appearance.json (Aqueous validated-snapshot pattern)
    FileView {
        id: appearanceFile
        path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/dinx/appearance.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                var a = JSON.parse(text())
                if (!a || typeof a !== "object") return
                if (a.bar === "top" || a.bar === "bottom") root.panelTop = (a.bar === "top")
                if (a.scheme === "dark" || a.scheme === "light") root.darkTheme = (a.scheme === "dark")
                if (a.corners === "rounded" || a.corners === "square") root.roundedCorners = (a.corners === "rounded")
            } catch (e) {}
        }
    }

    Timer {
        id: readyTimeout
        interval: 8000
        running: !root.desktopReady
        onTriggered: root.desktopReadyTimedOut = true
    }
    Timer {
        interval: 300
        running: !root.desktopProcessReady && !root.desktopReadyTimedOut
        repeat: true
        onTriggered: if (!readyCheck.running) readyCheck.exec(["/bin/sh", "-c", "pgrep -x pcmanfm-qt >/dev/null"])
    }
    Process {
        id: readyCheck
        onExited: (code, status) => { if (code === 0) root.desktopProcessReady = true }
    }

    LazyLoader {
        active: !root.surfaceRecovering && root.primaryScreen !== null && root.showBusyCursor
        PanelWindow {
            id: busyCursorOverlay
            screen: root.primaryScreen
            anchors { left: true; right: true; top: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "redbean-busy-cursor"
            focusable: false
            visible: true
            color: "transparent"
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.NoButton
                cursorShape: Qt.BusyCursor
            }
        }
    }

    NotificationServer {
        id: notifications
        onNotification: (notification) => {
            notification.tracked = true
            root.toastNotification = notification
            toastTimer.restart()
            var list = notifications.trackedNotifications.values
            if (list.length > 20) list[0].dismiss()
        }
    }

    Timer { interval: 10000; running: !root.gameMode; repeat: true; triggeredOnStart: true; onTriggered: if (!clipboardProcess.running) clipboardProcess.exec(["/usr/bin/wl-paste", "--no-newline"]) }
    Process {
        id: clipboardProcess
        stdout: StdioCollector {
            onStreamFinished: {
                var clip = text.trim().slice(0, 256)
                if (clip.length > 0 && (root.clipboardHistory.length === 0 || root.clipboardHistory[0] !== clip)) {
                    var next = [clip]
                    for (var i = 0; i < root.clipboardHistory.length && next.length < 15; i++) {
                        if (root.clipboardHistory[i] !== clip) next.push(root.clipboardHistory[i])
                    }
                    root.clipboardHistory = next
                }
            }
        }
    }
    Timer { interval: 30000; running: !root.gameMode; repeat: true; triggeredOnStart: true; onTriggered: if (!batteryProcess.running) batteryProcess.exec(["/bin/sh", "-c", "cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1"]) }
    Process {
        id: brightnessInitProcess
        running: true
        command: ["/bin/sh", "-c", "brightnessctl -m 2>/dev/null | awk -F, '{gsub(/%/,\"\",$4); print $4}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                var v = parseInt(text.trim())
                if (!isNaN(v) && v >= 0 && v <= 100) root.brightnessPercent = v
            }
        }
    }
    Process {
        id: batteryProcess
        stdout: StdioCollector { id: batteryOutput }
        onExited: (code, status) => { var n = parseInt(batteryOutput.text.trim()); root.battery = isNaN(n) ? -1 : n }
    }
    Timer { interval: 30000; running: !root.gameMode; repeat: true; triggeredOnStart: true; onTriggered: if (!netProcess.running) netProcess.exec(["/bin/sh", "-c", "nmcli -t -f NAME connection show --active 2>/dev/null | head -n1"]) }
    Process {
        id: netProcess
        stdout: StdioCollector { id: netOutput }
        onExited: (code, status) => { root.netName = netOutput.text.trim() }
    }
    Timer { id: osdTimer; interval: 1500; onTriggered: root.osdVisible = false }
    Timer { id: toastTimer; interval: 4000; onTriggered: root.toastNotification = null }
    onVolumeChanged: if (volume >= 0) { osdVisible = true; osdTimer.restart() }
    onMutedChanged: if (volume >= 0) { osdVisible = true; osdTimer.restart() }

    LazyLoader {
        active: !root.surfaceRecovering && root.primaryScreen !== null && root.osdVisible
        PanelWindow {
            id: volumeOsd
            screen: root.primaryScreen
            anchors { bottom: true }
            margins { bottom: root.panelTop ? 24 : root.panelHeight + 24 }
            implicitWidth: 220
            implicitHeight: 46
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "redbean-osd"
            focusable: false
            visible: true
            color: "transparent"

            Rectangle {
                anchors.fill: parent
                radius: 23
                color: "#18262c"
                border.width: 1
                border.color: "#69cfc1"
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    spacing: 10
                    Text {
                        text: root.muted ? "Muted" : "Vol " + root.volume + "%"
                        color: "#f5faf8"
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        height: 6
                        radius: 3
                        color: "#23353b"
                        Rectangle {
                            width: root.muted ? 0 : Math.min(1, Math.max(0, root.volume / 100)) * parent.width
                            height: parent.height
                            radius: 3
                            color: "#69cfc1"
                        }
                    }
                }
            }
        }
    }

    LazyLoader {
        active: !root.surfaceRecovering && root.primaryScreen !== null && !root.gameMode && root.toastNotification !== null
        PanelWindow {
            id: toastPopup
            screen: root.primaryScreen
            anchors { right: true; top: true }
            margins { top: root.panelTop ? root.panelHeight + 12 : 12; right: 12 }
            implicitWidth: 320
            implicitHeight: toastCol.implicitHeight + 24
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "redbean-toast"
            focusable: false
            visible: true
            color: "transparent"

            Rectangle {
                anchors.fill: parent
                radius: 12
                color: "#18262c"
                border.width: 1
                border.color: "#37525a"
                MouseArea {
                    anchors.fill: parent
                    onClicked: root.toastNotification = null
                }
                ColumnLayout {
                    id: toastCol
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 12 }
                    spacing: 4
                    Text {
                        text: root.toastNotification ? (root.toastNotification.appName + ": " + root.toastNotification.summary) : ""
                        textFormat: Text.PlainText
                        color: "#f5faf8"
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                    }
                    Text {
                        visible: text.length > 0
                        text: root.toastNotification ? root.toastNotification.body : ""
                        textFormat: Text.PlainText
                        color: "#b2c6c2"
                        font.pixelSize: 12
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                    }
                }
            }
        }
    }

    // In-process Wayland Session Lock (ext_session_lock_v1 + PAM) — avoids external swaylock VT/surface loss
    WlSessionLock {
        id: sessionLock
        locked: root.sessionLocked

        WlSessionLockSurface {
            color: root.theme.barBg

            Rectangle {
                anchors.fill: parent
                color: root.theme.barBg

                PamContext {
                    id: lockPam
                    config: "login"
                    onCompleted: result => {
                        if (result === PamResult.Success) {
                            lockPassInput.text = ""
                            lockErrorText.text = ""
                            root.sessionLocked = false
                        } else {
                            lockPassInput.text = ""
                            lockErrorText.text = lockPam.message || "Authentication failed"
                            lockPam.start()
                        }
                    }
                }

                Component.onCompleted: {
                    lockPam.start()
                    Qt.callLater(function() { lockPassInput.forceActiveFocus() })
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    width: 300
                    spacing: 14

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: root.clock
                        color: root.theme.text
                        font.pixelSize: 56
                        font.weight: Font.Light
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: Quickshell.env("USER") || "dinx"
                        color: root.theme.textMuted
                        font.pixelSize: 15
                        font.weight: Font.DemiBold
                    }
                    Rectangle {
                        Layout.fillWidth: true
                        height: 40
                        radius: root.roundedCorners ? 10 : 2
                        color: root.theme.surface
                        border.width: lockPassInput.activeFocus ? 2 : 1
                        border.color: lockPassInput.activeFocus ? root.theme.accent : root.theme.border
                        TextInput {
                            id: lockPassInput
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            verticalAlignment: TextInput.AlignVCenter
                            color: root.theme.text
                            echoMode: TextInput.Password
                            font.pixelSize: 14
                            Keys.onReturnPressed: {
                                if (lockPam.responseRequired) {
                                    lockPam.respond(lockPassInput.text)
                                    lockPassInput.text = ""
                                } else {
                                    lockPam.start()
                                }
                            }
                            Keys.onEnterPressed: {
                                if (lockPam.responseRequired) {
                                    lockPam.respond(lockPassInput.text)
                                    lockPassInput.text = ""
                                } else {
                                    lockPam.start()
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: lockPassInput.text.length === 0
                                text: "Password…"
                                color: root.theme.textMuted
                                font.pixelSize: 14
                            }
                        }
                    }
                    Text {
                        id: lockErrorText
                        Layout.alignment: Qt.AlignHCenter
                        visible: text.length > 0
                        text: ""
                        color: "#ef4444"
                        font.pixelSize: 12
                    }
                }
            }
        }
    }

    // Multi-monitor bar via Variants (clean per-output lifecycle on hotplug & VT switch)
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: panel
            required property var modelData
            screen: modelData
            visible: !root.surfaceRecovering
            anchors { left: true; right: true; top: root.panelTop; bottom: !root.panelTop }
        margins { left: 10; right: 10; top: root.panelTop ? 6 : 0; bottom: root.panelTop ? 0 : 6 }
        implicitHeight: root.panelHeight
        exclusiveZone: root.panelHeight + 6
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: 14
            color: root.theme.barBg
            border.width: 1
            border.color: root.darkTheme ? "#37525a" : "#b7cdc9"
            Behavior on color { ColorAnimation { duration: 180; easing.type: Easing.OutCubic } }
        }

        MouseArea {
            anchors.fill: parent
            z: 9999
            visible: root.showBusyCursor
            acceptedButtons: Qt.NoButton
            cursorShape: Qt.BusyCursor
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            RedbeanButton {
                iconName: "view-app-grid-symbolic"
                accessibleName: "Start"
                emphasized: true
                dark: root.darkTheme
                rounded: root.roundedCorners
                onTriggered: root.toggleMenu(false)
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.RightButton
                    onClicked: root.changeMode()
                }
            }
            RedbeanButton { iconName: "system-file-manager"; accessibleName: "Files"; onTriggered: root.runAction("launcher.files") }
            Flickable {
                Layout.fillWidth: true
                Layout.maximumWidth: 420
                implicitHeight: 42
                clip: true
                contentWidth: pinnedRow.implicitWidth
                contentHeight: height
                flickableDirection: Flickable.HorizontalFlick
                Row {
                    id: pinnedRow
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5
                    Repeater {
                        model: root.pins
                        delegate: RedbeanButton {
                            id: pinBtn
                            required property string modelData
                            required property int index
                            // Launchers show only their app icon; the name stays as the accessible name.
                            readonly property var entry: DesktopEntries.byId(modelData.replace(/\.desktop$/, ""))
                            readonly property string appIcon: entry && entry.icon ? entry.icon : ""
                            accessibleName: root.pinLabel(modelData)
                            label: appIcon === "" && modelData !== "pcmanfm-qt.desktop" ? root.pinLabel(modelData) : ""
                            compact: true
                            iconName: modelData === "pcmanfm-qt.desktop" ? "system-file-manager" : appIcon
                            Drag.active: pinDrag.active
                            Drag.hotSpot.x: width / 2
                            Drag.hotSpot.y: height / 2
                            DragHandler { id: pinDrag }
                            DropArea {
                                anchors.fill: parent
                                onDropped: drop => {
                                    var src = drop.source
                                    if (!src || src === pinBtn || src.index === undefined) return
                                    var next = root.pins.slice()
                                    var moved = next.splice(src.index, 1)[0]
                                    next.splice(pinBtn.index, 0, moved)
                                    root.pins = next
                                }
                            }
                            onTriggered: root.runAction("app.launch", modelData)
                            onSecondaryTriggered: root.togglePin(modelData)
                        }
                    }
                }
            }
            Text {
                text: root.message
                color: "#a8c2bd"
                font.pixelSize: 12
                elide: Text.ElideRight
                Layout.maximumWidth: 145
                Layout.fillWidth: true
                visible: width > 70
            }
            Repeater {
                model: SystemTray.items
                delegate: Item {
                    required property var modelData
                    implicitWidth: 30
                    implicitHeight: 38
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.tooltipTitle || modelData.title || modelData.id
                    Image {
                        anchors.centerIn: parent
                        width: 20; height: 20
                        sourceSize.width: 20
                        sourceSize.height: 20
                        source: modelData.icon
                        fillMode: Image.PreserveAspectFit
                    }
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.MiddleButton) modelData.secondaryActivate()
                            else if (mouse.button === Qt.RightButton || modelData.onlyMenu) {
                                if (modelData.hasMenu) {
                                    var point = panel.mapFromItem(this, mouse.x, mouse.y)
                                    modelData.display(panel, point.x, point.y)
                                }
                            } else modelData.activate()
                        }
                    }
                }
            }
            RedbeanButton {
                visible: root.memPercent >= 0
                label: root.memPercent + "%"
                iconName: "cpu"
                compact: true
                dark: root.darkTheme
                rounded: root.roundedCorners
                onTriggered: root.runAction("app.launch", "io.github.benapetr.TuxManager.desktop")
            }
            RedbeanButton {
                readonly property var activePlayer: Mpris.players.values.length > 0 ? Mpris.players.values[0] : null
                visible: activePlayer !== null
                label: activePlayer ? ((activePlayer.isPlaying ? "▶ " : "⏸ ") + (activePlayer.trackTitle || activePlayer.identity || "Media")) : ""
                compact: true
                dark: root.darkTheme
                rounded: root.roundedCorners
                onTriggered: if (activePlayer) activePlayer.togglePlaying()
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.RightButton | Qt.MiddleButton
                    onClicked: mouse => {
                        if (!parent.activePlayer) return
                        if (mouse.button === Qt.RightButton) parent.activePlayer.next()
                        else if (mouse.button === Qt.MiddleButton) parent.activePlayer.previous()
                    }
                }
            }
            RedbeanButton {
                label: String(notifications.trackedNotifications.values.length)
                compact: true
                dark: root.darkTheme
                rounded: root.roundedCorners
                iconName: "dialog-information"
                onTriggered: root.toggleMenu(true)
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.MiddleButton
                    onClicked: {
                        var list = notifications.trackedNotifications.values.slice()
                        for (var i = 0; i < list.length; i++) list[i].dismiss()
                    }
                }
            }
            RedbeanButton {
                label: root.volume < 0 ? "" : root.volume + "%"
                iconName: root.muted ? "audio-volume-muted" : (root.volume >= 60 ? "audio-volume-high" : (root.volume >= 25 ? "audio-volume-medium" : "audio-volume-low"))
                compact: true
                dark: root.darkTheme
                rounded: root.roundedCorners
                onTriggered: root.runAction("audio.toggle_mute")
                onSecondaryTriggered: root.runAction("system.audio")
                onWheelUp: root.runAction("audio.volume_up")
                onWheelDown: root.runAction("audio.volume_down")
                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.MiddleButton
                    onClicked: root.runAction("system.audio")
                }
                WheelHandler {
                    onWheel: event => {
                        if (event.angleDelta.y > 0) root.runAction("audio.volume_up")
                        else if (event.angleDelta.y < 0) root.runAction("audio.volume_down")
                    }
                }
            }
            RedbeanButton {
                label: root.netName !== "" ? root.netName : "Offline"
                compact: true
                flat: true
                iconName: root.netName !== "" ? "network-wireless" : "network-offline"
                dark: root.darkTheme
                rounded: root.roundedCorners
                accessibleName: "Network"
                onTriggered: {
                    root.menuOpen = false
                    root.calendarOpen = false
                    root.quickSettingsOpen = !root.quickSettingsOpen
                }
            }
            RedbeanButton {
                visible: root.battery >= 0
                label: "Bat " + root.battery + "%"
                compact: true
                flat: true
                dark: root.darkTheme
                rounded: root.roundedCorners
                accessibleName: "Battery"
                onTriggered: {
                    root.menuOpen = false
                    root.calendarOpen = false
                    root.quickSettingsOpen = !root.quickSettingsOpen
                }
            }
            RedbeanButton {
                label: ""
                iconName: "preferences-system"
                compact: true
                flat: !root.quickSettingsOpen
                emphasized: root.quickSettingsOpen
                dark: root.darkTheme
                rounded: root.roundedCorners
                accessibleName: "Quick Settings"
                onTriggered: {
                    root.menuOpen = false
                    root.calendarOpen = false
                    root.quickSettingsOpen = !root.quickSettingsOpen
                }
            }
            RedbeanButton {
                label: root.clock
                compact: true
                flat: true
                dark: root.darkTheme
                rounded: root.roundedCorners
                accessibleName: "Calendar"
                onTriggered: {
                    root.menuOpen = false
                    root.calendarOpen = !root.calendarOpen
                }
            }
        }
    }
    }
    // Click-outside catcher for Quick Settings and Calendar popups (lazy-loaded: 0 RAM when closed)
    LazyLoader {
        active: !root.surfaceRecovering && root.primaryScreen !== null && (root.quickSettingsOpen || root.calendarOpen)
        PanelWindow {
            screen: root.primaryScreen
            anchors { left: true; right: true; top: true; bottom: true }
            margins { top: root.panelTop ? root.panelHeight : 0; bottom: root.panelTop ? 0 : root.panelHeight }
            exclusionMode: ExclusionMode.Ignore
            visible: true
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            MouseArea {
                anchors.fill: parent
                onClicked: { root.quickSettingsOpen = false; root.calendarOpen = false }
            }
        }
    }
    // Quick Settings / Control Center popup (lazy-loaded: 0 RAM when closed)
    LazyLoader {
        active: !root.surfaceRecovering && root.primaryScreen !== null && root.quickSettingsOpen
        PanelWindow {
            id: quickSettingsPopup
            screen: root.primaryScreen
            anchors { right: true; top: root.panelTop; bottom: !root.panelTop }
            margins { top: root.panelTop ? root.panelHeight + 6 : 0; bottom: root.panelTop ? 0 : root.panelHeight + 6; right: 8 }
            implicitWidth: 344
            implicitHeight: qsLayout.implicitHeight + 28
            exclusionMode: ExclusionMode.Ignore
            visible: true
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            Shortcut { sequence: "Escape"; enabled: root.quickSettingsOpen; onActivated: root.quickSettingsOpen = false }
        Rectangle {
            anchors.fill: parent
            clip: true
            radius: root.roundedCorners ? 12 : 0
            color: root.theme.surface
            border.width: 1
            border.color: root.theme.border
            ColumnLayout {
                id: qsLayout
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
                spacing: 10
                // Volume slider
                RowLayout {
                    Layout.fillWidth: true; spacing: 8
                    RedbeanButton { label: root.muted ? "Muted" : "Vol"; compact: true; dark: root.darkTheme; onTriggered: root.runAction("audio.toggle_mute") }
                    Rectangle {
                        Layout.fillWidth: true; height: 10; radius: 5; color: root.theme.surfaceElevated
                        Rectangle {
                            width: parent.width * Math.max(0, Math.min(1, (root.volume >= 0 ? root.volume : 50) / 100))
                            height: parent.height; radius: 5; color: root.theme.accent
                        }
                        MouseArea {
                            anchors.fill: parent
                            function applyVol(mx) {
                                var pct = Math.round(Math.max(0, Math.min(1, mx / width)) * 100)
                                root.volume = pct
                                Quickshell.execDetached(["/usr/bin/wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", (pct / 100.0).toFixed(2)])
                            }
                            onPressed: mouse => applyVol(mouse.x)
                            onPositionChanged: mouse => { if (pressed) applyVol(mouse.x) }
                        }
                    }
                    Text { text: (root.volume >= 0 ? root.volume : 0) + "%"; color: root.darkTheme ? "#a8acb8" : "#555866"; font.pixelSize: 11; Layout.minimumWidth: 32 }
                }
                // Microphone slider
                RowLayout {
                    Layout.fillWidth: true; spacing: 8
                    RedbeanButton {
                        label: root.micMuted ? "Mic Off" : "Mic"
                        compact: true; dark: root.darkTheme
                        onTriggered: {
                            root.micMuted = !root.micMuted
                            Quickshell.execDetached(["/usr/bin/wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"])
                        }
                    }
                    Rectangle {
                        Layout.fillWidth: true; height: 10; radius: 5; color: root.theme.surfaceElevated
                        Rectangle {
                            width: parent.width * Math.max(0, Math.min(1, root.micVolume / 100))
                            height: parent.height; radius: 5; color: root.theme.accent
                        }
                        MouseArea {
                            anchors.fill: parent
                            function applyMic(mx) {
                                var pct = Math.round(Math.max(0, Math.min(1, mx / width)) * 100)
                                root.micVolume = pct
                                Quickshell.execDetached(["/usr/bin/wpctl", "set-volume", "@DEFAULT_AUDIO_SOURCE@", (pct / 100.0).toFixed(2)])
                            }
                            onPressed: mouse => applyMic(mouse.x)
                            onPositionChanged: mouse => { if (pressed) applyMic(mouse.x) }
                        }
                    }
                    Text { text: root.micVolume + "%"; color: root.darkTheme ? "#a8acb8" : "#555866"; font.pixelSize: 11; Layout.minimumWidth: 32 }
                }
                // Brightness slider
                RowLayout {
                    Layout.fillWidth: true; spacing: 8
                    Text { text: "Bright"; color: root.darkTheme ? "#f2f3f7" : "#18181f"; font.pixelSize: 12; Layout.minimumWidth: 46 }
                    Rectangle {
                        Layout.fillWidth: true; height: 10; radius: 5; color: root.theme.surfaceElevated
                        Rectangle {
                            width: parent.width * Math.max(0.05, Math.min(1, root.brightnessPercent / 100))
                            height: parent.height; radius: 5; color: root.theme.accent
                        }
                        MouseArea {
                            anchors.fill: parent
                            function applyBright(mx) {
                                var pct = Math.max(5, Math.round(Math.max(0, Math.min(1, mx / width)) * 100))
                                root.brightnessPercent = pct
                                Quickshell.execDetached(["/usr/bin/brightnessctl", "set", pct + "%"])
                            }
                            onPressed: mouse => applyBright(mouse.x)
                            onPositionChanged: mouse => { if (pressed) applyBright(mouse.x) }
                        }
                    }
                    Text { text: root.brightnessPercent + "%"; color: root.darkTheme ? "#a8acb8" : "#555866"; font.pixelSize: 11; Layout.minimumWidth: 32 }
                }
                // Quick app launchers & inline radio toggles (RediWM / Aqueous pattern)
                RowLayout {
                    Layout.fillWidth: true; spacing: 6
                    RedbeanButton { Layout.fillWidth: true; label: ""; iconName: "audio-card"; accessibleName: "Audio"; compact: true; flat: true; dark: root.darkTheme; onTriggered: { root.quickSettingsOpen = false; Quickshell.execDetached(["/usr/bin/pavucontrol-qt"]) } }
                    RedbeanButton {
                        Layout.fillWidth: true
                        label: root.wifiEnabled ? "Wi-Fi" : "Wi-Fi Off"
                        iconName: root.wifiEnabled ? "network-wireless" : "network-offline"
                        accessibleName: "Toggle Wi-Fi (right-click for editor)"
                        compact: true
                        flat: !root.wifiEnabled
                        emphasized: root.wifiEnabled
                        dark: root.darkTheme
                        onTriggered: {
                            root.wifiEnabled = !root.wifiEnabled
                            Quickshell.execDetached(["/usr/bin/nmcli", "radio", "wifi", root.wifiEnabled ? "on" : "off"])
                        }
                        onSecondaryTriggered: { root.quickSettingsOpen = false; Quickshell.execDetached(["/usr/bin/nm-connection-editor"]) }
                    }
                    RedbeanButton {
                        Layout.fillWidth: true
                        label: root.btEnabled ? "BT" : "BT Off"
                        iconName: "bluetooth"
                        accessibleName: "Toggle Bluetooth (right-click for manager)"
                        compact: true
                        flat: !root.btEnabled
                        emphasized: root.btEnabled
                        dark: root.darkTheme
                        onTriggered: {
                            root.btEnabled = !root.btEnabled
                            Quickshell.execDetached(["/usr/bin/bluetoothctl", "power", root.btEnabled ? "on" : "off"])
                        }
                        onSecondaryTriggered: { root.quickSettingsOpen = false; Quickshell.execDetached(["/usr/bin/blueman-manager"]) }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true; spacing: 6
                    RedbeanButton { Layout.fillWidth: true; label: ""; iconName: "preferences-desktop-theme"; accessibleName: "Themes & Settings"; compact: true; flat: true; dark: root.darkTheme; onTriggered: { root.quickSettingsOpen = false; Quickshell.execDetached(["/usr/bin/dinxpanel"]) } }
                    RedbeanButton {
                        label: ""
                        iconName: root.darkTheme ? "weather-clear-night" : "weather-clear"
                        accessibleName: "Dark mode"
                        compact: true
                        flat: !root.darkTheme
                        emphasized: root.darkTheme
                        dark: root.darkTheme
                        onTriggered: root.darkTheme = !root.darkTheme
                    }
                    RedbeanButton {
                        label: "Night"
                        accessibleName: "Night Light"
                        compact: true
                        flat: !root.nightLightActive
                        emphasized: root.nightLightActive
                        dark: root.darkTheme
                        onTriggered: {
                            root.nightLightActive = !root.nightLightActive
                            Quickshell.execDetached(["/bin/sh", "-c", root.nightLightActive ? "pgrep -x wlsunset >/dev/null || (command -v wlsunset >/dev/null && wlsunset -T 4500 &)" : "pkill -TERM -x wlsunset || true"])
                        }
                    }
                    RedbeanButton {
                        label: "Game"
                        accessibleName: "Game Mode (low overhead, pauses polling & idle)"
                        compact: true
                        flat: !root.gameMode
                        emphasized: root.gameMode
                        dark: root.darkTheme
                        onTriggered: {
                            root.gameMode = !root.gameMode
                            Quickshell.execDetached(["/bin/sh", "-c", (root.gameMode || root.caffeineActive) ? "pkill -STOP swayidle || true" : "pkill -CONT swayidle || true"])
                        }
                    }
                    RedbeanButton {
                        label: "☕"
                        accessibleName: "Caffeine"
                        compact: true
                        flat: !root.caffeineActive
                        emphasized: root.caffeineActive
                        dark: root.darkTheme
                        onTriggered: {
                            root.caffeineActive = !root.caffeineActive
                            Quickshell.execDetached(["/bin/sh", "-c", (root.gameMode || root.caffeineActive) ? "pkill -STOP swayidle || true" : "pkill -CONT swayidle || true"])
                        }
                    }
                }
                // Bar & Dock adjustments (split cleanly into 3 rows so nothing overflows or clips)
                RowLayout {
                    Layout.fillWidth: true; spacing: 6
                    RedbeanButton { Layout.fillWidth: true; label: root.panelTop ? "Bar: Top" : "Bar: Bot"; compact: true; dark: root.darkTheme; onTriggered: root.panelTop = !root.panelTop }
                    RedbeanButton { Layout.fillWidth: true; label: root.mode === "windows" ? "Windows" : "Flow"; compact: true; dark: root.darkTheme; onTriggered: root.changeMode() }
                    RedbeanButton { Layout.fillWidth: true; label: root.panelTransparent ? "Glass: On" : "Glass: Off"; compact: true; emphasized: root.panelTransparent; dark: root.darkTheme; onTriggered: root.panelTransparent = !root.panelTransparent }
                }
                RowLayout {
                    Layout.fillWidth: true; spacing: 6
                    RedbeanButton { label: "−"; compact: true; dark: root.darkTheme; onTriggered: root.dockIconSize = Math.max(24, root.dockIconSize - 4) }
                    Text { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: "Dock size: " + root.dockIconSize + "px"; color: root.theme.textMuted; font.pixelSize: 11 }
                    RedbeanButton { label: "+"; compact: true; dark: root.darkTheme; onTriggered: root.dockIconSize = Math.min(48, root.dockIconSize + 4) }
                }
                RowLayout {
                    Layout.fillWidth: true; spacing: 6
                    RedbeanButton { Layout.fillWidth: true; label: root.dockMagnify ? "Zoom: On" : "Zoom: Off"; compact: true; emphasized: root.dockMagnify; dark: root.darkTheme; onTriggered: root.dockMagnify = !root.dockMagnify }
                    RedbeanButton { Layout.fillWidth: true; label: root.dockAutoHide ? "Hide: On" : "Hide: Off"; compact: true; emphasized: root.dockAutoHide; dark: root.darkTheme; onTriggered: root.dockAutoHide = !root.dockAutoHide }
                    RedbeanButton { Layout.fillWidth: true; label: root.dockVisible ? "Dock: On" : "Dock: Off"; compact: true; emphasized: root.dockVisible; dark: root.darkTheme; onTriggered: root.dockVisible = !root.dockVisible }
                }
                // Power / Session actions
                RowLayout {
                    Layout.fillWidth: true; spacing: 6
                    RedbeanButton { Layout.fillWidth: true; label: ""; iconName: "system-lock-screen"; accessibleName: "Lock"; compact: true; flat: true; dark: root.darkTheme; onTriggered: { root.quickSettingsOpen = false; root.runAction("session.lock") } }
                    RedbeanButton { Layout.fillWidth: true; label: ""; iconName: "system-log-out"; accessibleName: "Logoff"; compact: true; flat: true; dark: root.darkTheme; onTriggered: { root.quickSettingsOpen = false; root.runAction("session.logout") } }
                    RedbeanButton { Layout.fillWidth: true; label: ""; iconName: "system-reboot"; accessibleName: "Reboot"; compact: true; flat: true; dark: root.darkTheme; onTriggered: { root.quickSettingsOpen = false; root.runAction("session.restart") } }
                    RedbeanButton { Layout.fillWidth: true; label: ""; iconName: "system-shutdown"; accessibleName: "Poweroff"; compact: true; flat: true; dark: root.darkTheme; onTriggered: { root.quickSettingsOpen = false; root.runAction("session.shutdown") } }
                }
            }
        }
    }
    }
    // Calendar popup (lazy-loaded: 0 RAM when closed)
    LazyLoader {
        active: !root.surfaceRecovering && root.primaryScreen !== null && root.calendarOpen
        PanelWindow {
            id: calendarPopup
            screen: root.primaryScreen
            anchors { right: true; top: root.panelTop; bottom: !root.panelTop }
            margins { top: root.panelTop ? root.panelHeight + 6 : 0; bottom: root.panelTop ? 0 : root.panelHeight + 6; right: 8 }
            implicitWidth: 280
            implicitHeight: 270
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            focusable: true
            visible: true
            color: "transparent"
            Shortcut { sequence: "Escape"; enabled: root.calendarOpen; onActivated: root.calendarOpen = false }

        readonly property date today: new Date()
        readonly property int currentYear: today.getFullYear()
        readonly property int currentMonth: today.getMonth()
        readonly property int currentDay: today.getDate()
        readonly property int firstWeekday: new Date(currentYear, currentMonth, 1).getDay()
        readonly property int daysInMonth: new Date(currentYear, currentMonth + 1, 0).getDate()

        Rectangle {
            anchors.fill: parent
            radius: 12
            color: "#18262c"
            border.width: 1
            border.color: "#37525a"

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                Text {
                    text: Qt.formatDate(calendarPopup.today, "MMMM yyyy")
                    color: "#f5faf8"
                    font.pixelSize: 15
                    font.weight: Font.Bold
                    Layout.alignment: Qt.AlignHCenter
                }

                Grid {
                    columns: 7
                    columnSpacing: 4
                    rowSpacing: 4
                    Layout.alignment: Qt.AlignHCenter

                    Repeater {
                        model: ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]
                        delegate: Text {
                            required property string modelData
                            width: 32; height: 22
                            text: modelData
                            color: "#78c7bd"
                            font.pixelSize: 11
                            font.weight: Font.Bold
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }

                    Repeater {
                        model: calendarPopup.firstWeekday + calendarPopup.daysInMonth
                        delegate: Rectangle {
                            required property int index
                            readonly property int dayNum: index - calendarPopup.firstWeekday + 1
                            readonly property bool isToday: dayNum === calendarPopup.currentDay
                            width: 32; height: 28
                            radius: 6
                            color: isToday ? "#176964" : "transparent"
                            border.width: isToday ? 1 : 0
                            border.color: "#69cfc1"
                            Text {
                                anchors.centerIn: parent
                                visible: dayNum > 0
                                text: dayNum > 0 ? String(dayNum) : ""
                                color: isToday ? "#ffffff" : "#e5f0ed"
                                font.pixelSize: 12
                                font.weight: isToday ? Font.Bold : Font.Normal
                            }
                        }
                    }
                }
            }
        }
    }
    }

    component DockItem: Item {
        id: dockItemRoot
        property string appId: ""
        property string desktopId: ""
        property string title: ""
        property string iconName: ""
        property int runningCount: 0
        property bool isActive: false
        property bool dockBottom: root.panelTop
        property real pointerX: -1
        property bool pointerInside: false
        signal primaryClicked()
        signal middleClicked()
        signal secondaryClicked()

        readonly property real baseSize: root.dockIconSize
        readonly property real itemCenterX: x + width / 2
        readonly property real zoomRadius: baseSize * 2.6
        readonly property real zoomFactor: {
            if (!root.dockMagnify || root.gameMode || !pointerInside || pointerX < 0) return 1.0
            var d = Math.abs(itemCenterX - pointerX)
            if (d >= zoomRadius) return 1.0
            return 1.0 + 0.45 * 0.5 * (1.0 + Math.cos(Math.PI * d / zoomRadius))
        }
        readonly property real visualSize: Math.round(baseSize * zoomFactor)
        property real bounceOffset: 0

        width: visualSize + 8
        height: redbeanDock.contentHeight

        Behavior on width { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }

        SequentialAnimation {
            id: launchBounce
            NumberAnimation { target: dockItemRoot; property: "bounceOffset"; to: -8; duration: 110; easing.type: Easing.OutQuad }
            NumberAnimation { target: dockItemRoot; property: "bounceOffset"; to: 0; duration: 150; easing.type: Easing.OutBounce }
        }

        Rectangle {
            id: iconTile
            width: dockItemRoot.visualSize + 4
            height: dockItemRoot.visualSize + 4
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: dockItemRoot.dockBottom ? parent.bottom : undefined
            anchors.top: dockItemRoot.dockBottom ? undefined : parent.top
            anchors.bottomMargin: dockItemRoot.dockBottom ? (10 - dockItemRoot.bounceOffset) : 0
            anchors.topMargin: dockItemRoot.dockBottom ? 0 : (10 - dockItemRoot.bounceOffset)
            radius: root.roundedCorners ? Math.max(8, Math.round(width * 0.24)) : 2
            color: dockItemRoot.isActive
                ? (root.darkTheme ? "#334d56" : "#d6ebe7")
                : (itemMouse.containsMouse ? root.theme.surfaceHover : "transparent")
            border.width: dockItemRoot.isActive ? 1 : 0
            border.color: root.theme.accent

            Behavior on width { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 100 } }

            Image {
                anchors.centerIn: parent
                width: Math.max(16, parent.width - 8)
                height: Math.max(16, parent.height - 8)
                sourceSize.width: 48
                sourceSize.height: 48
                source: Quickshell.iconPath(dockItemRoot.iconName || "application-x-executable", "application-x-executable")
                fillMode: Image.PreserveAspectFit
                smooth: true
            }
        }

        // Running-app indicator dots (KDockW style)
        Row {
            visible: dockItemRoot.runningCount > 0
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: dockItemRoot.dockBottom ? parent.bottom : undefined
            anchors.top: dockItemRoot.dockBottom ? undefined : parent.top
            anchors.bottomMargin: dockItemRoot.dockBottom ? 3 : 0
            anchors.topMargin: dockItemRoot.dockBottom ? 0 : 3
            spacing: 3
            Repeater {
                model: Math.min(dockItemRoot.runningCount, 3)
                delegate: Rectangle {
                    width: dockItemRoot.isActive && dockItemRoot.runningCount === 1 ? 14 : 5
                    height: 4
                    radius: 2
                    color: dockItemRoot.isActive ? root.theme.accent : (root.darkTheme ? "#9fb6b2" : "#5a6e6a")
                    Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                }
            }
        }

        MouseArea {
            id: itemMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            onEntered: {
                root.cancelDockPreviewHide()
                root.hoveredDockItem = ({
                    id: dockItemRoot.appId,
                    desktopId: dockItemRoot.desktopId,
                    title: dockItemRoot.title
                })
            }
            onExited: {
                root.scheduleDockPreviewHide()
            }
            onClicked: function(mouse) {
                if (mouse.button === Qt.RightButton) {
                    dockItemRoot.secondaryClicked()
                } else if (mouse.button === Qt.MiddleButton) {
                    launchBounce.restart()
                    dockItemRoot.middleClicked()
                } else {
                    if (dockItemRoot.runningCount === 0) launchBounce.restart()
                    dockItemRoot.primaryClicked()
                }
            }
        }
    }

    // Live window preview popup (lazy-loaded: 0 RAM when not hovering a running app)
    LazyLoader {
        active: !root.surfaceRecovering && root.primaryScreen !== null && root.dockVisible && !root.menuOpen && root.hoveredDockItem !== null && root.hoveredDockToplevels.length > 0
        PanelWindow {
            id: dockPreviewPopup
            screen: root.primaryScreen
            anchors { bottom: root.panelTop; top: !root.panelTop }
            margins {
                bottom: root.panelTop ? (root.dockIconSize + 38) : 0
                top: root.panelTop ? 0 : (root.dockIconSize + 38)
            }
            implicitWidth: Math.min(Math.max(220, previewRow.implicitWidth + 16), screen ? screen.width - 32 : 880)
            implicitHeight: 156
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "redbean-dock-preview"
            visible: true
            color: "transparent"

            HoverHandler {
                onHoveredChanged: {
                    root.dockPreviewHovered = hovered
                    if (hovered) {
                        root.cancelDockPreviewHide()
                        root.cancelDockAutoHide()
                    } else {
                        root.scheduleDockPreviewHide()
                        root.scheduleDockAutoHide()
                    }
                }
            }

            Rectangle {
                anchors.fill: parent
                radius: root.roundedCorners ? 12 : 2
                color: root.theme.surface
                border.width: 1
                border.color: root.theme.border

                Row {
                    id: previewRow
                    anchors.centerIn: parent
                    spacing: 8
                    Repeater {
                        model: root.hoveredDockToplevels.slice(0, 4)
                        delegate: Rectangle {
                            id: previewCard
                            required property var modelData
                            readonly property var tl: modelData
                            width: 204
                            height: 140
                            radius: root.roundedCorners ? 9 : 2
                            color: cardMouse.containsMouse ? root.theme.surfaceHover : root.theme.surfaceElevated
                            border.width: tl && tl.activated ? 2 : 1
                            border.color: tl && tl.activated ? root.theme.accent : root.theme.border

                            MouseArea {
                                id: cardMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (previewCard.tl) {
                                        if (previewCard.tl.minimized) previewCard.tl.minimized = false
                                        previewCard.tl.activate()
                                    }
                                    root.hoveredDockItem = null
                                    root.dockPreviewHovered = false
                                }
                            }

                            ColumnLayout {
                                anchors { fill: parent; margins: 6 }
                                spacing: 5
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 4
                                    Text {
                                        Layout.fillWidth: true
                                        text: (previewCard.tl && previewCard.tl.title) ? previewCard.tl.title : (root.hoveredDockItem ? root.hoveredDockItem.title : "")
                                        color: root.theme.text
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }
                                    Rectangle {
                                        width: 18
                                        height: 18
                                        radius: 9
                                        color: closeMouse.containsMouse ? "#ef4444" : "transparent"
                                        Text {
                                            anchors.centerIn: parent
                                            text: "×"
                                            color: closeMouse.containsMouse ? "#ffffff" : root.theme.textMuted
                                            font.pixelSize: 13
                                            font.weight: Font.Bold
                                        }
                                        MouseArea {
                                            id: closeMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: if (previewCard.tl) previewCard.tl.close()
                                        }
                                    }
                                }
                                ScreencopyView {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    captureSource: previewCard.tl
                                    live: previewCard.tl !== null
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Lightweight hover tooltip for non-running/utility dock icons (lazy-loaded: 0 RAM when hidden)
    LazyLoader {
        active: !root.surfaceRecovering && root.primaryScreen !== null && root.dockVisible && !root.menuOpen && root.hoveredDockItem !== null && root.hoveredDockToplevels.length === 0 && (root.hoveredDockItem.title || "") !== ""
        PanelWindow {
            id: dockTooltipPopup
            screen: root.primaryScreen
            anchors { bottom: root.panelTop; top: !root.panelTop }
            margins {
                bottom: root.panelTop ? (root.dockIconSize + 36) : 0
                top: root.panelTop ? 0 : (root.dockIconSize + 36)
            }
            implicitWidth: tooltipText.implicitWidth + 20
            implicitHeight: 28
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "redbean-dock-tooltip"
            visible: true
            color: "transparent"

            Rectangle {
                anchors.fill: parent
                radius: root.roundedCorners ? 8 : 2
                color: root.theme.surface
                border.width: 1
                border.color: root.theme.border
                Text {
                    id: tooltipText
                    anchors.centerIn: parent
                    text: root.hoveredDockItem ? (root.hoveredDockItem.title || "") : ""
                    color: root.theme.text
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
            }
        }
    }

    // Smart Auto-Hide edge reveal trigger (4px invisible strip at the dock edge)
    PanelWindow {
        id: dockEdgeTrigger
        screen: root.primaryScreen
        anchors { bottom: root.panelTop; top: !root.panelTop; left: true; right: true }
        implicitHeight: 4
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "redbean-dock-trigger"
        visible: root.dockVisible && root.dockAutoHide && !redbeanDock.dockShown
        color: "transparent"

        HoverHandler {
            onHoveredChanged: {
                if (hovered) {
                    root.cancelDockAutoHide()
                    root.dockEdgeRevealed = true
                }
            }
        }
    }

    PanelWindow {
        id: redbeanDock
        screen: root.primaryScreen
        anchors { bottom: root.panelTop; top: !root.panelTop }
        margins { bottom: root.panelTop ? 6 : 0; top: root.panelTop ? 0 : 6 }
        readonly property int zoomHeadroom: root.dockMagnify ? Math.round(root.dockIconSize * 0.52) : 0
        readonly property int contentHeight: root.dockIconSize + 24 + zoomHeadroom
        readonly property bool dockShown: root.dockVisible && (!root.dockAutoHide || ToplevelManager.toplevels.values.length === 0 || root.dockHovered || root.dockPreviewHovered || root.dockEdgeRevealed)
        readonly property var unpinnedRunning: root.unpinnedRunningApps()
        property real dockPointerX: -1
        property bool dockPointerInside: false

        implicitWidth: Math.min(dockRow.implicitWidth + 28, screen ? screen.width - 16 : 1200)
        implicitHeight: contentHeight
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "redbean-dock"
        visible: !root.surfaceRecovering && root.primaryScreen !== null && dockShown
        color: "transparent"

        HoverHandler {
            id: dockHoverHandler
            onHoveredChanged: {
                redbeanDock.dockPointerInside = hovered
                root.dockHovered = hovered
                if (hovered) {
                    root.cancelDockAutoHide()
                } else {
                    redbeanDock.dockPointerX = -1
                    root.scheduleDockAutoHide()
                }
            }
            onPointChanged: {
                if (hovered)
                    redbeanDock.dockPointerX = point.position.x - dockRow.x
            }
        }

        // Translucent dock pill anchored to the edge so magnified icons pop smoothly outward
        Rectangle {
            id: dockPill
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: root.panelTop ? parent.bottom : undefined
            anchors.top: root.panelTop ? undefined : parent.top
            height: root.dockIconSize + 18
            radius: root.roundedCorners ? 16 : 2
            color: root.theme.barBg
            border.width: 1
            border.color: root.dockHovered ? root.theme.accent : root.theme.border
            Behavior on border.color { ColorAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }

        Row {
            id: dockRow
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: root.panelTop ? parent.bottom : undefined
            anchors.top: root.panelTop ? undefined : parent.top
            spacing: 4

            DockItem {
                appId: ""
                title: "Applications"
                iconName: "view-app-grid-symbolic"
                pointerX: redbeanDock.dockPointerX
                pointerInside: redbeanDock.dockPointerInside
                onPrimaryClicked: root.toggleMenu(false)
            }
            DockItem {
                appId: "pcmanfm-qt"
                desktopId: "pcmanfm-qt.desktop"
                title: "Files"
                iconName: "system-file-manager"
                readonly property var matched: root.toplevelsForApp("pcmanfm-qt")
                runningCount: matched.length
                isActive: {
                    for (var i = 0; i < matched.length; i++) if (matched[i].activated) return true
                    return false
                }
                pointerX: redbeanDock.dockPointerX
                pointerInside: redbeanDock.dockPointerInside
                onPrimaryClicked: root.activateOrLaunchDockApp("pcmanfm-qt.desktop", "pcmanfm-qt")
                onMiddleClicked: root.runAction("launcher.files")
            }

            // Separator
            Item {
                width: 9
                height: redbeanDock.contentHeight
                Rectangle {
                    width: 1
                    height: Math.max(20, root.dockIconSize - 4)
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: root.panelTop ? parent.bottom : undefined
                    anchors.top: root.panelTop ? undefined : parent.top
                    anchors.bottomMargin: root.panelTop ? 12 : 0
                    anchors.topMargin: root.panelTop ? 0 : 12
                    color: root.theme.border
                }
            }

            // Pinned apps
            Repeater {
                model: root.pins
                delegate: DockItem {
                    required property string modelData
                    readonly property string normalizedId: modelData.replace(/\.desktop$/, "")
                    readonly property var entry: DesktopEntries.byId(normalizedId)
                    readonly property var matched: root.toplevelsForApp(normalizedId)
                    appId: normalizedId
                    desktopId: modelData
                    title: root.pinLabel(modelData)
                    iconName: modelData === "pcmanfm-qt.desktop" ? "system-file-manager" : (entry && entry.icon ? entry.icon : normalizedId)
                    runningCount: matched.length
                    isActive: {
                        for (var i = 0; i < matched.length; i++) if (matched[i].activated) return true
                        return false
                    }
                    pointerX: redbeanDock.dockPointerX
                    pointerInside: redbeanDock.dockPointerInside
                    onPrimaryClicked: root.activateOrLaunchDockApp(modelData, normalizedId)
                    onMiddleClicked: root.runAction("app.launch", modelData)
                    onSecondaryClicked: root.togglePin(modelData)
                }
            }

            // Separator before unpinned running apps
            Item {
                visible: redbeanDock.unpinnedRunning.length > 0
                width: visible ? 9 : 0
                height: redbeanDock.contentHeight
                Rectangle {
                    width: 1
                    height: Math.max(20, root.dockIconSize - 4)
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: root.panelTop ? parent.bottom : undefined
                    anchors.top: root.panelTop ? undefined : parent.top
                    anchors.bottomMargin: root.panelTop ? 12 : 0
                    anchors.topMargin: root.panelTop ? 0 : 12
                    color: root.theme.border
                }
            }

            // Unpinned running apps (grouped by appId, KDockW style)
            Repeater {
                model: redbeanDock.unpinnedRunning
                delegate: DockItem {
                    required property var modelData
                    appId: modelData.appId
                    desktopId: modelData.desktopId
                    title: modelData.title
                    iconName: modelData.icon
                    runningCount: modelData.toplevels.length
                    isActive: {
                        for (var i = 0; i < modelData.toplevels.length; i++)
                            if (modelData.toplevels[i].activated) return true
                        return false
                    }
                    pointerX: redbeanDock.dockPointerX
                    pointerInside: redbeanDock.dockPointerInside
                    onPrimaryClicked: root.activateOrLaunchDockApp(modelData.desktopId, modelData.appId)
                    onMiddleClicked: if (modelData.desktopId) root.runAction("app.launch", modelData.desktopId)
                    onSecondaryClicked: if (modelData.desktopId) root.togglePin(modelData.desktopId)
                }
            }
        }
    }

    LazyLoader {
        active: !root.surfaceRecovering && root.primaryScreen !== null && root.menuOpen
        PanelWindow {
            id: menu
            screen: root.primaryScreen
            anchors { left: true; top: root.panelTop; bottom: !root.panelTop }
            margins { top: root.panelTop ? root.panelHeight + 6 : 0; bottom: root.panelTop ? 0 : root.panelHeight + 6; left: 8 }
            readonly property bool windowsMode: root.mode === "windows"
            readonly property bool showSide: windowsMode || root.alertsOpen
            implicitWidth: Math.min(showSide ? 700 : 500, screen ? screen.width - 16 : 700)
            implicitHeight: Math.min(windowsMode ? 580 : 520, screen ? screen.height - root.panelHeight - 24 : 580)

            MouseArea {
                anchors.fill: parent
                z: 9999
                visible: root.showBusyCursor
                acceptedButtons: Qt.NoButton
                cursorShape: Qt.BusyCursor
            }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            focusable: true
            visible: true
            Component.onCompleted: Qt.callLater(function() { searchInput.forceActiveFocus() })
            color: "transparent"
            Shortcut { sequence: "Escape"; enabled: root.menuOpen; onActivated: root.menuOpen = false }

        Rectangle {
            anchors.fill: parent
            radius: 12
            color: "#18262c"
            border.width: 1
            border.color: "#37525a"

            // ---- Left: programs ----
            Item {
                id: leftPane
                anchors { left: parent.left; top: parent.top; bottom: parent.bottom; margins: 10 }
                width: menu.showSide ? parent.width - sidePane.width - 30 : parent.width - 20

                Rectangle {
                    id: searchBox
                    height: 40
                    radius: 20
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: menu.windowsMode ? undefined : parent.top
                    anchors.bottom: menu.windowsMode ? parent.bottom : undefined
                    color: "#23353b"
                    border.width: searchInput.activeFocus ? 2 : 1
                    border.color: searchInput.activeFocus ? "#69cfc1" : "#3a5357"
                    Image {
                        id: searchIcon
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16; height: 16
                        source: Quickshell.iconPath("system-search", "application-x-executable")
                        fillMode: Image.PreserveAspectFit
                    }
                    TextInput {
                        id: searchInput
                        anchors.fill: parent
                        anchors.leftMargin: 38
                        anchors.rightMargin: 14
                        verticalAlignment: TextInput.AlignVCenter
                        color: "#f5faf8"
                        selectionColor: "#2f938a"
                        font.pixelSize: 14
                        clip: true
                        text: root.query
                        onTextChanged: root.query = text
                        Keys.onEscapePressed: root.menuOpen = false
                        Keys.onReturnPressed: root.launchFirst()
                        Keys.onEnterPressed: root.launchFirst()
                        Keys.onDownPressed: root.selectedIndex = Math.min(root.selectedIndex + 1, root.results.length - 1)
                        Keys.onUpPressed: root.selectedIndex = Math.max(0, root.selectedIndex - 1)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: menu.windowsMode ? "Search programs, settings, file:…" : "Type to launch…"
                            color: "#9fb6b2"
                            font.pixelSize: 14
                            visible: !searchInput.text.length
                        }
                    }
                }

                // Category pills
                Flickable {
                    id: categoryBar
                    visible: menu.windowsMode
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    height: visible ? 32 : 0
                    clip: true
                    contentWidth: categoryRow.implicitWidth
                    flickableDirection: Flickable.HorizontalFlick
                    Row {
                        id: categoryRow
                        spacing: 4
                        Repeater {
                            model: root.categories
                            delegate: RedbeanButton {
                                required property string modelData
                                label: modelData
                                compact: true
                                flat: true
                                selected: !root.clipboardMode && root.category === modelData
                                onTriggered: { root.clipboardMode = false; root.category = modelData }
                            }
                        }
                        RedbeanButton {
                            label: "Clipboard"
                            compact: true
                            flat: true
                            selected: root.clipboardMode
                            onTriggered: root.clipboardMode = !root.clipboardMode
                        }
                    }
                }

                RedbeanButton {
                    id: openQueryBtn
                    visible: !root.clipboardMode && (/^(https?:\/\/|file:\/\/|\/|~\/)/.test(root.query.trim()))
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: openQueryBtn.visible ? openQueryBtn.bottom : (menu.windowsMode ? categoryBar.bottom : searchBox.bottom)
                    anchors.topMargin: 6
                    label: "Open: " + root.query.trim()
                    compact: true
                    dark: root.darkTheme
                    onTriggered: {
                        var target = root.query.trim()
                        if (target.indexOf("~/") === 0) target = Quickshell.env("HOME") + target.slice(1)
                        root.menuOpen = false
                        Quickshell.execDetached(["/usr/bin/xdg-open", target])
                    }
                }

                ListView {
                    id: clipboardList
                    visible: root.clipboardMode
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: openQueryBtn.visible ? openQueryBtn.bottom : (menu.windowsMode ? categoryBar.bottom : searchBox.bottom)
                    anchors.bottom: menu.windowsMode ? searchBox.top : parent.bottom
                    anchors.topMargin: 8
                    anchors.bottomMargin: menu.windowsMode ? 8 : 44
                    clip: true
                    spacing: 4
                    model: root.clipboardHistory
                    delegate: RedbeanButton {
                        required property string modelData
                        width: ListView.view.width
                        label: modelData.replace(/\s+/g, " ").slice(0, 64)
                        compact: true
                        flat: true
                        dark: root.darkTheme
                        onTriggered: {
                            Quickshell.execDetached(["/usr/bin/wl-copy", modelData])
                            root.menuOpen = false
                        }
                    }
                }

                GridView {
                    id: resultList
                    property var hoveredEntry: null
                    visible: !root.clipboardMode
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: openQueryBtn.visible ? openQueryBtn.bottom : (menu.windowsMode ? categoryBar.bottom : searchBox.bottom)
                    anchors.bottom: menuTooltipBar.top
                    anchors.topMargin: 8
                    anchors.bottomMargin: 6
                    clip: true
                    cellWidth: 64
                    cellHeight: 64
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.results
                    currentIndex: root.selectedIndex
                    onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, GridView.Contain)
                    delegate: Item {
                        required property var modelData
                        required property int index
                        readonly property var entry: modelData
                        width: resultList.cellWidth
                        height: resultList.cellHeight

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 4
                            radius: root.roundedCorners ? 10 : 2
                            color: index === root.selectedIndex ? "#294641" : (tileMouse.containsMouse ? "#22343a" : "transparent")
                            border.width: index === root.selectedIndex || tileMouse.containsMouse ? 1 : 0
                            border.color: index === root.selectedIndex ? "#55ada1" : "#37525a"

                            Image {
                                anchors.centerIn: parent
                                width: 38
                                height: 38
                                sourceSize.width: 48
                                sourceSize.height: 48
                                source: Quickshell.iconPath(entry.icon || (entry.kind === "file" ? "text-x-generic" : "application-x-executable"), "application-x-executable")
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                            }

                            MouseArea {
                                id: tileMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onEntered: resultList.hoveredEntry = entry
                                onExited: if (resultList.hoveredEntry === entry) resultList.hoveredEntry = null
                                onClicked: function(mouse) {
                                    if (mouse.button === Qt.RightButton && entry.kind === "app") {
                                        root.togglePin(entry.id)
                                    } else {
                                        root.openResult(entry)
                                    }
                                }
                            }

                            // Subtle pin indicator on hover or when pinned
                            Rectangle {
                                visible: entry.kind === "app" && (tileMouse.containsMouse || entry.pinned)
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 2
                                width: 16
                                height: 16
                                radius: 8
                                color: entry.pinned ? "#294641" : "#18262c"
                                border.width: 1
                                border.color: entry.pinned ? "#69cfc1" : "#37525a"
                                Text {
                                    anchors.centerIn: parent
                                    text: entry.pinned ? "★" : "☆"
                                    color: entry.pinned ? "#69cfc1" : "#9fb6b2"
                                    font.pixelSize: 10
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.togglePin(entry.id)
                                }
                            }
                        }
                    }
                    Text {
                        anchors.centerIn: parent
                        visible: resultList.count === 0
                        text: root.query.startsWith("file:") ? "No matching files" : root.query.startsWith("settings:") ? "No matching settings" : "No matching applications or settings"
                        color: "#a9bfbb"
                        font.pixelSize: 13
                    }
                }

                // Mouseover tooltip bar for menu app icons
                Rectangle {
                    id: menuTooltipBar
                    visible: !root.clipboardMode
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: menu.windowsMode ? searchBox.top : parent.bottom
                    anchors.bottomMargin: menu.windowsMode ? 6 : 42
                    height: 26
                    radius: 8
                    color: resultList.hoveredEntry ? "#22343a" : "transparent"
                    border.width: resultList.hoveredEntry ? 1 : 0
                    border.color: "#37525a"
                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                        color: "#f2f8f5"
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        text: {
                            var e = resultList.hoveredEntry
                            if (!e) return ""
                            var n = e.name || e.id || ""
                            var d = e.description || ""
                            return d.length > 0 ? (n + "  —  " + d) : n
                        }
                    }
                }
            }

            // ---- Right: places, alerts, power ----
            Rectangle {
                id: sidePane
                visible: menu.showSide
                width: visible ? 210 : 0
                anchors { right: parent.right; top: parent.top; bottom: parent.bottom; margins: 8 }
                radius: 10
                color: "#1f323a"

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 3

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "DINX"; color: "#f5faf8"; font.pixelSize: 18; font.weight: Font.Bold; Layout.leftMargin: 6; Layout.fillWidth: true }
                        RedbeanButton { compact: true; flat: true; label: root.dockVisible ? "Dock ✓" : "Dock"; accessibleName: "Toggle dock"; onTriggered: root.dockVisible = !root.dockVisible }
                        RedbeanButton { visible: menu.windowsMode; compact: true; flat: true; label: "Flow"; accessibleName: "Switch to Flow mode"; onTriggered: root.changeMode() }
                    }
                    Text { text: root.workspace + "  ·  " + root.clock; color: "#9fb6b2"; font.pixelSize: 11; Layout.leftMargin: 6; Layout.bottomMargin: 6 }

                    // Places (hidden while alerts are shown)
                    ColumnLayout {
                        visible: !root.alertsOpen
                        Layout.fillWidth: true
                        spacing: 2
                        RedbeanButton { Layout.fillWidth: true; alignLeft: true; flat: true; label: "Files"; iconName: "system-file-manager"; onTriggered: root.runAction("launcher.files", undefined, true) }
                        RedbeanButton { Layout.fillWidth: true; alignLeft: true; flat: true; label: "Control center"; iconName: "preferences-system"; onTriggered: root.runAction("system.controls", undefined, true) }
                        RedbeanButton { Layout.fillWidth: true; alignLeft: true; flat: true; label: "Packages"; iconName: "system-software-install"; onTriggered: root.runAction("system.packages", undefined, true) }
                        RedbeanButton { Layout.fillWidth: true; alignLeft: true; flat: true; label: "Network"; iconName: "network-wireless"; onTriggered: root.runAction("system.network", undefined, true) }
                        RedbeanButton { Layout.fillWidth: true; alignLeft: true; flat: true; label: "Bluetooth"; iconName: "bluetooth"; onTriggered: root.runAction("system.bluetooth", undefined, true) }
                        RedbeanButton { Layout.fillWidth: true; alignLeft: true; flat: true; label: "Audio"; iconName: "audio-card"; onTriggered: root.runAction("system.audio", undefined, true) }
                        RedbeanButton { Layout.fillWidth: true; alignLeft: true; flat: true; label: "Notifications"; iconName: "dialog-information"; onTriggered: root.alertsOpen = true }
                        Rectangle { Layout.fillWidth: true; Layout.topMargin: 4; Layout.bottomMargin: 4; height: 1; color: "#37525a" }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 3
                            RedbeanButton { compact: true; label: "−"; accessibleName: "Volume down"; onTriggered: root.runAction("audio.volume_down") }
                            RedbeanButton { compact: true; Layout.fillWidth: true; label: root.volume < 0 ? "Volume" : (root.muted ? "Muted" : root.volume + "%"); onTriggered: root.runAction("audio.toggle_mute") }
                            RedbeanButton { compact: true; label: "+"; accessibleName: "Volume up"; onTriggered: root.runAction("audio.volume_up") }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 3
                            RedbeanButton { compact: true; label: "−"; accessibleName: "Brightness down"; onTriggered: root.runAction("display.brightness_down") }
                            Text { text: "Brightness"; color: "#cfe0dc"; font.pixelSize: 12; horizontalAlignment: Text.AlignHCenter; Layout.fillWidth: true }
                            RedbeanButton { compact: true; label: "+"; accessibleName: "Brightness up"; onTriggered: root.runAction("display.brightness_up") }
                        }
                    }

                    // Alerts (replace places while open)
                    ColumnLayout {
                        visible: root.alertsOpen
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 6
                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: "Notifications"; color: "#78c7bd"; font.pixelSize: 12; font.weight: Font.Bold; Layout.fillWidth: true; Layout.leftMargin: 6 }
                            RedbeanButton { label: "Back"; compact: true; onTriggered: root.alertsOpen = false }
                        }
                        Flickable {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            contentHeight: noticeColumn.implicitHeight
                            Column {
                                id: noticeColumn
                                width: parent.width
                                spacing: 6
                                Text {
                                    visible: notifications.trackedNotifications.values.length === 0
                                    text: "No unread notifications"
                                    color: "#b2c6c2"
                                    font.pixelSize: 12
                                }
                                Repeater {
                                    model: notifications.trackedNotifications
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property var notice: modelData
                                        width: noticeColumn.width
                                        height: noticeBody.implicitHeight + 44
                                        radius: 9
                                        color: "#273941"
                                        Column {
                                            id: noticeBody
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.top: parent.top
                                            anchors.margins: 10
                                            spacing: 5
                                            Text { width: parent.width - 20; text: notice.appName + ": " + notice.summary; textFormat: Text.PlainText; color: "#f2f8f5"; font.pixelSize: 12; font.weight: Font.DemiBold; wrapMode: Text.Wrap }
                                            Text { width: parent.width - 20; text: notice.body; textFormat: Text.PlainText; color: "#b2c6c2"; font.pixelSize: 11; wrapMode: Text.Wrap; visible: text.length > 0 }
                                        }
                                        RedbeanButton {
                                            anchors.right: parent.right
                                            anchors.bottom: parent.bottom
                                            anchors.margins: 5
                                            label: "Dismiss"
                                            compact: true
                                            onTriggered: notice.dismiss()
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Item { Layout.fillHeight: !root.alertsOpen }

                    // Power: Win7-style Shut down + options
                    ColumnLayout {
                        id: powerBox
                        property bool open: false
                        Layout.fillWidth: true
                        spacing: 3
                        visible: menu.windowsMode
                        Connections { target: root; function onMenuOpenChanged() { powerBox.open = false } }
                        ColumnLayout {
                            visible: powerBox.open
                            Layout.fillWidth: true
                            spacing: 2
                            RedbeanButton { Layout.fillWidth: true; alignLeft: true; flat: true; label: "Lock"; onTriggered: root.runAction("session.lock", undefined, true) }
                            RedbeanButton { Layout.fillWidth: true; alignLeft: true; flat: true; label: "Log out"; onTriggered: root.runAction("session.logout", undefined, true) }
                            RedbeanButton { Layout.fillWidth: true; alignLeft: true; flat: true; label: "Restart"; onTriggered: root.runAction("session.restart", undefined, true) }
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            RedbeanButton { Layout.fillWidth: true; label: "Shut down"; emphasized: true; onTriggered: root.runAction("session.shutdown", undefined, true) }
                            RedbeanButton { label: powerBox.open ? "▾" : "▸"; accessibleName: "Power options"; onTriggered: powerBox.open = !powerBox.open }
                        }
                    }
                }
            }

            // Flow mode keeps power + mode controls in a slim footer
            RowLayout {
                visible: !menu.windowsMode && !root.alertsOpen
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 10 }
                spacing: 4
                RedbeanButton { compact: true; label: "Windows mode"; onTriggered: root.changeMode() }
                RedbeanButton { compact: true; label: "Alerts " + notifications.trackedNotifications.values.length; onTriggered: root.alertsOpen = true }
                Item { Layout.fillWidth: true }
                RedbeanButton { compact: true; label: "Lock"; onTriggered: root.runAction("session.lock", undefined, true) }
                RedbeanButton { compact: true; label: "Log out"; onTriggered: root.runAction("session.logout", undefined, true) }
                RedbeanButton { compact: true; label: "Restart"; onTriggered: root.runAction("session.restart", undefined, true) }
                RedbeanButton { compact: true; label: "Shut down"; emphasized: true; onTriggered: root.runAction("session.shutdown", undefined, true) }
            }
        }
    }
    }
}
