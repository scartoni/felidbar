pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import "../../layouts" as Layouts
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../components"
import "../../integrations"
import "../../themes/ColorSchemes"

// Ported from the YASB 2 widget named komorebi_active_layout.
Item {
    id: root

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings { theme: root.theme }

    component Settings: QtObject {
        required property Theme theme

        property int menuWidth: 312
        property color menuColor: theme.popup.background
        property color accentColor: theme.colors.accent
        property color textColor: theme.colors.text
        property color hoverColor: theme.colors.controlHover
        property color cardColor: Qt.tint(menuColor, Qt.alpha(accentColor, 0.09))
        property color secondaryTextColor: theme.colors.textSecondary
        property font rowFont
        rowFont.family: theme.menu.font.family
        rowFont.pixelSize: 13
        property font titleFont
        titleFont.family: theme.popup.font.family
        titleFont.pixelSize: 20
        titleFont.weight: Font.DemiBold
    }

    KomorebiWorkspacesModel {
        id: komorebi
        screenName: root.bar.screenName
    }

    KomorebiCommand {
        id: versionCheck
        args: ["--version"]
        shell: false
        timeout: 4000
        Component.onCompleted: run()
        onFinished: root.checkState()
    }

    KomorebiCommand {
        id: layoutCommand
        shell: false
        timeout: 4000
        onFailed: root.commandFailed = true
    }

    function windowAction(action: string) {
        if (!canTile)
            return
        commandFailed = false
        layoutMenu.close()
        layoutCommand.args = ["toggle-" + action]
        layoutCommand.run()
    }

    property bool commandFailed: false
    // Paused Komorebi ignores new pipe subscriptions, but still answers `state`.
    property string fallback: "checking"
    property var snapshot: null
    property string requested: ""
    readonly property bool busy: configQuery.running || serviceCommand.running || stateQuery.running || processCheck.running || settle.running
    readonly property bool online: komorebi.connected || fallback === "paused" || fallback === "running"
    readonly property bool installed: komorebi.connected || versionCheck.output.trim() !== ""
    readonly property bool stopped: installed && !komorebi.connected && fallback === "stopped"
    readonly property string activeName: layoutOptions.model.find(option => layoutKey(option[0]) === activeLayoutKey)?.[1] ?? layoutName
    readonly property string statusLabel: (serviceCommand.running || settle.running) && serviceCommand.args[0] === "start"
        ? ColorSchemes.translate("komorebi.starting") : paused ? ColorSchemes.translate("komorebi.paused")
        : online && activeName ? activeName : ColorSchemes.translate("komorebi." + (online ? "running" : fallback))

    function readWorkspace(state: var): var {
        const monitors = state?.monitors?.elements ?? []
        const name = root.bar.screenName.split("\\").pop().toUpperCase()
        const monitor = monitors.find(m => m.name?.toUpperCase() === name)
            ?? (monitors.length === 1 ? monitors[0] : null)
        const spaces = monitor?.workspaces
        const current = spaces?.elements?.[spaces.focused]
        if (!current)
            return null
        return {
            layout: current.layout?.Default ?? "",
            tile: current.tile === true,
            monocle: !!current.monocle_container,
            maximized: !!current.maximized_window
        }
    }

    function checkState(action = "") {
        if (komorebi.connected || busy || !installed)
            return
        requested = action
        stateQuery.run()
    }

    KomorebiCommand {
        id: stateQuery
        shell: false
        args: ["state"]
        format: "json"
        timeout: 3000
        onFinished: {
            if (komorebi.connected)
                return
            const value = data?.is_paused
            root.snapshot = root.readWorkspace(data)
            root.fallback = typeof value !== "boolean" ? "unknown" : value ? "paused" : "running"
            if ((root.requested === "resume" && value === true) || (root.requested === "pause" && value === false))
                root.sendCommand("toggle-pause")
        }
        onFailed: {
            root.snapshot = null
            if (!komorebi.connected)
                processCheck.run()
        }
    }

    Process {
        id: processCheck
        shell: false
        command: ["tasklist.exe", "/FI", "IMAGENAME eq komorebi.exe", "/FO", "CSV", "/NH"]
        timeout: 3000
        onFinished: {
            if (komorebi.connected)
                return
            root.fallback = !output.trim() || /komorebi\.exe/i.test(output) ? "unknown" : "stopped"
            if (root.requested === "start" && root.stopped)
                root.sendCommand("start")
        }
        onFailed: root.fallback = "unknown"
    }

    Timer {
        id: settle
        interval: 650
        onTriggered: root.checkState()
    }

    readonly property bool connected: komorebi.connected
    onConnectedChanged: {
        if (connected) {
            fallback = "checking"
            snapshot = null
            requested = ""
        } else if (installed && !busy) {
            settle.restart()
        }
    }

    // The legacy reload command does not apply a static JSON configuration.
    KomorebiCommand {
        id: configQuery
        args: ["configuration"]
        shell: false
        timeout: 4000
        onFinished: code => {
            const path = String(output ?? "").trim()
            if (code !== 0 || !root.online || !path || !FileStore.exists(path)) {
                root.commandFailed = true
                return
            }
            serviceCommand.args = ["replace-configuration", path]
            serviceCommand.run()
        }
        onFailed: root.commandFailed = true
    }

    KomorebiCommand {
        id: serviceCommand
        shell: false
        timeout: 12000
        onFinished: {
            root.commandFailed = false
            if (!komorebi.connected && args[0] !== "replace-configuration")
                settle.restart()
        }
        onFailed: root.commandFailed = true
    }

    function sendCommand(action: string) {
        serviceCommand.args = [action]
        serviceCommand.run()
    }

    function manage(action: string) {
        if (busy)
            return
        commandFailed = false
        if (action === "check" || action === "start" || (action === "pause" && !komorebi.connected))
            checkState(action === "pause" && paused ? "resume" : action)
        else if (action === "reload" && online && !paused)
            configQuery.run()
        else if (action === "pause" && komorebi.connected)
            sendCommand("toggle-pause")
        else if (action === "stop" && online)
            sendCommand("stop")
    }

    readonly property var workspace: connected ? komorebi.workspaces.find(ws => ws.active) ?? null : snapshot
    readonly property string layoutName: workspace?.layout ?? ""
    readonly property string activeLayoutKey: layoutKey(layoutName)
    readonly property bool paused: komorebi.connected ? komorebi.paused : fallback === "paused"
    readonly property bool canTile: online && !paused && !busy && !layoutCommand.running
    readonly property bool monocle: workspace?.monocle ?? false
    readonly property bool tiling: workspace?.tile ?? false

    function layoutKey(layout: string): string {
        return layout.toLowerCase().replace(/[-_ ]/g, "")
    }

    function layoutIcon(layout) {
        const name = layoutKey(layout)
        if (name === "bsp")
            return "\ue66b"
        if (name === "columns")
            return "\ue8ec"
        if (name === "rows")
            return "\uf101"
        if (name === "grid")
            return "\ue9b0"
        if (name === "scrolling")
            return "\ue8eb"
        if (name === "verticalstack" || name === "ultrawideverticalstack")
            return "\uf114"
        if (name === "horizontalstack")
            return "\ue8e9"
        if (name === "rightmainverticalstack")
            return "\uf7e4"
        return "\ue66b"
    }

    function chooseLayout(layout: string) {
        if (!canTile)
            return
        commandFailed = false
        layoutMenu.close()
        layoutCommand.args = ["change-layout", layout]
        layoutCommand.run()
    }

    function openMenu() {
        if (whkdPopup?.visible)
            return
        checkState()
        layoutMenu.open()
    }

    function openWhkdPopup() {
        if (!whkdPopup)
            whkdPopup = shortcutsComponent.createObject(root) as WhkdHotkeysPopup
        if (!whkdPopup || whkdPopup.visible)
            return
        const origin = mapToGlobal(0, 0)
        const gap = theme.popup.gap
        const px = origin.x
        const py = origin.y + height + gap
        whkdPopup.x = Math.round(Math.max(Screen.virtualX + 8,
            Math.min(px, Screen.virtualX + Screen.width - whkdPopup.width - 8)))
        whkdPopup.y = Math.round(Math.max(Screen.virtualY + 8,
            Math.min(py, Screen.virtualY + Math.min(Screen.height, Screen.desktopAvailableHeight) - whkdPopup.height - 8)))
        whkdPopup.open()
    }

    Component.onDestruction: whkdPopup?.hide()

    visible: installed
    implicitWidth: installed ? Math.ceil(content.implicitWidth) : 0
    implicitHeight: !installed ? 0 : 26

    component MenuGlyph: Text {
        font.family: root.theme.popup.iconFont.family
        font.weight: root.theme.popup.iconFont.weight
        font.variableAxes: root.theme.popup.iconFont.variableAxes
        font.pixelSize: 16
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        Accessible.ignored: true
    }

    component MenuHint: ToolTip {
        id: hint
        required property Button target
        parent: target
        popupType: Popup.Window
        readonly property PopupGraphics graphics: PopupGraphics { popup: hint }
        x: Math.round((target.width - width) / 2)
        y: -height - 6
        topInset: 0
        bottomInset: 0
        leftInset: 0
        rightInset: 0
        implicitWidth: implicitContentWidth + leftPadding + rightPadding
        implicitHeight: implicitContentHeight + topPadding + bottomPadding
        visible: (target.hovered || target.visualFocus) && layoutMenu.visible
        delay: 400
        text: target.text
        padding: 6
        horizontalPadding: 9
        contentItem: Text {
            text: hint.text
            font: root.settings.rowFont
            color: root.settings.textColor
        }
        background: Rectangle {
            radius: 9
            color: root.settings.menuColor
            border.color: root.theme.colors.cardBorder
        }
    }

    component Tile: Button {
        id: button
        property bool chosen: false
        property string glyph: ""
        property bool layoutTile: false
        property bool firstColumn: false
        property bool lastColumn: false
        property bool firstRow: true
        property bool lastRow: true
        readonly property color ink: chosen ? root.theme.colors.textOnAccent
            : (root.theme as Themes.FelidbarTheme)?.adjustContrast(root.settings.accentColor,
                surface.color.a > 0 ? surface.color : root.settings.menuColor, root.settings.textColor) ?? root.settings.textColor

        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: layoutTile ? 40 : 45
        leftInset: 0
        rightInset: 0
        leftPadding: 0
        rightPadding: 0
        topPadding: 0
        bottomPadding: 0
        opacity: enabled ? 1 : 0.68
        Accessible.checkable: true
        Accessible.checked: chosen
        Accessible.name: text

        MenuHint { target: button }

        HoverHandler { cursorShape: Qt.PointingHandCursor }

        background: Rectangle {
            id: surface
            radius: button.layoutTile || button.glyph ? 4 : height / 2
            topLeftRadius: button.firstColumn && button.firstRow ? 13 : radius
            topRightRadius: button.lastColumn && button.firstRow ? 13 : radius
            bottomLeftRadius: button.firstColumn && button.lastRow ? 13 : radius
            bottomRightRadius: button.lastColumn && button.lastRow ? 13 : radius
            color: button.chosen ? root.settings.accentColor
                : button.hovered || button.down ? root.settings.hoverColor
                : button.layoutTile || button.glyph ? root.settings.cardColor
                : Qt.tint(root.settings.menuColor, Qt.alpha(root.settings.accentColor, 0.05))
            border.width: button.visualFocus ? 2 : 0
            border.color: button.ink
        }

        contentItem: Item {
            MenuGlyph {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 6
                text: button.glyph
                color: button.chosen ? button.ink : root.settings.secondaryTextColor
            }
            Text {
                width: parent.width
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 5
                text: button.text
                color: button.chosen ? button.ink : root.settings.textColor
                font.family: root.settings.rowFont.family
                font.pixelSize: 11
                font.weight: Font.DemiBold
                horizontalAlignment: Text.AlignHCenter
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 10
            }
        }
    }

    component ServiceButton: Button {
        id: action
        required property string operation
        required property string glyph
        readonly property color tone: operation === "stop" ? root.theme.colors.critical : root.settings.accentColor
        readonly property color fill: Qt.tint(root.settings.menuColor, Qt.alpha(tone,
            hovered || down ? 0.23 : operation === "stop" ? 0.13 : 0.09))
        readonly property color ink: !enabled ? root.settings.secondaryTextColor
            : (root.theme as Themes.FelidbarTheme)?.adjustContrast(tone, fill, root.settings.textColor) ?? root.settings.textColor
        Layout.preferredWidth: 30
        Accessible.name: text
        MenuHint { target: action }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        implicitHeight: 30
        enabled: !root.busy && (operation === "reload" ? root.canTile : operation !== "stop" || root.online)
        opacity: enabled ? 1 : 0.56
        leftPadding: 0
        rightPadding: 0
        topPadding: 0
        bottomPadding: 0
        onClicked: root.manage(operation)
        background: Rectangle {
            radius: action.down ? 8 : height / 2
            color: action.enabled ? action.fill : root.settings.cardColor
            border.width: action.visualFocus ? 1 : 0
            border.color: action.ink
        }
        contentItem: MenuGlyph {
            text: action.glyph
            color: action.ink
            font.pixelSize: 18
        }
    }

    Row {
        id: content
        height: root.height
        spacing: 4

        Text {
            id: layoutGlyph

            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: root.activeLayoutKey === "columns" ? 0 : 1
            text: root.layoutIcon(root.layoutName)
            color: layoutHover.color
            font.family: root.theme.bar.iconFont.family
            font.weight: root.theme.bar.iconFont.weight
            font.variableAxes: root.theme.bar.iconFont.variableAxes
            // Columns has a shorter drawing than the other layout glyphs.
            font.pixelSize: root.activeLayoutKey === "columns" ? 20 : 19

            BarIconHover {
                id: layoutHover
                theme: root.theme
                baseColor: root.online ? root.theme.colors.accent : root.theme.colors.textSecondary
                hovered: layoutArea.containsMouse
            }
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.paused && root.bar.widgetText.KomorebiLayout
            text: ColorSchemes.translate("komorebi.paused")
            textFormat: Text.PlainText
            color: layoutHover.color
            font: root.theme.bar.font
        }
    }

    MouseArea {
        id: layoutArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton

        onClicked: function(mouse) {
            if (mouse.button === Qt.LeftButton) {
                if (layoutMenu.visible)
                    layoutMenu.close()
                else
                    root.openMenu()
            }
            else if (!root.online || root.busy)
                return
            else if (mouse.button === Qt.MiddleButton) {
                if (root.canTile)
                    root.windowAction("monocle")
            }
            else
                root.manage("pause")
        }
    }

    BarInfoToolTip {
        bar: root.bar
        anchorItem: layoutGlyph
        hoverRequested: layoutArea.containsMouse && !layoutArea.pressed && !layoutMenu.visible && !root.whkdPopup?.visible
        tonalDetail: true
        text: ColorSchemes.translate("komorebi.activeLayout")
        detail: root.statusLabel
    }

    HoverHandler { id: triggerHover }

    Popup {
        id: layoutMenu
        property bool openShortcutsAfterClose: false

        Component.onCompleted: Qt.callLater(() => (root.bar as Layouts.PopupWatchingBar)?.watchCustomPopup(layoutMenu, {
            triggerHovered: Qt.binding(() => triggerHover.hovered),
            popupHovered: Qt.binding(() => panelHover.hovered),
            popupVisible: Qt.binding(() => layoutMenu.visible),
            openPreview: () => root.openMenu(),
            closePreview: () => layoutMenu.close()
        }))
        parent: root
        popupType: Popup.Window
        readonly property PopupGraphics graphics: PopupGraphics { popup: layoutMenu }
        width: root.settings.menuWidth
        height: Math.min(302,
            root.Screen.desktopAvailableHeight - root.bar.height - 16)
        x: 0
        y: root.height + root.theme.popup.gap
        padding: 13
        leftPadding: padding
        rightPadding: padding
        topPadding: 11
        bottomPadding: 12
        margins: 8
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        onOpened: {
            viewport.contentY = 0
            contentItem.Window.window?.requestActivate()
        }
        onClosed: {
            if (openShortcutsAfterClose)
                Qt.callLater(root.openWhkdPopup)
            openShortcutsAfterClose = false
        }

        enter: Transition {
            NumberAnimation { property: "opacity"; from: 0; to: 1; duration: root.theme.menu.openDuration }
        }

        background: Rectangle {
            color: ColorSchemes.popupSurface(root.settings.menuColor)
            radius: (root.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? 24
            border.width: (root.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: root.theme.popup.border
        }

        contentItem: Flickable {
            id: viewport
            clip: true
            contentWidth: width
            contentHeight: menuContent.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            HoverHandler { id: panelHover }
            ColumnLayout {
            id: menuContent
            width: viewport.width
            spacing: 8

            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: 51
                spacing: 4
                Item {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    implicitHeight: 51
                    Row {
                        spacing: 5
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 6
                            height: 6
                            radius: 3
                            color: !root.online ? root.theme.colors.critical
                                : root.paused ? root.theme.colors.warning : root.theme.colors.success
                        }
                        Text {
                            text: ColorSchemes.translate("gettingStarted.komorebi")
                            color: root.settings.secondaryTextColor
                            font.family: root.settings.rowFont.family
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }
                    }
                    Text {
                        y: 12
                        width: parent.width
                        height: 25
                        text: root.statusLabel
                        textFormat: Text.PlainText
                        color: root.settings.textColor
                        font: root.settings.titleFont
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 12
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                    }
                    Text {
                        anchors.bottom: parent.bottom
                        visible: root.online && !root.paused && root.activeName !== ""
                        text: ColorSchemes.translate("komorebi.activeLayout")
                        color: root.settings.secondaryTextColor
                        font.family: root.settings.rowFont.family
                        font.pixelSize: 10
                    }
                }
                ServiceButton {
                    operation: root.stopped ? "start" : root.online ? "pause" : "check"
                    glyph: operation === "check" ? "\ue8b6" : root.online && !root.paused ? "\ue034" : "\ue037"
                    text: ColorSchemes.translate(operation === "check" ? "komorebi.check" : root.stopped ? "komorebi.start" : root.paused ? "komorebi.resume" : "common.pause")
                }
                ServiceButton { operation: "reload"; glyph: "\ue5d5"; text: ColorSchemes.translate("komorebi.reload") }
                ServiceButton { operation: "stop"; glyph: "\ue047"; text: ColorSchemes.translate("komorebi.stop") }
            }

            GridLayout {
                Layout.fillWidth: true
                enabled: root.canTile
                columns: 3
                columnSpacing: 3
                rowSpacing: 3
                uniformCellWidths: true

                Repeater {
                    id: layoutOptions
                    model: [
                        // Pane coordinates in the 29 x 22 miniature.
                        ["bsp", ColorSchemes.translate("komorebi.bsp"), [[0,0,12,22],[14,0,15,10],[14,12,6.5,10],[22.5,12,6.5,10]]],
                        ["columns", ColorSchemes.translate("komorebi.columns"), [[0,0,5.75,22],[7.75,0,5.75,22],[15.5,0,5.75,22],[23.25,0,5.75,22]]],
                        ["rows", ColorSchemes.translate("komorebi.rows"), [[0,0,29,4],[0,6,29,4],[0,12,29,4],[0,18,29,4]]],
                        ["vertical-stack", ColorSchemes.translate("komorebi.verticalStack"), [[0,0,16,22],[18,0,11,6],[18,8,11,6],[18,16,11,6]]],
                        ["right-main-vertical-stack", ColorSchemes.translate("komorebi.stackMainOnTheRight"), [[13,0,16,22],[0,0,11,6],[0,8,11,6],[0,16,11,6]]],
                        ["horizontal-stack", ColorSchemes.translate("komorebi.horizontalStack"), [[0,0,29,12],[0,14,8.33,8],[10.33,14,8.33,8],[20.66,14,8.33,8]]],
                        ["ultrawide-vertical-stack", ColorSchemes.translate("komorebi.ultrawideVerticalStack"), [[8,0,13,22],[0,0,6,22],[23,0,6,10],[23,12,6,10]]],
                        ["grid", ColorSchemes.translate("komorebi.grid"), [[0,0,13.5,10],[15.5,0,13.5,10],[0,12,13.5,10],[15.5,12,13.5,10]]],
                        ["scrolling", ColorSchemes.translate("komorebi.scrolling"), [[0,0,4,22],[6,0,17,22],[25,0,4,22]]]
                    ]

                    delegate: Tile {
                        id: choice
                        required property int index
                        required property var modelData
                        layoutTile: true
                        firstColumn: index % 3 === 0
                        lastColumn: index % 3 === 2
                        firstRow: index < 3
                        lastRow: index >= 6
                        text: modelData[1]
                        chosen: root.activeLayoutKey === root.layoutKey(modelData[0])
                        onClicked: root.chooseLayout(modelData[0])
                        contentItem: Item {
                            Item {
                                anchors.centerIn: parent
                                width: 29
                                height: 22
                                Repeater {
                                    model: choice.modelData[2]
                                    delegate: Rectangle {
                                        required property var modelData
                                        x: modelData[0]
                                        y: modelData[1]
                                        width: modelData[2]
                                        height: modelData[3]
                                        radius: 1.5
                                        color: choice.ink
                                    }
                                }
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 3
                enabled: root.canTile
                Tile {
                    firstColumn: true
                    glyph: "\ue8ec"
                    text: ColorSchemes.translate("komorebi.tiling")
                    chosen: root.tiling
                    onClicked: root.windowAction("tiling")
                }
                Tile {
                    glyph: "\ue5d0"
                    text: ColorSchemes.translate("komorebi.monocle")
                    chosen: root.monocle
                    onClicked: root.windowAction("monocle")
                }
                Tile {
                    Accessible.checkable: false
                    glyph: "\ue3e0"
                    text: ColorSchemes.translate("komorebi.float")
                    onClicked: root.windowAction("float")
                }
                Tile {
                    lastColumn: true
                    glyph: "\ue3c6"
                    text: ColorSchemes.translate("komorebi.maximize")
                    chosen: root.workspace?.maximized ?? false
                    onClicked: root.windowAction("maximize")
                }
            }

            Tile {
                id: hotkeys
                implicitHeight: 33
                Accessible.checkable: false
                text: ColorSchemes.translate("komorebi.whkdHotkeys")
                leftPadding: 10
                rightPadding: 8
                contentItem: RowLayout {
                    spacing: 9
                    MenuGlyph { text: "\ue312"; color: hotkeys.ink }
                    Text {
                        Layout.fillWidth: true
                        text: hotkeys.text
                        color: root.settings.textColor
                        font.family: root.settings.rowFont.family
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    MenuGlyph { text: "\ue5cc"; color: hotkeys.ink }
                }
                onClicked: {
                    layoutMenu.openShortcutsAfterClose = true
                    layoutMenu.close()
                }
            }

            Text {
                visible: root.commandFailed
                Layout.fillWidth: true
                text: ColorSchemes.translate("komorebi.commandFailed")
                font: root.settings.rowFont
                color: root.theme.colors.critical
                wrapMode: Text.Wrap
            }
            }
        }
    }

    property WhkdHotkeysPopup whkdPopup: null
    Component {
        id: shortcutsComponent
        WhkdHotkeysPopup {
            id: shortcutsPanel
            property bool returnToLayout: false
            anchor: root
            theme: root.theme
            width: Math.min(448, Math.max(260, root.Screen.width - 16))
            height: Math.min(492, Math.max(245, root.Screen.desktopAvailableHeight * 0.7))
            onBackRequested: {
                returnToLayout = true
                close()
            }
            onVisibleChanged: {
                if (!visible && returnToLayout) {
                    returnToLayout = false
                    Qt.callLater(root.openMenu)
                }
            }
            readonly property Timer unload: Timer {
                interval: 10000
                running: !shortcutsPanel.visible && !shortcutsPanel.busy
                onTriggered: {
                    root.whkdPopup = null
                    shortcutsPanel.destroy()
                }
            }
        }
    }
}
