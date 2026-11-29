import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Services.SystemTray

ShellRoot {
    id: root

    property bool panelTop: false
    property bool menuOpen: false
    property bool alertsOpen: false
    property string mode: "windows"
    property string category: "All apps"
    property string query: ""
    property var pins: []
    property var results: []
    property string clock: "--:--"
    property string workspace: "WS -"
    property int volume: -1
    property bool muted: false
    property string message: "Ready"
    property int selectedIndex: 0
    property var actionQueue: []
    property var activeAction: null
    property string snapshotQuery: ""
    property string snapshotCategory: ""
    property bool snapshotPending: false
    readonly property int panelHeight: 52
    readonly property var categories: ["All apps", "Internet", "Office", "Graphics", "System", "Utilities"]
    readonly property var commands: ({
        "lock": "session.lock", "logout": "session.logout", "shutdown": "session.shutdown",
        "restart": "session.restart", "volume up": "audio.volume_up",
        "volume down": "audio.volume_down", "mute": "audio.toggle_mute",
        "brightness up": "display.brightness_up", "brightness down": "display.brightness_down",
        "network": "system.network", "bluetooth": "system.bluetooth",
        "audio": "system.audio", "packages": "system.packages",
        "control center": "system.controls", "notifications": "notifications.open",
        "record": "record.toggle", "tags": "workspace.scroll"
    })
    readonly property var quickActions: [
        { label: "Focus prev", id: "focus.previous" }, { label: "Focus next", id: "focus.next" },
        { label: "Workspace prev", id: "workspace.previous" }, { label: "Workspace next", id: "workspace.next" },
        { label: "Volume −", id: "audio.volume_down" }, { label: "Volume +", id: "audio.volume_up" },
        { label: "Mute", id: "audio.toggle_mute" }, { label: "Bright −", id: "display.brightness_down" },
        { label: "Bright +", id: "display.brightness_up" }, { label: "Record", id: "record.toggle" },
        { label: "Tags", id: "workspace.scroll" }, { label: "Network", id: "system.network" },
        { label: "Bluetooth", id: "system.bluetooth" }, { label: "Audio", id: "system.audio" },
        { label: "Packages", id: "system.packages" }, { label: "Controls", id: "system.controls" }
    ]

    function requestSnapshot() { snapshotPending = true; snapshotDelay.restart() }
    function refreshStatus() {
        if (!statusProcess.running)
            statusProcess.exec(["/usr/bin/redbeanctl", "status"])
    }
    function runNextAction() {
        if (actionProcess.running || actionQueue.length === 0) return
        activeAction = actionQueue.shift()
        actionProcess.exec(["/usr/bin/redbeanctl"].concat(activeAction.argv))
    }
    function runAction(id, argument, closeMenu, refresh) {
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
            Qt.callLater(function() { searchInput.forceActiveFocus() })
        } else if (showAlerts === true && !alertsOpen) {
            alertsOpen = true
        } else {
            menuOpen = false
        }
    }
    function pinLabel(id) {
        if (id === "pcmanfm-qt.desktop" || id === "pcmanfm.desktop") return "Files"
        if (id === "org.dinx.Deetty.desktop") return "Terminal"
        if (id === "firefox.desktop") return "Browser"
        if (id === "org.dinx.Dintor.desktop") return "Editor"
        if (id === "octopi.desktop") return "Packages"
        if (id === "dinxpanel.desktop") return "Controls"
        return id.replace(/\.desktop$/, "")
    }

    Component.onCompleted: { requestSnapshot(); refreshStatus() }
    onQueryChanged: { selectedIndex = 0; requestSnapshot() }
    onCategoryChanged: { selectedIndex = 0; requestSnapshot() }

    Timer {
        id: snapshotDelay
        interval: 150
        onTriggered: {
            if (snapshotProcess.running) return
            root.snapshotPending = false
            root.snapshotQuery = root.query
            root.snapshotCategory = root.mode === "flow" ? "All apps" : root.category
            snapshotProcess.exec(["/usr/bin/redbeanctl", "snapshot", root.snapshotQuery,
                                  root.snapshotCategory, root.mode === "flow" ? "24" : "18"])
        }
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
                    root.pins = Array.isArray(state.pins) ? state.pins : []
                    if (root.snapshotQuery === root.query &&
                        root.snapshotCategory === (root.mode === "flow" ? "All apps" : root.category)) {
                        root.results = Array.isArray(state.results) ? state.results : []
                        root.selectedIndex = Math.min(root.selectedIndex, Math.max(0, root.results.length - 1))
                    }
                } catch (error) { root.message = "Unable to read launcher data" }
            } else root.message = "Launcher data unavailable"
            if (root.snapshotPending || root.snapshotQuery !== root.query ||
                root.snapshotCategory !== (root.mode === "flow" ? "All apps" : root.category))
                Qt.callLater(root.requestSnapshot)
        }
    }
    Process {
        id: statusProcess
        stdout: StdioCollector { id: statusOutput }
        onExited: (code, status) => {
            if (code !== 0) return
            try {
                var state = JSON.parse(statusOutput.text)
                root.clock = String(state.clock || "--:--")
                root.workspace = String(state.workspace || "WS -")
                root.volume = Number(state.volume)
                root.muted = state.muted === true
            } catch (error) { root.message = "Status unavailable" }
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

    NotificationServer {
        id: notifications
        onNotification: (notification) => { notification.tracked = true }
    }

    PanelWindow {
        id: panel
        anchors { left: true; right: true; top: root.panelTop; bottom: !root.panelTop }
        implicitHeight: root.panelHeight
        exclusiveZone: root.panelHeight
        color: "#142228"

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 7
            RedbeanButton { label: "Zenkai"; emphasized: true; iconName: "system-search"; onTriggered: root.runAction("launcher.zenkai") }
            RedbeanButton { label: "Start"; iconName: "view-app-grid-symbolic"; onTriggered: root.toggleMenu(false) }
            RedbeanButton { label: "Files"; iconName: "system-file-manager"; onTriggered: root.runAction("launcher.files") }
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
                            required property string modelData
                            label: root.pinLabel(modelData)
                            compact: true
                            iconName: modelData === "pcmanfm-qt.desktop" ? "system-file-manager" : "application-x-executable"
                            onTriggered: root.runAction("app.launch", modelData)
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
                label: "Alerts " + notifications.trackedNotifications.values.length
                compact: true
                iconName: "dialog-information"
                onTriggered: root.toggleMenu(true)
            }
            RedbeanButton {
                label: root.workspace
                compact: true
                onTriggered: root.runAction("workspace.next")
            }
            RedbeanButton {
                label: root.volume < 0 ? "Audio" : (root.muted ? "Muted " : "Vol ") + root.volume + "%"
                compact: true
                onTriggered: root.runAction("audio.toggle_mute")
            }
            Text { text: root.clock; color: "#f1f7f5"; font.pixelSize: 14; font.weight: Font.DemiBold }
            RedbeanButton { label: root.mode === "windows" ? "Windows" : "Flow"; compact: true; onTriggered: root.changeMode() }
        }
    }

    PanelWindow {
        id: menu
        screen: panel.screen
        anchors { left: true; top: root.panelTop; bottom: !root.panelTop }
        margins { top: root.panelTop ? root.panelHeight : 0; bottom: root.panelTop ? 0 : root.panelHeight; left: 10 }
        implicitWidth: Math.min(920, screen ? screen.width - 20 : 920)
        implicitHeight: Math.min(710, screen ? screen.height - root.panelHeight - 20 : 710)
        exclusionMode: ExclusionMode.Ignore
        focusable: true
        visible: root.menuOpen
        color: "#19282e"
        Shortcut { sequence: "Escape"; enabled: root.menuOpen; onActivated: root.menuOpen = false }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 12
            RowLayout {
                Layout.fillWidth: true
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text { text: root.mode === "windows" ? "Start here" : "Quick launch"; color: "#f5faf8"; font.pixelSize: 24; font.weight: Font.Bold }
                    Text { text: "Apps, settings, files and system controls"; color: "#abc3be"; font.pixelSize: 12 }
                }
                RedbeanButton { label: root.mode === "windows" ? "Switch to Flow" : "Switch to Windows"; onTriggered: root.changeMode() }
                RedbeanButton { label: "Close"; onTriggered: root.menuOpen = false }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 46
                color: "#23353b"
                radius: 10
                border.width: searchInput.activeFocus ? 2 : 1
                border.color: searchInput.activeFocus ? "#69cfc1" : "#3a5357"
                TextInput {
                    id: searchInput
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter
                    color: "#f5faf8"
                    selectionColor: "#2f938a"
                    font.pixelSize: 15
                    text: root.query
                    onTextChanged: root.query = text
                    Keys.onEscapePressed: root.menuOpen = false
                    Keys.onReturnPressed: root.launchFirst()
                    Keys.onEnterPressed: root.launchFirst()
                    Keys.onDownPressed: root.selectedIndex = Math.min(root.selectedIndex + 1, root.results.length - 1)
                    Keys.onUpPressed: root.selectedIndex = Math.max(0, root.selectedIndex - 1)
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.mode === "flow" ? "Type to launch…" : "Search apps, settings, file:…"
                        color: "#aec2be"
                        font.pixelSize: 15
                        visible: !searchInput.text.length
                    }
                }
            }
            Text {
                text: "Enter opens selection  ·  ↑↓ choose  ·  Escape closes  ·  file: and settings: search directly"
                color: "#a8c2bd"
                font.pixelSize: 11
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12
                ColumnLayout {
                    visible: root.mode === "windows"
                    Layout.preferredWidth: visible ? 128 : 0
                    Layout.fillHeight: true
                    spacing: 4
                    Repeater {
                        model: root.categories
                        delegate: RedbeanButton {
                            required property string modelData
                            label: modelData
                            selected: root.category === modelData
                            Layout.fillWidth: true
                            onTriggered: root.category = modelData
                        }
                    }
                    Item { Layout.fillHeight: true }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 8
                    Text {
                        text: root.query.startsWith("file:") ? "FILES" : (root.query.startsWith("settings:") ? "SETTINGS" : root.mode === "flow" ? "QUICK LAUNCH" : root.category.toUpperCase())
                        color: "#78c7bd"
                        font.pixelSize: 11
                        font.weight: Font.Bold
                    }
                    ListView {
                        id: resultList
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        spacing: 6
                        model: root.results
                        currentIndex: root.selectedIndex
                        onCurrentIndexChanged: if (currentIndex >= 0) positionViewAtIndex(currentIndex, ListView.Contain)
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            readonly property var entry: modelData
                            width: ListView.view.width - 6
                            height: 66
                            radius: 10
                            color: index === root.selectedIndex ? "#294641" : "#22333a"
                            border.color: index === root.selectedIndex ? "#55ada1" : "#30464b"
                            border.width: 1
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.openResult(entry)
                            }
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 8
                                spacing: 8
                                Image {
                                    Layout.preferredWidth: 34
                                    Layout.preferredHeight: 34
                                    source: Quickshell.iconPath(entry.icon || (entry.kind === "file" ? "text-x-generic" : "application-x-executable"), "application-x-executable")
                                    fillMode: Image.PreserveAspectFit
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 2
                                    Text { text: entry.name || entry.id; color: "#f2f8f5"; font.pixelSize: 14; font.weight: Font.DemiBold; elide: Text.ElideRight; Layout.fillWidth: true }
                                    Text { text: entry.description || ""; color: "#b2c6c2"; font.pixelSize: 11; elide: Text.ElideRight; Layout.fillWidth: true }
                                }
                                RedbeanButton {
                                    visible: entry.kind === "app"
                                    compact: true
                                    label: entry.pinned ? "Unpin" : "Pin"
                                    onTriggered: root.togglePin(entry.id)
                                }
                                RedbeanButton {
                                    visible: entry.kind === "app"
                                    compact: true
                                    label: "Manage"
                                    onTriggered: root.runAction("app.manage", entry.id, true)
                                }
                            }
                        }
                        Text {
                            anchors.centerIn: parent
                            visible: resultList.count === 0
                            text: root.query.startsWith("file:") ? "No matching files" : root.query.startsWith("settings:") ? "No matching settings" : "No matching applications or settings"
                            color: "#b2c6c2"
                            font.pixelSize: 13
                        }
                    }
                }
                ColumnLayout {
                    visible: root.alertsOpen
                    Layout.preferredWidth: visible ? 240 : 0
                    Layout.fillHeight: true
                    spacing: 8
                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "ALERTS"; color: "#78c7bd"; font.pixelSize: 11; font.weight: Font.Bold; Layout.fillWidth: true }
                        RedbeanButton { label: "Hide"; compact: true; onTriggered: root.alertsOpen = false }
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
            }
            Rectangle { Layout.fillWidth: true; height: 1; color: "#3a5052" }
            Flickable {
                Layout.fillWidth: true
                implicitHeight: 42
                clip: true
                contentWidth: quickRow.implicitWidth
                contentHeight: height
                flickableDirection: Flickable.HorizontalFlick
                Row {
                    id: quickRow
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 5
                    Repeater {
                        model: root.quickActions
                        delegate: RedbeanButton {
                            required property var modelData
                            label: modelData.label
                            compact: true
                            onTriggered: root.runAction(modelData.id)
                        }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                RedbeanButton { label: "Files"; iconName: "system-file-manager"; onTriggered: root.runAction("launcher.files", undefined, true) }
                RedbeanButton { label: "Zenkai"; emphasized: true; iconName: "system-search"; onTriggered: root.runAction("launcher.zenkai", undefined, true) }
                Item { Layout.fillWidth: true }
                RedbeanButton { label: "Lock"; onTriggered: root.runAction("session.lock", undefined, true) }
                RedbeanButton { label: "Log out"; onTriggered: root.runAction("session.logout", undefined, true) }
                RedbeanButton { label: "Restart"; onTriggered: root.runAction("session.restart", undefined, true) }
                RedbeanButton { label: "Shutdown"; onTriggered: root.runAction("session.shutdown", undefined, true) }
            }
        }
    }
}
