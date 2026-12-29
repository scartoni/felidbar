pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../../components"
import "../../themes/ColorSchemes"

Item {
    id: root

    component Settings: QtObject {
        required property Theme theme
        property int popupWidth: 360
        property int popupHeight: 420
        property string icon: "\ue14f"
        property int iconSize: theme.bar.iconFont.pixelSize - (icon === "\ue14f" ? 1 : 0)
        property string hotkey: ColorSchemes.savedShortcuts.clipboard
        property color textColor: theme.colors.text
        property color cardColor: theme.colors.card
        property color entryColor: Qt.tint(cardColor, Qt.alpha(theme.colors.controlHover, 0.55))
        property color cardHoverColor: theme.colors.controlHover
        property color accent: theme.colors.accent
        property color tonalColor: Qt.tint(theme.popup.background, Qt.alpha(accent, 0.16))
        property color secondaryTextColor: theme.colors.textSecondary
        property color popupColor: theme.popup.background
        property font titleFont
        titleFont.family: theme.popup.font.family
        titleFont.pixelSize: 22
        titleFont.weight: Font.DemiBold
    }

    component Symbol: Text {
        color: root.settings.accent
        font.family: root.theme.bar.iconFont.family
        font.weight: root.theme.bar.iconFont.weight
        font.variableAxes: root.theme.bar.iconFont.variableAxes
        font.pixelSize: 18
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    component HeaderIconButton: Button {
        id: headerButton

        required property string glyph
        property bool selected: false
        implicitWidth: 30
        implicitHeight: 30
        leftPadding: 0
        rightPadding: 0
        topPadding: 0
        bottomPadding: 0

        HoverHandler { cursorShape: Qt.PointingHandCursor }
        contentItem: Symbol {
            text: headerButton.glyph
            color: !headerButton.enabled ? root.settings.secondaryTextColor
                : headerButton.selected ? root.theme.colors.textOnAccent : root.settings.accent
        }
        background: Rectangle {
            radius: headerButton.down ? 12 : height / 2
            color: headerButton.selected ? root.settings.accent
                : ColorSchemes.headerActionFill(root.theme, headerButton.hovered || headerButton.down || headerButton.visualFocus)
            Behavior on radius { NumberAnimation { duration: 120 } }
        }
    }

    component ActionButton: Button {
        id: actionButton

        property bool selected: false
        property bool destructive: false
        property string glyph: ""
        readonly property color actionColor: destructive ? root.theme.colors.critical : root.settings.accent
        implicitHeight: 30
        leftPadding: 12
        rightPadding: 12
        topPadding: 2
        bottomPadding: 2

        HoverHandler { cursorShape: Qt.PointingHandCursor }
        contentItem: Item {
            implicitWidth: actionGroup.implicitWidth
            implicitHeight: actionGroup.implicitHeight
            RowLayout {
                id: actionGroup
                anchors.centerIn: parent
                width: Math.min(implicitWidth, parent.width)
                spacing: 4

                Symbol {
                    visible: actionButton.glyph !== ""
                    text: actionButton.glyph
                    font.pixelSize: 15
                    color: actionCaption.color
                }

                Label {
                    id: actionCaption
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    text: actionButton.text
                    font.weight: Font.DemiBold
                    color: !actionButton.enabled ? root.theme.colors.textDisabled
                        : actionButton.selected && !actionButton.destructive ? root.theme.colors.textOnAccent : actionButton.actionColor
                    elide: Text.ElideRight
                }
            }
        }
        background: Rectangle {
            radius: actionButton.down ? 10 : height / 2
            color: actionButton.selected && !actionButton.destructive ? actionButton.actionColor
                : actionButton.destructive ? Qt.tint(root.settings.cardColor, Qt.alpha(actionButton.actionColor,
                    actionButton.selected || actionButton.hovered ? 0.23 : 0.09))
                : actionButton.hovered || actionButton.visualFocus ? root.settings.cardHoverColor : "transparent"
            border.width: actionButton.visualFocus ? 1 : 0
            border.color: actionCaption.color
            Behavior on radius { NumberAnimation { duration: 120 } }
        }
    }

    component EntryAction: MenuItem {
        id: entryAction

        required property string glyph
        property bool destructive: false
        readonly property color labelColor: !enabled ? root.theme.colors.textDisabled
            : destructive ? root.theme.colors.critical : root.settings.textColor
        leftPadding: 10
        rightPadding: 10
        topPadding: 6
        bottomPadding: 6
        Accessible.name: text
        contentItem: RowLayout {
            spacing: 9

            Symbol {
                text: entryAction.glyph
                color: entryAction.labelColor
            }
            Label {
                Layout.fillWidth: true
                text: entryAction.text
                color: entryAction.labelColor
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
            }
        }
        background: Rectangle {
            color: entryAction.highlighted ? root.settings.cardHoverColor : "transparent"
            radius: 9
        }
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings { theme: root.theme }
    readonly property DataFolder dataFolder: DataFolder {}
    readonly property string favoritesPath: dataFolder.file("clipboard-favorites.json")
    readonly property string panelTitle: ColorSchemes.translate("clipboard.clipboard")
    property var entries: []
    property string status: ""
    property string historyStatus: ""
    property string favoritesStatus: ""
    property string actionMessage: ""
    property string listNotice: ""
    property var response: null
    property string operation: "list"
    property bool refreshAfterOperation: false
    property bool cursorOpenPending: false
    property bool readingCursor: false
    property rect cursorWorkArea: Qt.rect(0, 0, 0, 0)
    property bool searchVisible: false
    property bool viewFavorites: false
    property string pendingAction: ""
    property var pendingEntry: null
    readonly property bool hasHistory: entries.some(entry => entry.inHistory)
    readonly property var filteredEntries: {
        const query = searchField.text.trim().toLocaleLowerCase()
        return entries.filter(entry => (viewFavorites ? entry.favorite : entry.inHistory || entry.pinned)
            && (!query || (entry.text + " " + kindLabel(entry.kind)).toLocaleLowerCase().includes(query)))
    }

    function kindLabel(kind: string): string {
        if (kind === "image")
            return ColorSchemes.translate("clipboard.image")
        if (kind === "text")
            return ColorSchemes.translate("clipboard.text")
        return ColorSchemes.translate("clipboard.copiedItem")
    }

    function placePopup() {
        if (popup.manuallyPositioned)
            return
        cursorWorkArea = Qt.rect(0, 0, 0, 0)
        const start = mapToGlobal(0, 0)
        const screen = root.Screen
        const gap = theme.popup.gap
        const x = start.x + (width - popup.width) / 2
        const y = start.y + height + gap
        popup.x = Math.round(Math.max(screen.virtualX + 8, Math.min(x, screen.virtualX + screen.width - popup.width - 8)))
        popup.y = Math.round(Math.max(screen.virtualY + 8, Math.min(y, screen.virtualY + screen.height - popup.height - 8)))
    }

    function openNearCursor(pointer: var) {
        cursorOpenPending = false
        const screen = root.Screen
        if (pointer && pointer.monitorX === screen.virtualX && pointer.monitorY === screen.virtualY) {
            // Windows supplies physical pixels; Qt scales the coordinates within each screen.
            const scale = screen.devicePixelRatio
            const x = screen.virtualX + (pointer.x - pointer.monitorX) / scale
            const y = screen.virtualY + (pointer.y - pointer.monitorY) / scale
            const left = screen.virtualX + (pointer.left - pointer.monitorX) / scale + 8
            const top = screen.virtualY + (pointer.top - pointer.monitorY) / scale + 8
            cursorWorkArea = Qt.rect(left, top, (pointer.right - pointer.left) / scale - 16,
                (pointer.bottom - pointer.top) / scale - 16)
            const maxX = left + cursorWorkArea.width - popup.width
            const maxY = top + cursorWorkArea.height - popup.height
            const gap = 12
            const nextX = x + gap <= maxX ? x + gap : x - popup.width - gap
            const nextY = y + gap <= maxY ? y + gap : y - popup.height - gap
            popup.x = Math.max(Math.ceil(left), Math.min(Math.round(nextX), Math.floor(maxX)))
            popup.y = Math.max(Math.ceil(top), Math.min(Math.round(nextY), Math.floor(maxY)))
        } else {
            placePopup()
        }
        popup.open()
        searchButton.forceActiveFocus()
    }

    function openSearch() {
        searchVisible = true
        searchField.forceActiveFocus()
    }

    function request(action: string, itemId: string, atCursor: bool): bool {
        if (history.running)
            return false
        operation = action
        readingCursor = atCursor
        status = ""
        response = null
        clipboardTip.validUntil = 0
        const args = ["powershell.exe", "-NoProfile", "-NonInteractive", "-Sta", "-ExecutionPolicy", "Bypass",
            "-File", FileStore.resolve(Qt.resolvedUrl("ClipboardHistory.ps1").toString()), "-Action", action,
            "-PanelWidthPx", String(Math.min(192, Math.ceil(96 * root.Screen.devicePixelRatio)))]
        if (favoritesPath !== "")
            args.push("-FavoritesPath", favoritesPath)
        if (itemId)
            args.push("-ItemId", itemId)
        if (atCursor)
            args.push("-AtCursor")
        history.command = args
        history.run()
        return true
    }

    function requestCursorPosition() {
        if (cursorOpenPending && !popup.visible)
            request("list", "", true)
    }

    function finishRequest(result: var) {
        response = null
        if (result?.historyStatus === "Success" && Number.isInteger(result.historyCount))
            clipboardTip.remember({ status: "Success", count: result.historyCount })
        if (result?.orphaned > 0)
            console.warn("Orphaned store temporaries retained: clipboard", result.orphaned)
        const currentOperation = operation
        status = result?.status ?? "Error"
        if (result?.favoritesStatus)
            favoritesStatus = result.favoritesStatus
        if (result?.historyStatus)
            historyStatus = result.historyStatus
        if (currentOperation !== "list")
            actionMessage = actionFeedback(result, currentOperation)

        if (cursorOpenPending) {
            if (!readingCursor) {
                Qt.callLater(root.requestCursorPosition)
            } else {
                openNearCursor(null)
            }
        }
        if (!popup.visible)
            return
        if (currentOperation !== "copy" && result?.entries) {
            entries = result.entries
            if (currentOperation === "list" || currentOperation === "pin" || currentOperation === "clear")
                results.positionViewAtBeginning()
        }
        if (currentOperation !== "copy")
            listNotice = result?.listTooLarge ? ColorSchemes.translate("clipboard.listTooLarge")
                : result?.previewsLimited ? ColorSchemes.translate("clipboard.previewsLimited") : ""
        if (refreshAfterOperation) {
            refreshAfterOperation = false
            Qt.callLater(root.refreshIfVisible)
            return
        }
        if (currentOperation === "copy" && status === "Success" && !popup.pinned)
            popup.close()
    }

    function favoritesFeedback(code: string): string {
        const labels = { Empty: "favoritesEmpty", Invalid: "favoritesInvalid", Locked: "favoritesLocked", Busy: "favoritesBusy",
            AccessDenied: "favoritesAccessDenied", ReadFailed: "favoritesUnreadable" }
        return labels[code] ? ColorSchemes.translate("clipboard." + labels[code]) : ""
    }

    function actionFeedback(result: var, action: string): string {
        if (action === "delete" && result?.historyDelete) {
            const labels = { Success: "deleteDone", NotFound: "deleteNotFound", NotAttempted: "deleteNotAttempted",
                Unavailable: "deleteUnavailable", Conflict: "deleteConflict" }
            const nativeLabel = ColorSchemes.translate("clipboard." + (labels[result.historyDelete] ?? "deleteFailed"))
            const favoriteLabel = ColorSchemes.translate("clipboard." + (labels[result.favoriteDelete] ?? "deleteFailed"))
            const reason = result.favoriteDelete === "Unavailable" ? favoritesFeedback(result.favoritesStatus) : ""
            return ColorSchemes.translate("clipboard.deleteOutcomes").arg(nativeLabel).arg(favoriteLabel)
                + (reason ? "\n" + reason : "")
                + (result.recovery ? "\n" + ColorSchemes.translate("clipboard.recoverySaved") : "")
        }
        const code = result?.status ?? "Error"
        if (code === "Success")
            return ""
        const labels = { ItemDeleted: "thisItemIsNoLongerIn", Conflict: "favoritesConflict",
            WriteFailed: "favoritesWriteFailed", WindowsFailed: "windowsOperationFailed",
            SaveFormatFailed: "favoriteFormatFailed", RestoreFailed: "favoriteRestoreFailed",
            ClearFailed: "clearFailed", ClearRefreshFailed: "clearRefreshFailed", Busy: "favoritesBusy" }
        const windowsCode = code === "WindowsFailed" ? result?.historyStatus : code
        const windowsMessage = windowsCode === "AccessDenied" ? "windowsDeniedAccessToClipboardHistory"
            : windowsCode === "ClipboardHistoryDisabled" ? "turnOnClipboardHistoryWithWin" : ""
        const message = code === "FavoritesUnavailable" ? favoritesFeedback(result.favoritesStatus)
            : ColorSchemes.translate("clipboard." + (windowsMessage || labels[code]
                || (action === "copy" ? "couldNotCopyThisItem" : "couldNotRefreshHistory")))
        return message + (result?.recovery ? "\n" + ColorSchemes.translate("clipboard.recoverySaved") : "")
    }

    function showEntryMenu(entry: var, button: Item) {
        entryMenu.entry = entry
        const point = button.mapToItem(surface, 0, button.height + 4)
        entryMenu.popup(surface, surface.width - entryMenu.width - 14,
            Math.max(12, Math.min(point.y, surface.height - entryMenu.implicitHeight - 12)))
    }

    function confirm(action: string, entry: var) {
        pendingEntry = entry
        pendingAction = action
    }

    function finishConfirmation(accepted: bool) {
        if (accepted && !request(pendingAction, pendingEntry?.id ?? "", false))
            return
        pendingAction = ""
        pendingEntry = null
    }

    function refreshIfVisible() {
        if (popup.visible)
            request("list", "", false)
    }

    function togglePopup() {
        if (popup.visible) {
            popup.close()
            return
        }
        cursorOpenPending = false
        placePopup()
        popup.open()
        if (history.running) {
            refreshAfterOperation = !readingCursor
        } else {
            request("list", "", false)
        }
    }

    function toggleAtCursor() {
        if (popup.visible) {
            popup.close()
            return
        }
        cursorOpenPending = !cursorOpenPending
        requestCursorPosition()
    }

    implicitWidth: Math.max(22, barIcon.implicitWidth)
    implicitHeight: barIcon.implicitHeight
    Component.onDestruction: popup.hide()

    Symbol {
        id: barIcon

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        // The clipboard glyph is optically top-heavy on the horizontal bar.
        anchors.verticalCenterOffset: root.settings.icon === "\ue14f" ? 1 : 0
        text: root.settings.icon
        color: clipboardHover.color
        font.pixelSize: root.settings.iconSize
        font.variableAxes: root.settings.icon === "\ue14f"
            ? Object.assign({}, root.theme.bar.iconFont.variableAxes, { wght: 400 })
            : root.theme.bar.iconFont.variableAxes

        BarIconHover {
            id: clipboardHover
            theme: root.bar.theme
            baseColor: root.settings.accent
            hovered: clipboardButton.hovered
        }
    }

    ToolButton {
        id: clipboardButton

        anchors.fill: parent
        Accessible.name: root.panelTitle
        Accessible.expanded: popup.visible
        onClicked: root.togglePopup()
        background: Item {}
        contentItem: Item {}
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    BarInfoToolTip {
        id: clipboardTip

        property var summary: null
        property double validUntil: 0

        function remember(value: var) {
            summary = value
            validUntil = value.status === "Success" ? Date.now() + 3000 : 0
        }

        bar: root.bar
        anchorItem: barIcon
        hoverRequested: clipboardButton.hovered && !clipboardButton.pressed && !popup.visible
        tonalDetail: true
        // A click or a glide to another indicator supersedes the count request.
        onAboutToShow: if (Date.now() >= validUntil) summary = null
        Timer {
            interval: 180
            running: clipboardTip.visible && clipboardTip.requested && !popup.visible
            onTriggered: {
                if (!historyCount.running && !history.running && Date.now() >= clipboardTip.validUntil) {
                    historyCount.run()
                }
            }
        }
        text: root.panelTitle
        detail: {
            if (!summary)
                return ColorSchemes.translate("clipboard.loadingHistory")
            if (summary.status === "ClipboardHistoryDisabled")
                return ColorSchemes.translate("clipboard.turnOnClipboardHistoryWithWin")
            if (summary.status !== "Success")
                return ColorSchemes.translate("common.unavailable")
            return ColorSchemes.translate(summary.count === 1 ? "clipboard.oneItem" : "clipboard.items").arg(summary.count)
        }
    }

    Process {
        id: historyCount

        command: ["powershell.exe", "-NoProfile", "-NonInteractive", "-Sta", "-ExecutionPolicy", "Bypass",
            "-File", FileStore.resolve(Qt.resolvedUrl("ClipboardHistory.ps1").toString()), "-Action", "count"]
        format: "jsonLines"
        encoding: "utf-8"
        timeout: 10000
        onReceived: value => {
            if (historyCount.lastRun >= history.lastRun)
                clipboardTip.remember(value)
        }
        onFinished: {
            if (!clipboardTip.summary)
                clipboardTip.summary = { status: "Error" }
        }
        onFailed: {
            if (historyCount.lastRun >= history.lastRun)
                clipboardTip.summary = { status: "Error" }
        }
    }

    Hotkey {
        keys: ColorSchemes.shortcutCapture ? "" : root.settings.hotkey
        screen: "cursor"
        onActivated: root.toggleAtCursor()
    }

    Process {
        id: history

        format: "jsonLines"
        encoding: "utf-8"
        timeout: 10000
        onReceived: value => {
            if (root.cursorOpenPending && root.readingCursor && value?.cursor)
                root.openNearCursor(value.cursor)
            if (typeof value?.status === "string")
                root.response = value
        }
        onFinished: root.finishRequest(root.response)
        onFailed: root.finishRequest(null)
    }

    Connections {
        target: root.Window.window
        function onXChanged() { if (popup.visible && !popup.pinned && !root.cursorWorkArea.width) root.placePopup() }
        function onYChanged() { if (popup.visible && !popup.pinned && !root.cursorWorkArea.width) root.placePopup() }
        function onVisibleChanged() { if (!root.Window.window?.visible) popup.hide() }
    }

    MovableBackdropPopup {
        id: popup
        dragHandle: headerTitle

        property real reveal: 0
        title: root.panelTitle
        width: Math.min(root.settings.popupWidth, root.cursorWorkArea.width || root.Screen.width - 16)
        height: Math.min(root.settings.popupHeight, root.cursorWorkArea.height || root.Screen.height - root.height - 24)
        anchor: root
        theme: root.theme
        font: root.theme.popup.font
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: root.theme.popup.openDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: root.theme.popup.closeDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible) {
                reveal = 0
                entryMenu.close()
                entryMenu.entry = null
                root.finishConfirmation(false)
                root.refreshAfterOperation = false
                root.entries = []
                root.actionMessage = ""
                root.searchVisible = false
                searchField.clear()
            }
        }

        PanelSurface {
            id: surface

            anchors.fill: parent
            radius: (root.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? 26
            border.width: (root.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: root.theme.popup.border
            color: ColorSchemes.popupSurface(root.settings.popupColor)
            progress: popup.reveal

            Shortcut {
                sequence: "Ctrl+F"
                enabled: popup.visible && !popup.closing
                onActivated: root.openSearch()
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 42
                    Layout.maximumHeight: 42
                    spacing: 6

                    Symbol {
                        visible: popup.width >= 380
                        text: root.settings.icon
                        font.pixelSize: 24
                    }

                    Label {
                        id: headerTitle

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        text: root.panelTitle
                        color: root.settings.textColor
                        font: root.settings.titleFont
                        fontSizeMode: Text.HorizontalFit
                        minimumPixelSize: 18
                        elide: Text.ElideRight
                        verticalAlignment: Text.AlignVCenter
                    }

                    HeaderIconButton {
                        id: searchButton

                        glyph: "\ue8b6"
                        selected: root.searchVisible
                        Accessible.name: root.searchVisible ? ColorSchemes.translate("clipboard.hideSearch") : ColorSchemes.translate("clipboard.showSearch")
                        Accessible.checkable: true
                        Accessible.checked: root.searchVisible
                        onClicked: {
                            if (root.searchVisible) {
                                root.searchVisible = false
                                searchField.clear()
                                searchButton.forceActiveFocus()
                            } else {
                                root.openSearch()
                            }
                        }
                        Keys.onPressed: event => {
                            if (!(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))
                                    && event.text.trim() !== "" && event.text.charCodeAt(0) >= 32
                                    && event.text.charCodeAt(0) !== 127) {
                                root.openSearch()
                                searchField.insert(searchField.cursorPosition, event.text)
                                event.accepted = true
                            }
                        }
                    }

                    HeaderIconButton {
                        glyph: "\ue5d5"
                        Accessible.name: ColorSchemes.translate("clipboard.refreshHistory")
                        enabled: !history.running
                        onClicked: root.request("list", "", false)
                    }

                    PopupPinButton {
                        panelWindow: popup
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        implicitHeight: 34
                        radius: height / 2
                        color: root.settings.cardColor

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 2
                            spacing: 2
                            uniformCellSizes: true

                            ActionButton {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                leftPadding: 8
                                rightPadding: 8
                                glyph: popup.width >= 390 ? "\ue889" : ""
                                text: ColorSchemes.translate("common.recent")
                                selected: !root.viewFavorites
                                Accessible.role: Accessible.PageTab
                                Accessible.selected: selected
                                onClicked: {
                                    root.viewFavorites = false
                                    results.positionViewAtBeginning()
                                }
                            }
                            ActionButton {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                leftPadding: 8
                                rightPadding: 8
                                glyph: popup.width >= 390 ? "\ue83a" : ""
                                text: ColorSchemes.translate("clipboard.favorites")
                                selected: root.viewFavorites
                                Accessible.role: Accessible.PageTab
                                Accessible.selected: selected
                                onClicked: {
                                    root.viewFavorites = true
                                    results.positionViewAtBeginning()
                                }
                            }
                        }
                    }
                    ActionButton {
                        text: ColorSchemes.translate("clipboard.clearHistory")
                        leftPadding: 8
                        rightPadding: 8
                        glyph: "\ue872"
                        visible: !root.viewFavorites
                        destructive: true
                        enabled: root.hasHistory && !history.running
                        onClicked: root.confirm("clear", null)
                    }
                }

                TextField {
                    id: searchField

                    visible: root.searchVisible
                    Layout.fillWidth: true
                    Layout.preferredHeight: 36
                    leftPadding: 40
                    rightPadding: 14
                    verticalAlignment: TextInput.AlignVCenter
                    color: root.settings.textColor
                    placeholderTextColor: root.settings.secondaryTextColor
                    font: root.theme.popup.font
                    placeholderText: ColorSchemes.translate("clipboard.searchTextOrImages")
                    Accessible.name: ColorSchemes.translate("clipboard.searchHistory")
                    onTextChanged: results.positionViewAtBeginning()

                    background: Rectangle {
                        radius: height / 2
                        color: searchField.activeFocus ? root.settings.tonalColor : root.settings.cardColor
                        border.width: 1
                        border.color: searchField.activeFocus ? root.settings.accent : root.theme.colors.cardBorder
                        Behavior on color { ColorAnimation { duration: 140 } }
                    }
                    Symbol {
                        anchors.left: parent.left
                        anchors.leftMargin: 13
                        anchors.verticalCenter: parent.verticalCenter
                        text: "\ue8b6"
                    }
                }

                Loader {
                    Layout.fillWidth: true
                    active: root.pendingAction !== ""
                    visible: active
                    sourceComponent: Confirmation {}
                }

                component Confirmation: Rectangle {
                    implicitHeight: confirmation.implicitHeight + 20
                    radius: 18
                    color: Qt.tint(root.settings.popupColor, Qt.alpha(root.theme.colors.critical, 0.19))

                    ColumnLayout {
                        id: confirmation

                        x: 12
                        y: 10
                        width: parent.width - 24
                        spacing: 6

                        Label {
                            Layout.fillWidth: true
                            text: root.pendingAction === "clear" ? ColorSchemes.translate("clipboard.clearWindowsClipboardHistory") : ColorSchemes.translate("clipboard.deleteThisItem")
                            color: root.theme.colors.critical
                            font.weight: Font.DemiBold
                        }
                        Label {
                            Layout.fillWidth: true
                            text: root.pendingAction === "clear" ? ColorSchemes.translate("clipboard.favoritesAndPinnedItemsWillBe")
                                : root.pendingEntry?.text || root.kindLabel(root.pendingEntry?.kind ?? "")
                            textFormat: Text.PlainText
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                            color: root.settings.textColor
                        }
                        RowLayout {
                            Layout.alignment: Qt.AlignRight

                            ActionButton {
                                text: ColorSchemes.translate("common.cancel")
                                onClicked: root.finishConfirmation(false)
                            }
                            ActionButton {
                                text: root.pendingAction === "clear" ? ColorSchemes.translate("common.clear") : ColorSchemes.translate("common.delete")
                                enabled: !history.running
                                selected: true
                                destructive: true
                                onClicked: root.finishConfirmation(true)
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 6
                    Layout.rightMargin: 4
                    Label {
                        Layout.fillWidth: true
                        text: searchField.text.trim() ? ColorSchemes.translate("clipboard.results")
                            : root.viewFavorites ? ColorSchemes.translate("clipboard.savedInThisWidget") : ColorSchemes.translate("clipboard.recentlyCopied")
                        color: root.settings.textColor
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Label {
                        visible: root.filteredEntries.length > 0
                        text: root.filteredEntries.length === 1 ? ColorSchemes.translate("format.oneItem")
                            : ColorSchemes.translate("clipboard.items").arg(root.filteredEntries.length)
                        leftPadding: 10
                        rightPadding: 10
                        topPadding: 3
                        bottomPadding: 3
                        color: root.settings.accent
                        background: Rectangle {
                            color: root.settings.tonalColor
                            radius: height / 2
                        }
                    }
                }

                Label {
                    Layout.fillWidth: true
                    visible: text !== ""
                    leftPadding: 14
                    rightPadding: 14
                    topPadding: 12
                    bottomPadding: 12
                    wrapMode: Text.WordWrap
                    color: root.settings.secondaryTextColor
                    background: Rectangle { radius: 16; color: root.settings.cardColor }
                    text: {
                        if (root.actionMessage)
                            return root.actionMessage
                        const favoritesWarning = root.favoritesFeedback(root.favoritesStatus)
                        if (favoritesWarning)
                            return favoritesWarning
                        if (history.running)
                            return root.operation === "copy" ? ColorSchemes.translate("clipboard.copying")
                                : root.operation === "list" ? ColorSchemes.translate("clipboard.loadingHistory") : ColorSchemes.translate("clipboard.refreshing")
                        if (root.operation === "list" && root.status !== "" && root.status !== "Success")
                            return ColorSchemes.translate("clipboard.couldNotOpenHistory")
                        if (root.listNotice)
                            return root.listNotice
                        if (!root.viewFavorites && root.historyStatus === "ClipboardHistoryDisabled")
                            return ColorSchemes.translate("clipboard.turnOnClipboardHistoryWithWin")
                        if (!root.viewFavorites && root.historyStatus === "AccessDenied")
                            return ColorSchemes.translate("clipboard.windowsDeniedAccessToClipboardHistory")
                        if (!root.viewFavorites && root.historyStatus === "Error")
                            return ColorSchemes.translate("clipboard.couldNotOpenHistory")
                        if (root.status === "Success" && root.filteredEntries.length === 0)
                            return searchField.text.trim() ? ColorSchemes.translate("clipboard.noItemsFound")
                                : root.viewFavorites ? ColorSchemes.translate("clipboard.favoriteAnItemFromTheMenu")
                                : ColorSchemes.translate("clipboard.historyIsEmptyCopySomethingTo")
                        return ""
                    }
                }

                ListView {
                    id: results

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                    clip: true
                    spacing: 5
                    bottomMargin: 6
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.filteredEntries
                    onModelChanged: wheelMotion.stop()
                    onMovementStarted: {
                        wheelMotion.stop()
                        entryMenu.close()
                    }
                    ScrollBar.vertical: ThemedScrollBar {
                        ink: root.settings.secondaryTextColor
                        onPressedChanged: { if (pressed) wheelMotion.stop() }
                    }

                    NumberAnimation {
                        id: wheelMotion

                        target: results
                        property: "contentY"
                        duration: 130
                        easing.type: Easing.OutQuad
                    }

                    WheelHandler {
                        acceptedDevices: PointerDevice.Mouse
                        orientation: Qt.Vertical

                        onWheel: event => {
                            if (event.pixelDelta.y || !event.angleDelta.y) {
                                event.accepted = false
                                return
                            }

                            const start = results.originY
                            const end = Math.max(start, start + results.contentHeight + results.bottomMargin - results.height)
                            const step = event.angleDelta.y / 120 * Application.styleHints.wheelScrollLines * 10
                            const pending = wheelMotion.running ? wheelMotion.to - results.contentY : 0
                            const targetY = pending * step < 0 ? wheelMotion.to : results.contentY
                            const next = Math.max(start, Math.min(end, targetY - step))
                            if (next === targetY)
                                return

                            // Accumulate wheel steps before easing to the next position.
                            wheelMotion.stop()
                            results.cancelFlick()
                            if (entryMenu.visible)
                                entryMenu.close()
                            wheelMotion.from = results.contentY
                            wheelMotion.to = next
                            wheelMotion.start()
                        }
                    }

                    delegate: Button {
                        id: card

                        required property var modelData
                        readonly property string snippet: modelData.text || root.kindLabel(modelData.kind)
                        readonly property bool imageCard: modelData.kind === "image"
                        readonly property string previewText: (modelData.text || "").replace(/\s+/g, " ").trim()
                        readonly property bool rowActive: hovered || visualFocus
                        width: results.width - 12
                        enabled: !history.running
                        hoverEnabled: true
                        Accessible.name: snippet
                        Accessible.description: ColorSchemes.translate("clipboard.copyToClipboard")
                        onClicked: root.request("copy", modelData.id, false)
                        leftPadding: 10
                        rightPadding: 8
                        topPadding: 7
                        bottomPadding: 7
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        background: Rectangle {
                            radius: 14
                            color: card.down ? root.settings.tonalColor
                                : card.rowActive ? root.settings.cardHoverColor : root.settings.entryColor
                            border.width: card.visualFocus ? 1 : 0
                            border.color: root.settings.accent
                            Behavior on color { ColorAnimation { duration: 130 } }

                            Rectangle {
                                visible: card.modelData.pinned
                                anchors.left: parent.left
                                anchors.leftMargin: 3
                                anchors.verticalCenter: parent.verticalCenter
                                width: 3
                                height: parent.height - 22
                                radius: width / 2
                                color: root.settings.accent
                            }
                        }
                        contentItem: RowLayout {
                            spacing: 8

                            Rectangle {
                                Layout.alignment: Qt.AlignVCenter
                                Layout.preferredWidth: card.imageCard ? Math.min(80, Math.floor(card.width * 0.24)) : 36
                                Layout.preferredHeight: card.imageCard ? 60 : 36
                                radius: 12
                                color: root.settings.tonalColor

                                Symbol {
                                    anchors.centerIn: parent
                                    visible: thumbnail.status !== Image.Ready
                                    text: card.imageCard ? "\ue3f4" : "\ue873"
                                    font.pixelSize: card.imageCard ? 24 : 20
                                }
                                Image {
                                    id: thumbnail

                                    anchors.centerIn: parent
                                    width: Math.min(implicitWidth, parent.width - 6)
                                    height: Math.min(implicitHeight, parent.height - 6)
                                    visible: status === Image.Ready
                                    source: popup.visible && card.imageCard ? card.modelData.thumbnail : ""
                                    asynchronous: true
                                    cache: false
                                    fillMode: Image.PreserveAspectFit
                                    Accessible.role: Accessible.Graphic
                                    Accessible.name: ColorSchemes.translate("clipboard.copiedImageThumbnail")
                                }
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                Layout.minimumWidth: 0
                                columns: 2
                                rowSpacing: 3
                                columnSpacing: 5

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    Layout.minimumWidth: 0
                                    spacing: 1

                                    Label {
                                        Layout.fillWidth: true
                                        text: root.kindLabel(card.modelData.kind)
                                        textFormat: Text.PlainText
                                        color: root.settings.textColor
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                    }

                                    Label {
                                        Layout.fillWidth: true
                                        visible: text !== ""
                                        text: card.previewText || (card.imageCard && thumbnail.status !== Image.Ready
                                            ? ColorSchemes.translate("clipboard.previewUnavailable") : "")
                                        textFormat: Text.PlainText
                                        color: root.settings.secondaryTextColor
                                        elide: Text.ElideRight
                                    }

                                    Item { Layout.fillHeight: true }
                                }

                                ToolButton {
                                    id: more

                                    Layout.alignment: Qt.AlignTop
                                    implicitWidth: 28
                                    implicitHeight: 26
                                    leftPadding: 0
                                    rightPadding: 0
                                    topPadding: 0
                                    bottomPadding: 0
                                    Accessible.name: ColorSchemes.translate("clipboard.itemOptions")
                                    onClicked: root.showEntryMenu(card.modelData, more)
                                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                                    contentItem: Symbol {
                                        text: "\ue5d3"
                                        font.pixelSize: 18
                                        color: root.settings.secondaryTextColor
                                    }
                                    background: Rectangle {
                                        radius: height / 2
                                        color: more.hovered || more.visualFocus ? root.settings.tonalColor : "transparent"
                                    }
                                }

                                RowLayout {
                                    Layout.columnSpan: 2
                                    Layout.fillWidth: true
                                    spacing: 5

                                    MetadataBadge {
                                        Layout.preferredHeight: 20
                                        visible: card.modelData.pinned
                                        glyph: "\uf10d"
                                        Accessible.name: ColorSchemes.translate("clipboard.pinnedLocal")
                                        foreground: root.settings.accent
                                        labelFont: root.theme.popup.font
                                        iconFont: root.theme.popup.iconFont
                                        tinted: true
                                    }

                                    MetadataBadge {
                                        Layout.preferredHeight: 20
                                        visible: card.modelData.favorite && !root.viewFavorites
                                        glyph: "\ue838"
                                        Accessible.name: ColorSchemes.translate("clipboard.favoriteLocal")
                                        foreground: root.settings.textColor
                                        tone: root.theme.colors.warning
                                        labelFont: root.theme.popup.font
                                        iconFont: root.theme.popup.iconFont
                                        tinted: true
                                    }

                                    Item { Layout.fillWidth: true }

                                    Label {
                                        Layout.minimumWidth: 0
                                        text: card.modelData.time
                                        font.pixelSize: 12
                                        textFormat: Text.PlainText
                                        color: root.settings.secondaryTextColor
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                        }
                    }
                }

            }

            Menu {
                id: entryMenu

                property var entry: null
                width: Math.min(220, surface.width - 24)
                leftPadding: 6
                rightPadding: 6
                topPadding: 6
                bottomPadding: 6
                leftInset: 0
                rightInset: 0
                topInset: 0
                bottomInset: 0
                popupType: Popup.Item
                font: root.theme.popup.font
                background: Rectangle {
                    radius: 16
                    color: root.settings.cardColor
                    border.width: (root.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
                    border.color: root.theme.colors.cardBorder
                }

                EntryAction {
                    text: entryMenu.entry?.favorite ? ColorSchemes.translate("clipboard.removeFromFavorites") : ColorSchemes.translate("clipboard.addToFavorites")
                    glyph: entryMenu.entry?.favorite ? "\ue838" : "\ue83a"
                    enabled: !!entryMenu.entry && entryMenu.entry.kind !== "other"
                    onTriggered: root.request(entryMenu.entry.favorite ? "unfavorite" : "favorite", entryMenu.entry.id, false)
                }
                EntryAction {
                    text: entryMenu.entry?.pinned ? ColorSchemes.translate("clipboard.unpinItem") : ColorSchemes.translate("common.pinToTop")
                    glyph: "\uf10d"
                    enabled: !!entryMenu.entry && entryMenu.entry.kind !== "other"
                    onTriggered: root.request(entryMenu.entry.pinned ? "unpin" : "pin", entryMenu.entry.id, false)
                }
                EntryAction {
                    text: ColorSchemes.translate("common.delete")
                    glyph: "\ue872"
                    destructive: true
                    enabled: !!entryMenu.entry
                    onTriggered: root.confirm("delete", entryMenu.entry)
                }
            }
        }
    }
}
