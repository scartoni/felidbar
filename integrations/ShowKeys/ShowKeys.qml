pragma Singleton
pragma ComponentBehavior: Bound

// Adapted from amnweb.showkeys v1, Copyright (c) 2026 amnweb, MIT (see LICENSE).
// https://github.com/amnweb/yasb-addons/tree/main/widgets/amnweb/showkeys/1
import QtQuick
import Yasb
import Yasb.Bar
import Yasb.Common
import "../../themes/ColorSchemes"
import "../../layouts/scartoni.felidbar" as Addon

PopupWindow {
    id: overlay

    property BarBase host: null
    property var bars: []
    readonly property string activationPath: Addon.Storage.file("ShowKeys/enabled.txt")
    property bool requested: activationPath !== "" && FileStore.exists(activationPath)
        && FileStore.read(activationPath).trim() === "on"
    property bool quitting: false
    readonly property var paletteSource: host?.theme ?? null
    readonly property bool capturing: reader.running && !stopping
    property bool stopping: false
    property bool unavailable: false
    readonly property int displayTime: ColorSchemes.options.keyDisplayTime
    readonly property string placement: ColorSchemes.options.keyPlacement

    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint | Qt.NoDropShadowWindowHint
        | Qt.WindowTransparentForInput | Qt.WindowDoesNotAcceptFocus
    width: host?.Screen.width ?? 1
    height: 86
    x: host?.Screen.virtualX ?? 0
    y: (host?.Screen.virtualY ?? 0) + (placement === "top" ? 88
        : placement === "center" ? Math.round(((host?.Screen.height ?? 0) - height) / 2)
        : (host?.Screen.height ?? 0) - height - 88)

    function clearKeys() {
        showing.stop()
        hide()
        panel.opacity = 0
        keys.clear()
    }

    function stop() {
        clearKeys()
        if (reader.running && !stopping) {
            stopping = true
            reader.kill()
        }
    }

    // A reload can create the replacement bar before or after releasing the old one.
    function attach(source: BarBase) {
        if (!bars.includes(source))
            bars = bars.concat([source])
        Qt.callLater(syncReader)
    }

    function release(source: BarBase) {
        bars = bars.filter(item => item && item !== source)
        if (host === source) {
            clearKeys()
            host = null
        }
        Qt.callLater(syncReader)
    }

    function syncReader() {
        if (quitting || !requested || !bars.length) {
            stop()
            return
        }
        if (!host)
            host = bars[0]
        if (host && !stopping && !reader.running && !unavailable)
            reader.run()
    }

    function toggle(source: BarBase) {
        if (!source || stopping || quitting)
            return
        const next = !requested
        // Commit immediately, independently of pending edits in the shortcuts page.
        const saved = activationPath !== "" && FileStore.write(activationPath, next ? "on" : "off")
        if (!saved) {
            Notifier.toast("Show Keys", ColorSchemes.translate("showKeys.saveFailed"))
            if (next)
                return
        }
        requested = next
        clearKeys()
        host = source
        unavailable = false
        syncReader()
    }

    function preview(source: BarBase) {
        if (!source)
            return
        if (!reader.running)
            host = source
        clearKeys()
        for (const name of ["Ctrl", "Shift", "S"])
            keys.append({ name, down: name !== "Shift", leaving: false })
        show()
        showing.restart()
    }

    function pressKey(name: string) {
        let found = false
        for (let i = 0; i < keys.count; i++) {
            const key = keys.get(i)
            if (key.name === name && !key.leaving) {
                keys.setProperty(i, "down", true)
                found = true
            }
        }
        if (!found) {
            for (let i = 0; i < keys.count; i++) {
                if (!keys.get(i).down)
                    keys.setProperty(i, "leaving", true)
            }
            keys.append({ name, down: true, leaving: false })
        }
        show()
        showing.restart()
    }

    function releaseKey(name: string) {
        for (let i = 0; i < keys.count; i++) {
            if (keys.get(i).name === name)
                keys.setProperty(i, "down", false)
        }
    }

    Connections {
        target: Qt.application
        function onAboutToQuit() {
            overlay.quitting = true
            overlay.stop()
        }
    }

    Process {
        id: reader
        command: [(Environment.value("SystemRoot") || "C:\\Windows") + "\\System32\\WindowsPowerShell\\v1.0\\powershell.exe",
            "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-File",
            FileStore.resolve(Qt.resolvedUrl("keys.ps1").toString())]
        format: "lines"
        onReceived: line => {
            if (!overlay.capturing || ColorSchemes.shortcutCapture)
                return
            if (line[0] === "+")
                overlay.pressKey(line.slice(1))
            else if (line[0] === "-")
                overlay.releaseKey(line.slice(1))
        }
        function ended() {
            overlay.unavailable = !overlay.stopping
            overlay.stopping = false
            overlay.clearKeys()
            if (!overlay.unavailable && overlay.requested && !overlay.quitting)
                Qt.callLater(overlay.syncReader)
        }
        onFinished: ended()
        onFailed: ended()
    }

    ListModel { id: keys }

    Rectangle {
        id: panel
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 6 * (1 - opacity)
        opacity: 0
        width: row.width + 24
        height: 70
        radius: 24
        color: overlay.paletteSource?.colors.background ?? "transparent"
        border.color: overlay.paletteSource?.colors.cardBorder ?? "transparent"

        Row {
            id: row
            anchors.centerIn: parent
            Repeater {
                model: keys
                delegate: Item {
                    id: cap
                    required property int index
                    required property string name
                    required property bool down
                    required property bool leaving
                    property real shown: 1
                    width: (face.width + 6) * shown
                    height: 46
                    onLeavingChanged: if (leaving) shown = 0
                    onShownChanged: if (leaving && shown === 0 && index >= 0) keys.remove(index)
                    Behavior on shown { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                    Rectangle {
                        id: face
                        anchors.centerIn: parent
                        width: Math.max(46, label.implicitWidth + 26)
                        height: 46
                        scale: cap.shown * (cap.down ? 0.96 : 1)
                        opacity: cap.shown
                        radius: cap.down ? 13 : 20
                        color: (cap.down ? overlay.paletteSource?.colors.accent : overlay.paletteSource?.colors.card) ?? "transparent"
                        Behavior on radius { NumberAnimation { duration: 130 } }
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Text {
                            id: label
                            anchors.centerIn: parent
                            text: cap.name
                            textFormat: Text.PlainText
                            font.family: overlay.paletteSource?.popup.font.family ?? ""
                            font.pixelSize: 20
                            font.weight: Font.DemiBold
                            color: (cap.down ? overlay.paletteSource?.colors.textOnAccent : overlay.paletteSource?.colors.text) ?? "transparent"
                        }
                    }
                }
            }
        }
    }
    SequentialAnimation {
        id: showing
        onFinished: overlay.clearKeys()
        NumberAnimation { target: panel; property: "opacity"; to: 1; duration: 150; easing.type: Easing.OutCubic }
        PauseAnimation { duration: overlay.displayTime }
        NumberAnimation { target: panel; property: "opacity"; to: 0; duration: 150; easing.type: Easing.InCubic }
    }
}
