pragma ComponentBehavior: Bound

import QtQuick
import "../themes" as Themes
import "../components" as Shared
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../themes/ColorSchemes"
import "../integrations/ShowKeys"
import "../widgets/HardwareMonitor" as Hardware
import "TopBarConfig.js" as BarConfig
import "scartoni.felidbar" as Addon

PopupWindow {
    id: panel

    required property Theme theme
    readonly property Themes.FelidbarTheme felidbarTheme: theme as Themes.FelidbarTheme
    required property BarBase anchor
    property font font
    property string mode: "settings"
    readonly property bool guiding: mode === "guide"
    readonly property bool settingsVisible: mode === "settings" || (guiding && step === 2)
    readonly property list<string> steps: ["welcome", "environment", "settings", "tour", "ready"]
    property int step: 0
    readonly property bool lastStep: step === steps.length - 1
    readonly property string pageKey: "gettingStarted." + (guiding ? steps[step] : "changes")
    property bool saveFailed: false
    property string finishing: ""
    readonly property string launcherHint: ColorSchemes.savedShortcuts.launcher === ""
        ? ColorSchemes.translate("appearance.launcherNoShortcut")
        : ColorSchemes.translate("appearance.launcherShortcut").arg(ColorSchemes.shortcutText(ColorSchemes.savedShortcuts.launcher))

    function startGuide() {
        const saved = Addon.GettingStartedState.resumePage
        const key = saved === "personalization" ? "settings" : saved === "notifications" ? "tour" : saved
        step = Math.max(0, steps.indexOf(key))
        if (step === 2 && Object.keys(navModel.pages).includes(Addon.GettingStartedState.resumeRoute))
            navigate(Addon.GettingStartedState.resumeRoute)
        const ready = Addon.GettingStartedState.ensurePending()
        saveFailed = !ready && !Addon.GettingStartedState.saving
        rememberPage()
        advance.forceActiveFocus(Qt.TabFocusReason)
    }

    function rememberPage() {
        if (!visible || !guiding || finishing || Addon.GettingStartedState.status !== "pending" || Addon.GettingStartedState.saving)
            return
        const category = step === 2 ? route : ""
        if ((Addon.GettingStartedState.resumePage || "welcome") !== steps[step] || Addon.GettingStartedState.resumeRoute !== category)
            saveFailed = !Addon.GettingStartedState.save("pending", steps[step], category)
    }

    onStepChanged: {
        shortcutEditor.endCapture()
        search.clear()
        Qt.callLater(rememberPage)
    }

    function finish(result: string) {
        if (Addon.GettingStartedState.status === "completed" || (result === "skipped" && Addon.GettingStartedState.status === result)) {
            dismiss()
            return
        }
        finishing = result
        if (!Addon.GettingStartedState.saving && !Addon.GettingStartedState.save(result)) {
            finishing = ""
            saveFailed = true
        }
    }

    Connections {
        target: Addon.GettingStartedState
        function onSaved(result) {
            panel.saveFailed = false
            if (panel.finishing && panel.finishing === result) {
                panel.finishing = ""
                panel.dismiss()
            } else if (panel.finishing) {
                panel.finish(panel.finishing)
            } else {
                panel.rememberPage()
            }
        }
        function onSaveFailedChanged() {
            if (Addon.GettingStartedState.saveFailed) {
                panel.finishing = ""
                panel.saveFailed = true
            }
        }
    }

    readonly property int defaultPopupRadius: 27
    property rect screenArea: Qt.rect(0, 0, 820, 600)
    readonly property rect currentArea: !screen || !anchor || screen.name === anchor.screenName ? screenArea
        : Qt.rect(screen.virtualX, screen.virtualY, screen.width, screen.height)
    property bool positioned: false
    property real reveal: 0
    property string route: "colors"
    readonly property bool searching: search.text.trim() !== ""
    readonly property bool editingWidgets: ["order", "links", "text"].includes(route)
    readonly property ShortcutEditor shortcutEditor: ShortcutEditor {
        onReloadRequested: panel.anchor.context.reload()
    }
    readonly property bool sideNavigation: width >= 660 && height >= 520
    SettingsNavigation {
        id: navModel
        route: panel.route
        query: search.text
        widgetNames: panel.widgetEditor.widgetNames
    }
    readonly property var widgetGlyphs: ({
        ControlCenter: "\ue429", Notes: "\ue745", "local.clipboardhistory": "\ue14f",
        Wallpapers: "\ue413", KomorebiLayout: "\ue871", KomorebiWorkspaces: "\ue3a6", ActiveWindow: "\ue051",
        QuickLaunch: "\ue5c3", Day: "\ue81a", Weather: "\ue81a", Clock: "\ue935", AudioVisualizer: "\ue01d", Media: "\ue405",
        Systray: "\ue5ce", HardwareMonitor: "\ue322",
        SystemUpdates: "\uf090", Volume: "\ue050", Notifications: "\ue7f4", PowerMenu: "\ue8ac",
        cpu: "\ue30d", ram: "\uf7a3", gpu: "\ue30a", disk: "\ue1db", network: "\ue9e4"
    })
    readonly property var presentationGroups: {
        if (!widgetEditor.previewActive || route === "order")
            return []
        const hardware = Hardware.IndicatorPreferences
        const inventory = Hardware.HardwareInventory
        const result = []
        const supportsText = BarConfig.textDefaults()
        let showHardware = false
        widgetEditor.widgetGroups.forEach((items, index) => {
            const entries = []
            for (const item of items) {
                const name = item.name
                const enabled = widgetEditor.widgetSelection[item.index] ?? item.enabled
                if (name === "HardwareMonitor")
                    showHardware = enabled || route === "text"
                if (route === "text" && name === "Day") {
                    for (const part of ["Weather", "Clock"])
                        entries.push({ name: part, label: ColorSchemes.translate(widgetEditor.widgetNames[part]) })
                    continue
                }
                if (route === "links" ? !enabled || widgetEditor.fixedWidgets.includes(name)
                        : supportsText[name] === undefined)
                    continue
                entries.push({ name, label: ColorSchemes.translate(widgetEditor.widgetNames[name] ?? name) })
            }
            if (entries.length)
                result.push({ title: widgetEditor.groupLabels[index], hardware: false, entries })
        })
        if (showHardware) {
            const keys = route === "links" ? hardware.visibleKeys(widgetEditor.indicatorLayout, inventory.gpuAvailable)
                : widgetEditor.indicatorLayout.order
            result.push({ title: ColorSchemes.translate("hardware.title"), hardware: true,
                entries: keys.map(name => ({ name, label: inventory.indicatorTitles[name] })) })
        }
        return result
    }

    function navigate(key: string) {
        search.clear()
        route = key
    }

    readonly property SystemOptionsEditor systemEditor: SystemOptionsEditor {
        barName: panel.anchor?.name ?? ""
        onReloadRequested: panel.anchor.context.reload()
    }
    property var savedMargins: null
    property string marginMessage: ""
    readonly property int floatingSideMargin: 12
    readonly property int floatingTopMargin: 8
    readonly property bool floatingBar: savedMargins !== null && savedMargins.left === floatingSideMargin
        && savedMargins.right === floatingSideMargin && savedMargins.top === floatingTopMargin
    readonly property WidgetEditor widgetEditor: WidgetEditor {
        anchor: panel.anchor
        previewActive: panel.visible && panel.settingsVisible && panel.editingWidgets
    }
    readonly property var linkPreview: widgetEditor.linkPreview
    readonly property var widgetPreview: widgetEditor.widgetPreview

    title: ColorSchemes.translate(settingsVisible ? "appearance.title" : pageKey)
    width: Math.min(742, Math.max(1, currentArea.width - 32))
    height: Math.min(578, Math.max(1, currentArea.height - 32))

    function keepInReach() {
        if (!positioned) {
            x = Math.round(screenArea.x + (screenArea.width - width) / 2)
            y = Math.round(screenArea.y + (screenArea.height - height) / 2)
            return
        }
        const area = currentArea
        x = Math.min(Math.max(x, area.x), area.x + Math.max(0, area.width - width))
        y = Math.min(Math.max(y, area.y), area.y + Math.max(0, area.height - height))
    }

    onCurrentAreaChanged: {
        if (visible)
            Qt.callLater(keepInReach)
    }

    onSearchingChanged: if (viewport) viewport.contentY = 0
    onRouteChanged: {
        Qt.callLater(rememberPage)
        shortcutEditor.endCapture()
        languagePicker?.popup?.close()
        viewport?.cancelFlick()
        if (viewport)
            viewport.contentY = 0
        if (route === "general" && !systemEditor.modified)
            systemEditor.load()
    }

    function loadMargins() {
        savedMargins = BarConfig.margins(FileStore.read("config.yaml"), anchor.name)?.values ?? null
        marginMessage = savedMargins ? "" : ColorSchemes.translate("appearance.marginsNotFound")
    }

    function setFloating(floating: bool) {
        const current = BarConfig.margins(FileStore.read("config.yaml"), anchor.name)
        if (!current || !savedMargins || BarConfig.marginKeys.some(key => current.values[key] !== savedMargins[key])) {
            loadMargins()
            marginMessage = ColorSchemes.translate("appearance.marginsChanged")
            return
        }
        const side = floating ? floatingSideMargin : 0
        const updated = BarConfig.withMargins(current, [floating ? floatingTopMargin : 0, savedMargins.bottom, side, side])
        if (!updated || !Addon.Storage.saveConfig(updated, current.text)) {
            marginMessage = ColorSchemes.translate("appearance.marginsSaveFailed")
            return
        }
        if (Addon.Storage.exportOnly)
            marginMessage = ColorSchemes.translate("appearance.configExported")
        else
            loadMargins()
    }

    palette.active.accent: theme.colors.accent
    palette.active.text: theme.colors.text
    palette.active.windowText: theme.colors.text
    palette.active.buttonText: theme.colors.text
    palette.inactive.accent: theme.colors.accent
    palette.inactive.text: theme.colors.text
    palette.inactive.windowText: theme.colors.text
    palette.inactive.buttonText: theme.colors.text

    Backdrop {
        bar: panel.anchor?.Window.window ?? null
        item: surface
    }

    NumberAnimation {
        id: showAnimation
        target: panel
        property: "reveal"
        to: 1
        duration: 180
        easing.type: Easing.OutCubic
        onFinished: panel.positioned = true
    }

    NumberAnimation {
        id: hideAnimation
        target: panel
        property: "reveal"
        to: 0
        duration: 140
        easing.type: Easing.InCubic
        onFinished: panel.hide()
    }

    function showForScreen(area: rect, target = "settings") {
        screenArea = area
        const starting = target === "guide" && (!visible || !guiding)
        if (starting)
            step = 0
        mode = target
        if (!visible) {
            loadMargins()
            if (!widgetEditor.widgetsChanged)
                widgetEditor.loadWidgets()
            if (route === "general" && !systemEditor.modified)
                systemEditor.load()
        }
        keepInReach()
        hideAnimation.stop()
        show()
        requestActivate()
        if (starting)
            startGuide()
        showAnimation.restart()
    }

    function dismiss() {
        showAnimation.stop()
        hideAnimation.start()
    }

    onClosing: event => { event.accepted = false; dismiss() }
    onActiveChanged: {
        if (!active) {
            shortcutEditor.endCapture()
            languagePicker?.popup?.close()
            accentPicker?.close()
        }
    }
    onVisibleChanged: {
        if (!visible) {
            shortcutEditor.dismiss()
            reveal = 0
            search.clear()
            languagePicker.popup.close()
            accentPicker.close()
            ColorSchemes.flush()
        } else {
            viewport.contentY = 0
        }
    }

    component PageLoader: Loader {
        Layout.fillWidth: true
        visible: active && !panel.searching
    }

    component SectionTitle: Text {
        Layout.fillWidth: true
        Layout.leftMargin: 2
        color: panel.theme.colors.textSecondary
        font.family: panel.font.family
        font.pixelSize: 11
        font.weight: Font.DemiBold
        font.letterSpacing: 1
        font.capitalization: Font.AllUppercase
        Accessible.role: Accessible.Heading
    }

    component Glyph: Text {
        color: panel.theme.colors.accent
        font.family: panel.theme.popup.iconFont.family
        font.pixelSize: 19
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        Accessible.ignored: true
    }

    component Chip: Button {
        id: chip

        property bool selected: false
        property bool handlesReturn: true
        property string glyph: ""
        implicitHeight: 34
        leftPadding: glyph === "" ? 10 : 8
        rightPadding: leftPadding
        topPadding: 0
        bottomPadding: 0
        font: panel.font
        opacity: enabled ? 1 : 0.45
        Keys.onReturnPressed: event => {
            event.accepted = handlesReturn
            if (handlesReturn)
                click()
        }

        background: Rectangle {
            radius: chip.down ? 10 : height / 2
            color: chip.selected ? panel.theme.colors.accent
                : chip.hovered ? panel.theme.colors.controlHover : panel.theme.colors.background
            border.width: chip.visualFocus ? 2 : 0
            border.color: chip.selected ? panel.theme.colors.textOnAccent : panel.theme.colors.accent
            Behavior on radius { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
        }

        contentItem: Item {
            implicitWidth: chipContent.implicitWidth
            implicitHeight: chipContent.implicitHeight

            Row {
                id: chipContent

                anchors.centerIn: parent
                spacing: 5
                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: chip.glyph !== ""
                    text: chip.glyph
                    color: chip.selected ? panel.theme.colors.textOnAccent : panel.theme.colors.accent
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: chip.text !== ""
                    text: chip.text
                    color: chip.selected ? panel.theme.colors.textOnAccent : panel.theme.colors.text
                    font: chip.font
                    Accessible.ignored: true
                }
            }
        }
    }

    component SettingRow: RowLayout {
        id: row

        property string label
        Layout.fillWidth: true
        spacing: 8

        Text {
            Layout.fillWidth: true
            text: row.label
            color: panel.theme.colors.text
            font: panel.font
        }
    }

    component SettingsCard: Rectangle {
        default property alias rows: settingsRows.data

        Layout.fillWidth: true
        implicitHeight: settingsRows.implicitHeight + 20
        radius: 18
        color: panel.theme.colors.card

        ColumnLayout {
            id: settingsRows

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: 10
            spacing: 4
        }
    }

    component ShortcutRecorder: Chip {
        id: recorder

        required property string option
        required property string actionName
        property string problem: ""
        readonly property bool recording: panel.shortcutEditor.capture === recorder
        readonly property string combination: panel.shortcutEditor.values[option]

        Layout.fillWidth: true
        enabled: !panel.shortcutEditor.applying
        glyph: "\ue312"
        handlesReturn: !recording
        text: recording ? ColorSchemes.translate("appearance.shortcutRecording") : ColorSchemes.shortcutText(combination)
        selected: recording
        Accessible.name: ColorSchemes.translate("appearance.shortcutEdit").arg(actionName)
        Accessible.description: text
        onClicked: panel.shortcutEditor.beginCapture(recorder)
        onRecordingChanged: problem = ""
        onActiveFocusChanged: {
            if (!activeFocus && recording)
                panel.shortcutEditor.endCapture()
        }

        Keys.onPressed: event => {
            if (!recording)
                return
            event.accepted = true
            if (event.isAutoRepeat || [Qt.Key_Alt, Qt.Key_Control, Qt.Key_Shift, Qt.Key_Meta, Qt.Key_AltGr].includes(event.key))
                return
            problem = panel.shortcutEditor.record(option, event.key, event.modifiers)
        }
    }

    component SettingNote: Text {
        Layout.fillWidth: true
        Layout.leftMargin: 2
        color: panel.theme.colors.textSecondary
        font.family: panel.font.family
        font.pixelSize: 11
        wrapMode: Text.WordWrap
    }

    component SettingSwitch: Shared.PanelSwitch {
        theme: panel.theme
    }

    component SettingSlider: Slider {
        id: slider

        signal adjusted(real nextValue)

        Layout.preferredWidth: 116
        implicitHeight: 30
        stepSize: 1
        leftPadding: 0
        rightPadding: 0
        topPadding: 0
        bottomPadding: 0
        wheelEnabled: false
        onMoved: adjusted(value)
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Home || event.key === Qt.Key_End) {
                slider.adjusted(event.key === Qt.Key_Home ? slider.from : slider.to)
                event.accepted = true
            }
        }
        background: Rectangle {
            x: slider.leftPadding
            y: (slider.height - height) / 2
            width: slider.availableWidth
            height: 6
            radius: height / 2
            color: panel.theme.colors.controlHover

            Rectangle {
                width: Math.max(0, slider.visualPosition * (parent.width - slider.implicitHandleWidth))
                height: parent.height
                radius: height / 2
                color: panel.theme.colors.accent
            }
        }
        handle: Rectangle {
            implicitWidth: 14
            implicitHeight: 21
            x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
            y: (slider.height - height) / 2
            radius: 7
            color: panel.theme.colors.accent
            border.width: slider.visualFocus ? 2 : 0
            border.color: panel.theme.colors.textOnAccent
        }
    }

    Popup {
        id: accentPicker

        property var scheme: ColorSchemes.mocha
        readonly property var palette: ColorSchemes.accents[scheme.key]
        readonly property var names: Object.keys(palette)
        readonly property string savedName: ColorSchemes.accentName(scheme)
        property string highlighted: ""
        parent: surface
        popupType: Popup.Item
        modal: true
        dim: false
        focus: true
        width: Math.min(scheme.key === "nord" ? 184 : 158, viewport.width)
        readonly property int rowHeight: 26
        height: Math.min(rowHeight * names.length + 12, panel.height - 24)
        leftPadding: 6
        rightPadding: 6
        topPadding: 6
        bottomPadding: 6
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        function showFor(card) {
            scheme = card.scheme
            const pos = card.mapToItem(surface, card.width / 2, 0)
            const left = viewport.mapToItem(surface, 0, 0).x
            x = Math.round(Math.max(left, Math.min(left + viewport.width - width, pos.x - width / 2)))
            if (pos.y >= height + 18)
                y = pos.y - height - 6
            else if (pos.y + card.height + height + 18 <= panel.height)
                y = pos.y + card.height + 6
            else {
                const right = pos.x + card.width / 2 + 6
                x = right + width <= panel.width - 8 ? right : Math.max(8, pos.x - card.width / 2 - width - 6)
                y = Math.max(12, Math.min(panel.height - height - 12, pos.y + card.height - height))
            }
            accentScroll.contentY = 0
            open()
        }

        onHighlightedChanged: ColorSchemes.accentPreview = highlighted
            ? ColorSchemes.withAccent(scheme, highlighted) : null
        onAboutToHide: highlighted = ""
        Component.onDestruction: if (highlighted) ColorSchemes.accentPreview = null

        background: Rectangle {
            radius: 14
            color: accentPicker.scheme.base
            border.color: accentPicker.scheme.surface2
        }
        contentItem: Flickable {
            id: accentScroll
            clip: true
            contentHeight: accentList.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            Accessible.name: ColorSchemes.translate("appearance.accentPicker").arg(accentPicker.scheme.name)
            Column {
                id: accentList
                Repeater {
                    id: accentRows
                    model: accentPicker.names
                    delegate: Button {
                        id: swatch

                        required property string modelData
                        required property int index
                        readonly property bool selected: accentPicker.savedName === modelData
                        readonly property color ink: accentPicker.palette[modelData] ?? accentPicker.scheme.accent
                        width: accentPicker.availableWidth
                        height: accentPicker.rowHeight
                        leftPadding: 9
                        rightPadding: 7
                        topPadding: 0
                        bottomPadding: 0
                        hoverEnabled: true
                        Accessible.name: modelData
                        Accessible.role: Accessible.RadioButton
                        Accessible.checkable: true
                        Accessible.checked: selected
                        Keys.onReturnPressed: click()
                        KeyNavigation.up: accentRows.itemAt(index - 1)
                        KeyNavigation.down: accentRows.itemAt(index + 1)
                        onVisualFocusChanged: {
                            if (visualFocus)
                                accentScroll.contentY = Math.max(y + height - accentScroll.height, Math.min(y, accentScroll.contentY))
                        }
                        onHoveredChanged: {
                            if (hovered)
                                accentPicker.highlighted = modelData
                            else if (accentPicker.highlighted === modelData)
                                accentPicker.highlighted = ""
                        }
                        onClicked: {
                            ColorSchemes.select(accentPicker.scheme.key, modelData)
                            accentPicker.close()
                        }
                        background: Rectangle {
                            radius: 8
                            color: swatch.hovered || swatch.down ? accentPicker.scheme.surface0
                                : swatch.selected ? Qt.alpha(swatch.ink, 0.16) : "transparent"
                            border.width: swatch.visualFocus ? 1 : 0
                            border.color: accentPicker.scheme.text
                        }
                        contentItem: RowLayout {
                            spacing: 9
                            Rectangle {
                                implicitWidth: 14
                                implicitHeight: 14
                                radius: width / 2
                                color: swatch.ink
                            }
                            Text {
                                Layout.fillWidth: true
                                text: swatch.modelData
                                font.family: panel.font.family
                                font.pixelSize: 13
                                font.weight: swatch.selected ? Font.DemiBold : Font.Normal
                                color: accentPicker.scheme.text
                                Accessible.ignored: true
                            }
                            Glyph {
                                visible: swatch.selected
                                text: "\ue86c"
                                color: accentPicker.scheme.text
                            }
                        }
                    }
                }
            }
        }
    }

    component SchemeCard: Button {
        id: choice

        required property var scheme
        readonly property bool selected: !ColorSchemes.materialYouEnabled && !panel.felidbarTheme?.useWindowsColors
            && scheme.key === (panel.felidbarTheme?.activeScheme ?? ColorSchemes.activePalette).key
        readonly property var preview: ColorSchemes.mode === "light" && scheme.light ? scheme.light : ColorSchemes.withAccent(scheme)
        Layout.fillWidth: true
        implicitHeight: 46
        leftPadding: 8
        rightPadding: 8
        topPadding: 4
        bottomPadding: 4
        text: scheme.name
        Accessible.role: Accessible.RadioButton
        Accessible.name: text
        Accessible.checkable: true
        Accessible.checked: selected
        Keys.onReturnPressed: click()
        onClicked: {
            if (ColorSchemes.accents[scheme.key])
                accentPicker.showFor(choice)
            else
                ColorSchemes.select(scheme.key)
        }

        background: Rectangle {
            radius: choice.down ? 8 : 14
            color: choice.preview.base
            border.width: choice.selected || choice.visualFocus ? 2 : 1
            border.color: choice.selected || choice.visualFocus ? choice.preview.accent
                : choice.hovered ? choice.preview.surface2 : choice.preview.surface1
            Behavior on radius { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        }

        contentItem: ColumnLayout {
            spacing: 2

            RowLayout {
                spacing: 4

                Repeater {
                    model: choice.preview.hover
                        ? [choice.preview.accent, choice.preview.surface0, choice.preview.red]
                        : [choice.preview.accent, choice.preview.green, choice.preview.text]

                    delegate: Rectangle {
                        required property color modelData
                        implicitWidth: 12
                        implicitHeight: 12
                        radius: height / 2
                        color: modelData
                    }
                }

                Item { Layout.fillWidth: true }
                Glyph {
                    visible: choice.selected
                    text: "\ue86c"
                    color: choice.preview.accent
                }
            }

            Text {
                Layout.fillWidth: true
                text: choice.text
                elide: Text.ElideRight
                font.family: panel.font.family
                font.pixelSize: 12
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 10
                font.weight: Font.DemiBold
                color: choice.preview.text
                Accessible.ignored: true
            }
        }
    }

    FolderDialog {
        id: folderDialog

        property string messageKey: ""
        title: ColorSchemes.translate("appearance.addGalleryFolder")
        parentWindow: panel
        onAccepted: {
            const path = FileStore.resolve(String(selectedFolder))
            if (path !== "")
                messageKey = ColorSchemes.addWallpaperFolder(path) ? "" : "appearance.galleryFolderDuplicate"
        }
    }

    component GuideButton: Button {
        id: action

        property bool selected: false
        property bool prominent: false
        readonly property bool filled: selected || prominent

        implicitHeight: Math.max(36, contentItem.implicitHeight + 14)
        leftPadding: 12
        rightPadding: 12
        topPadding: 7
        bottomPadding: 7
        hoverEnabled: true
        Keys.onReturnPressed: click()

        background: Rectangle {
            radius: action.down ? 10 : height / 2
            color: action.filled ? panel.theme.colors.accent
                : action.hovered ? panel.theme.colors.controlHover : panel.theme.colors.card
            border.width: action.visualFocus ? 2 : 0
            border.color: action.filled ? panel.theme.colors.textOnAccent : panel.theme.colors.accent
            opacity: action.enabled ? 1 : 0.5
            Behavior on radius { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
        }

        contentItem: Label {
            text: action.text
            font: panel.theme.popup.font
            color: !action.enabled ? panel.theme.colors.textDisabled
                : action.filled ? panel.theme.colors.textOnAccent : panel.theme.colors.text
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.Wrap
        }
    }

    component BodyLabel: Label {
        Layout.fillWidth: true
        font: panel.theme.popup.font
        color: panel.theme.colors.textSecondary
        wrapMode: Text.Wrap
    }

    Rectangle {
        Keys.onEscapePressed: panel.dismiss()
        focus: true
        id: surface
        enabled: !panel.widgetEditor.pendingWidgets

        anchors.fill: parent
        radius: panel.felidbarTheme?.popupCornerRadius ?? panel.defaultPopupRadius
        color: ColorSchemes.popupSurface(panel.theme.popup.background)
        border.width: panel.felidbarTheme?.popupOutline ? 1 : 0
        border.color: panel.theme.popup.border
        opacity: panel.reveal
        scale: 0.97 + 0.03 * panel.reveal

        GridLayout {
            anchors.fill: parent
            anchors.margins: panel.sideNavigation ? 16 : 12
            columns: 2
            columnSpacing: 14
            rowSpacing: 8

            RowLayout {
                id: header

                Layout.row: 0
                Layout.column: 0
                Layout.columnSpan: 2
                Layout.fillWidth: true
                spacing: 10

                Item {
                    Layout.fillWidth: true
                    implicitHeight: 40

                    RowLayout {
                        anchors.fill: parent
                        spacing: 10

                        Rectangle {
                            implicitWidth: 40
                            implicitHeight: 40
                            radius: 14
                            color: Qt.tint(panel.theme.colors.card, Qt.alpha(panel.theme.colors.accent, 0.16))
                            Glyph {
                                anchors.centerIn: parent
                                text: panel.settingsVisible ? "\ue40a" : panel.guiding ? "\uea19" : "\ue031"
                                font.pixelSize: 23
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                Layout.fillWidth: true
                                text: panel.title
                                elide: Text.ElideRight
                                color: panel.theme.colors.text
                                font.family: panel.font.family
                                font.pixelSize: 22
                                font.weight: Font.DemiBold
                                Accessible.role: Accessible.Heading
                            }
                            Text {
                                Layout.fillWidth: true
                                text: panel.guiding ? ColorSchemes.translate("gettingStarted.progress").arg(panel.step + 1).arg(panel.steps.length)
                                    : ColorSchemes.translate("appearance.dragTheHeaderToMove")
                                color: panel.theme.colors.textSecondary
                                font: panel.font
                                elide: Text.ElideRight
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.SizeAllCursor
                        onPressed: {
                            panel.positioned = true
                            panel.startSystemMove()
                        }
                    }
                }

                TextField {
                    id: search
                visible: panel.settingsVisible
                    Layout.preferredWidth: Math.min(232, panel.width * 0.36)
                    Layout.preferredHeight: 36
                    leftPadding: 34
                    rightPadding: 30
                    placeholderText: ColorSchemes.translate("settings.search")
                    Accessible.name: placeholderText
                    font: panel.font
                    color: panel.theme.colors.text
                    placeholderTextColor: panel.theme.colors.textSecondary
                    Keys.onEscapePressed: clear()
                    onAccepted: if (panel.searching && results.count) panel.navigate(results.model[0])
                    background: Rectangle {
                        radius: height / 2
                        color: panel.theme.colors.card
                        border.width: search.activeFocus ? 1 : 0
                        border.color: panel.theme.colors.accent
                    }
                    Glyph {
                        anchors.left: parent.left
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: "\ue8b6"
                    }
                    Chip {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.rightMargin: 3
                        visible: search.text !== ""
                        glyph: "\ue5cd"
                        width: 28
                        height: 28
                        Accessible.name: ColorSchemes.translate("common.cancel")
                        onClicked: search.clear()
                    }
                }
                Chip {
                    glyph: "\ue5cd"
                    Layout.preferredWidth: 38
                    Accessible.name: ColorSchemes.translate("appearance.close")
                    onClicked: panel.dismiss()
                }
            }

            Rectangle {
                visible: panel.settingsVisible
                Layout.row: 1
                Layout.column: 0
                Layout.rowSpan: panel.sideNavigation ? 3 : 1
                Layout.columnSpan: panel.sideNavigation ? 1 : 2
                Layout.preferredWidth: panel.sideNavigation ? 192 : -1
                Layout.fillWidth: !panel.sideNavigation
                Layout.fillHeight: panel.sideNavigation
                implicitHeight: sectionNavigation.implicitHeight + 12
                radius: 18
                color: panel.theme.colors.card

                GridLayout {
                    id: sectionNavigation

                    anchors.fill: parent
                    anchors.margins: 6
                    columns: panel.sideNavigation ? 1 : navModel.sections.length
                    uniformCellWidths: true
                    rowSpacing: 4
                    columnSpacing: 4

                    Repeater {
                        model: navModel.sections

                        delegate: Chip {
                            id: sectionButton

                            required property int index
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            implicitHeight: panel.sideNavigation ? 52 : 34
                            text: ColorSchemes.translate(modelData.label)
                            selected: !panel.searching && navModel.currentSection.label === modelData.label
                            Accessible.name: text
                            Accessible.description: ColorSchemes.translate(modelData.detail)
                            Accessible.role: Accessible.PageTab
                            Accessible.selectable: true
                            Accessible.selected: selected
                            onClicked: panel.navigate(modelData.pages[0])
                            Shared.InternalToolTip {
                                theme: panel.theme
                                requested: !panel.sideNavigation && sectionButton.hovered
                                text: sectionButton.text
                            }

                            background: Rectangle {
                                radius: sectionButton.down ? 9 : 14
                                color: sectionButton.selected
                                    ? Qt.tint(panel.theme.colors.card, Qt.alpha(panel.theme.colors.accent, 0.20))
                                    : sectionButton.hovered ? panel.theme.colors.controlHover : "transparent"
                                border.width: sectionButton.visualFocus ? 2 : 0
                                border.color: panel.theme.colors.accent
                                Behavior on radius { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
                            }

                            contentItem: RowLayout {
                                spacing: 8
                                Item { Layout.fillWidth: true; visible: !panel.sideNavigation }
                                Glyph { text: sectionButton.modelData.icon }
                                ColumnLayout {
                                    visible: panel.sideNavigation
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        Layout.fillWidth: true
                                        text: sectionButton.text
                                        color: panel.theme.colors.text
                                        font.family: panel.font.family
                                        font.pixelSize: panel.font.pixelSize
                                        font.weight: Font.DemiBold
                                        elide: Text.ElideRight
                                        Accessible.ignored: true
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: sectionButton.Accessible.description
                                        color: panel.theme.colors.textSecondary
                                        font.family: panel.font.family
                                        font.pixelSize: 11
                                        elide: Text.ElideRight
                                        Accessible.ignored: true
                                    }
                                }
                                Item { Layout.fillWidth: true; visible: !panel.sideNavigation }
                            }
                        }
                    }

                    Item { Layout.fillHeight: true; visible: panel.sideNavigation }

                    Text {
                        Layout.fillWidth: true
                        Layout.bottomMargin: 3
                        visible: panel.sideNavigation
                        text: ColorSchemes.translate("common.barName")
                        horizontalAlignment: Text.AlignHCenter
                        color: panel.theme.colors.textSecondary
                        font.family: panel.font.family
                        font.pixelSize: 11
                    }
                }
            }

            ColumnLayout {
                visible: panel.settingsVisible
                Layout.row: panel.sideNavigation ? 1 : 2
                Layout.column: panel.sideNavigation ? 1 : 0
                Layout.columnSpan: panel.sideNavigation ? 1 : 2
                Layout.fillWidth: true
                spacing: 3

                RowLayout {
                    Layout.fillWidth: true
                    Chip {
                        visible: navModel.inOptions && !panel.searching
                        glyph: "\ue5c4"
                        Accessible.name: ColorSchemes.translate("settings.widgetOptions")
                        onClicked: panel.navigate("options")
                    }
                    Text {
                        Layout.fillWidth: true
                        text: panel.searching ? ColorSchemes.translate("settings.search")
                            : navModel.inOptions ? navModel.pageLabel(panel.route) : ColorSchemes.translate(navModel.currentSection.label)
                        color: panel.theme.colors.text
                        font.family: panel.font.family
                        font.pixelSize: 21
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        Accessible.role: Accessible.Heading
                    }
                    SettingNote {
                        Layout.fillWidth: false
                        visible: !panel.searching && (navModel.inOptions || navModel.currentSection.pages.includes("colors"))
                        text: ColorSchemes.translate("settings.instant")
                    }
                }
                RowLayout {
                    visible: !panel.searching && !navModel.inOptions && navModel.currentSection.pages.length > 1
                    Layout.fillWidth: true
                    spacing: 4
                    uniformCellSizes: true
                    Repeater {
                        model: navModel.currentSection.pages
                        delegate: Chip {
                            id: tab
                            required property string modelData
                            Layout.fillWidth: true
                            text: navModel.pageLabel(modelData)
                            selected: panel.route === modelData
                            Accessible.role: Accessible.PageTab
                            Accessible.selected: selected
                            onClicked: panel.navigate(modelData)
                            background: Rectangle {
                                radius: tab.down ? 9 : tab.selected ? 17 : 12
                                color: tab.selected ? panel.theme.colors.accent
                                    : tab.hovered ? panel.theme.colors.controlHover : panel.theme.colors.card
                                border.width: tab.visualFocus ? 2 : 0
                                border.color: panel.theme.colors.text
                                Behavior on radius { NumberAnimation { duration: 130 } }
                            }
                        }
                    }
                }
            }

            Flickable {
                id: viewport
                visible: panel.settingsVisible

                Layout.row: panel.sideNavigation ? 2 : 3
                Layout.column: panel.sideNavigation ? 1 : 0
                Layout.columnSpan: panel.sideNavigation ? 1 : 2
                Layout.rowSpan: panel.editingWidgets && !panel.searching ? 1 : 2
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: 1
                Layout.verticalStretchFactor: 1
                contentWidth: width
                contentHeight: page.implicitHeight
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AlwaysOff }

                ColumnLayout {
                    id: page

                    width: viewport.width
                    spacing: 10

                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: panel.searching || panel.route === "options"
                        spacing: 4
                        Repeater {
                            id: results
                            model: navModel.destinations
                            delegate: Button {
                                id: destination
                                required property string modelData
                                Layout.fillWidth: true
                                implicitHeight: 48
                                text: navModel.pageLabel(modelData)
                                onClicked: panel.navigate(modelData)
                                Keys.onReturnPressed: click()
                                background: Rectangle {
                                    radius: 14
                                    color: destination.hovered ? panel.theme.colors.controlHover : panel.theme.colors.card
                                    border.width: destination.visualFocus ? 2 : 0
                                    border.color: panel.theme.colors.accent
                                }
                                contentItem: RowLayout {
                                    spacing: 10
                                    Glyph {
                                        Layout.leftMargin: 8
                                        text: ({weather:"\ue81a",clock:"\ue935",hardware:"\ue322",updates:"\uf090",
                                            notifications:"\ue7f4",launcher:"\ue5c3",workspaces:"\ue9b0",gallery:"\ue413",
                                            colors:"\ue40a",links:"\ue157",text:"\ue262",shortcuts:"\ue312"})[destination.modelData] ?? "\ue8b8"
                                    }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Text {
                                            Layout.fillWidth: true
                                            text: destination.text
                                            color: panel.theme.colors.text
                                            font: panel.font
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            visible: panel.searching
                                            color: panel.theme.colors.textSecondary
                                            font.family: panel.font.family
                                            font.pixelSize: 11
                                            elide: Text.ElideRight
                                            text: navModel.sectionLabel(destination.modelData)
                                        }
                                    }
                                    Glyph { text: "\ue5cc" }
                                }
                            }
                        }
                        SettingNote {
                            visible: !results.count
                            text: ColorSchemes.translate("settings.noMatches")
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: !panel.searching && panel.route === "order"
                        spacing: 7

                        RowLayout {
                            Layout.fillWidth: true
                            SettingNote {
                                Layout.fillWidth: true
                                text: ColorSchemes.translate(panel.widgetEditor.editPills && panel.widgetEditor.moveTogether
                                    ? "widgets.moveTogetherHint" : "settings.organizeHint")
                            }
                            Chip {
                                visible: panel.widgetEditor.editPills
                                glyph: "\ue945"
                                text: ColorSchemes.translate("widgets.moveTogether")
                                selected: panel.widgetEditor.moveTogether
                                Accessible.checkable: true
                                Accessible.checked: selected
                                onClicked: panel.widgetEditor.moveTogether = !panel.widgetEditor.moveTogether
                            }
                        }

                        Repeater {
                            model: panel.widgetEditor.previewActive && panel.route === "order" ? panel.widgetEditor.widgetGroups.length : 0

                            delegate: ColumnLayout {
                                id: group

                                required property int index
                                readonly property var entries: panel.widgetEditor.widgetGroups[index] ?? []

                                Layout.fillWidth: true
                                spacing: 4

                                SectionTitle {
                                    text: panel.widgetEditor.groupLabels[group.index]
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    visible: group.entries.length > 0
                                    implicitHeight: widgetRows.implicitHeight + 12
                                    radius: 18
                                    color: panel.theme.colors.card

                                    ColumnLayout {
                                        id: widgetRows
                                        readonly property int rowHeight: 34
                                        readonly property real stride: rowHeight + spacing
                                        property int dragSource: -1
                                        property bool indicatorsExpanded: false
                                        property real pressY: 0
                                        property real pointerY: 0
                                        property real startScrollY: 0
                                        readonly property var range: dragSource < 0 || dragSource >= group.entries.length
                                            ? [-1, -1] : panel.widgetEditor.moveRange(group.entries, dragSource)
                                        readonly property int blockSize: range[1] - range[0] + 1
                                        readonly property int dragTarget: range[0] < 0 ? -1 : dragSource + panel.widgetEditor.dropDelta(
                                            group.index, range, Math.round((pointerY - pressY + viewport.contentY - startScrollY) / stride))

                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 10
                                        spacing: 6
                                        onVisibleChanged: { if (!visible) dragSource = -1 }

                                        Shared.DragAutoScroll {
                                            target: viewport
                                            dragging: widgetRows.dragSource >= 0
                                            pointerY: widgetRows.pointerY
                                        }

                                        Repeater {
                                            id: widgetRepeater
                                            model: group.entries
                                            delegate: GridLayout {
                                                id: widgetRow
                                                required property int index
                                                required property var modelData
                                                property alias reorderHandle: handle
                                                readonly property bool fixed: panel.widgetEditor.fixedWidgets.includes(modelData.name)
                                                readonly property bool shown: panel.widgetEditor.widgetSelection[modelData.index] ?? modelData.enabled
                                                readonly property bool missing: panel.widgetEditor.missing(modelData)
                                                readonly property string label: missing ? ColorSchemes.translate("widgets.missing").arg(modelData.widgetId)
                                                    : ColorSchemes.translate(panel.widgetEditor.widgetNames[modelData.name] ?? modelData.name)
                                                Layout.fillWidth: true
                                                columns: 5
                                                columnSpacing: 8
                                                rowSpacing: 6
                                                Layout.preferredHeight: widgetRows.rowHeight + (indicatorPanel.active ? indicatorPanel.implicitHeight + rowSpacing : 0)
                                                z: widgetRows.dragSource === index ? 1 : 0
                                                transform: Translate {
                                                    y: {
                                                        const source = widgetRows.dragSource
                                                        const target = widgetRows.dragTarget
                                                        if (source < 0)
                                                            return 0
                                                        const [first, last] = widgetRows.range
                                                        const delta = target - source
                                                        if (widgetRow.index >= first && widgetRow.index <= last)
                                                            return (target - source) * widgetRows.stride
                                                        if (last < widgetRow.index && widgetRow.index <= last + delta)
                                                            return -widgetRows.blockSize * widgetRows.stride
                                                        if (first + delta <= widgetRow.index && widgetRow.index < first)
                                                            return widgetRows.blockSize * widgetRows.stride
                                                        return 0
                                                    }
                                                }

                                                function moveTo(position: int, keepFocus: bool) {
                                                    if (keepFocus)
                                                        position = index + panel.widgetEditor.dropDelta(group.index,
                                                            panel.widgetEditor.moveRange(group.entries, index), position - index)
                                                    if (position === index || position < 0 || position >= widgetRepeater.count)
                                                        return
                                                    const groupIndex = group.index
                                                    const rows = widgetRepeater
                                                    const destination = panel.widgetEditor.moveWidget(groupIndex, index, groupIndex, position)
                                                    if (keepFocus)
                                                        Qt.callLater(() => rows.itemAt(destination)?.reorderHandle.forceActiveFocus(Qt.TabFocusReason))
                                                }

                                                Text {
                                                    Layout.row: 0
                                                    Layout.column: 1
                                                    Layout.fillWidth: true
                                                    Layout.minimumWidth: 0
                                                    elide: Text.ElideRight
                                                    text: widgetRow.label
                                                    color: widgetRow.shown ? panel.theme.colors.text : panel.theme.colors.textSecondary
                                                    font: panel.font
                                                }
                                                Chip {
                                                    Layout.row: 0
                                                    Layout.column: 2
                                                    visible: widgetRow.modelData.name === "HardwareMonitor"
                                                    glyph: widgetRows.indicatorsExpanded ? "\ue5ce" : "\ue5cf"
                                                    Accessible.name: ColorSchemes.translate("hardware.barIndicators")
                                                    Accessible.expanded: widgetRows.indicatorsExpanded
                                                    id: indicatorButton
                                                    Shared.InternalToolTip {
                                                        theme: panel.theme
                                                        requested: indicatorButton.hovered || indicatorButton.visualFocus
                                                        text: indicatorButton.Accessible.name
                                                    }
                                                    onClicked: {
                                                        widgetRows.indicatorsExpanded = !widgetRows.indicatorsExpanded
                                                        if (widgetRows.indicatorsExpanded)
                                                            Qt.callLater(() => {
                                                                const y = widgetRow.mapToItem(viewport.contentItem, 0, 0).y
                                                                viewport.contentY = Math.max(0, Math.min(y, viewport.contentHeight - viewport.height))
                                                            })
                                                    }
                                                }
                                                Chip {
                                                    id: handle
                                                    Layout.row: 0
                                                    Layout.column: 0
                                                    Layout.preferredWidth: 34
                                                    background: Rectangle {
                                                        radius: 12
                                                        color: handle.hovered || handle.selected ? panel.theme.colors.controlHover : "transparent"
                                                        border.width: handle.visualFocus ? 1 : 0
                                                        border.color: panel.theme.colors.accent
                                                    }
                                                    visible: !widgetRow.fixed
                                                    glyph: "\ue945"
                                                    enabled: widgetRepeater.count > 1
                                                    selected: widgetRows.dragSource === widgetRow.index
                                                    Accessible.name: ColorSchemes.translate("widgets.reorder").arg(widgetRow.label)
                                                    Accessible.description: ColorSchemes.translate("widgets.reorderKeys")
                                                    Keys.onUpPressed: widgetRow.moveTo(widgetRow.index - 1, true)
                                                    Keys.onDownPressed: widgetRow.moveTo(widgetRow.index + 1, true)

                                                    MouseArea {
                                                        anchors.fill: parent
                                                        preventStealing: true
                                                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                                                        onPressed: mouse => {
                                                            viewport.cancelFlick()
                                                            widgetRows.indicatorsExpanded = false
                                                            widgetRows.pressY = mapToItem(viewport, mouse.x, mouse.y).y
                                                            widgetRows.pointerY = widgetRows.pressY
                                                            widgetRows.startScrollY = viewport.contentY
                                                        }
                                                        onPositionChanged: mouse => {
                                                            if (!pressed)
                                                                return
                                                            widgetRows.pointerY = mapToItem(viewport, mouse.x, mouse.y).y
                                                            if (widgetRows.dragSource < 0
                                                                && Math.abs(widgetRows.pointerY - widgetRows.pressY) >= Qt.styleHints.startDragDistance)
                                                                widgetRows.dragSource = widgetRow.index
                                                        }
                                                        onReleased: {
                                                            const position = widgetRows.dragTarget
                                                            widgetRows.dragSource = -1
                                                            widgetRow.moveTo(position, false)
                                                        }
                                                        onCanceled: widgetRows.dragSource = -1
                                                    }
                                                }
                                                WidgetGroupPicker {
                                                    Layout.row: 0
                                                    Layout.column: 3
                                                    theme: panel.theme
                                                    font: panel.font
                                                    panelHeight: panel.height
                                                    model: panel.widgetEditor.groupLabels
                                                    visible: !widgetRow.fixed
                                                    currentIndex: group.index
                                                    Accessible.name: ColorSchemes.translate("widgets.moveGroup").arg(widgetRow.label)
                                                    onActivated: destination => {
                                                        if (destination === group.index)
                                                            return
                                                        const source = group.index
                                                        const row = widgetRow.index
                                                        Qt.callLater(() => panel.widgetEditor.moveWidget(source, row, destination,
                                                            panel.widgetEditor.widgetGroups[destination].length))
                                                    }
                                                }
                                                Chip {
                                                    id: removeEntry
                                                    Layout.row: 0
                                                    Layout.column: 4
                                                    visible: widgetRow.missing
                                                    glyph: "\ue872"
                                                    Accessible.name: ColorSchemes.translate("widgets.removeEntry").arg(widgetRow.modelData.widgetId)
                                                    Shared.InternalToolTip {
                                                        theme: panel.theme
                                                        requested: removeEntry.hovered || removeEntry.visualFocus
                                                        text: removeEntry.Accessible.name
                                                    }
                                                    onClicked: panel.widgetEditor.removeEntry(widgetRow.modelData)
                                                }
                                                SettingSwitch {
                                                    Layout.row: 0
                                                    Layout.column: 4
                                                    visible: !widgetRow.missing
                                                    Accessible.name: widgetRow.label
                                                    checked: widgetRow.shown
                                                    onToggled: panel.widgetEditor.selectWidget(widgetRow.modelData, checked)
                                                }
                                                Loader {
                                                    id: indicatorPanel
                                                    Layout.row: 1
                                                    Layout.column: 0
                                                    Layout.columnSpan: widgetRow.columns
                                                    Layout.fillWidth: true
                                                    Layout.leftMargin: 18
                                                    active: widgetRow.modelData.name === "HardwareMonitor" && widgetRows.indicatorsExpanded
                                                    visible: active
                                                    sourceComponent: Hardware.HardwareSettings {
                                                        theme: panel.theme
                                                        settingsViewport: viewport
                                                        widgetEditor: panel.widgetEditor
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    PageLoader {
                        active: panel.settingsVisible && panel.route === "links"
                        sourceComponent: LinksPage {}
                    }

                    component LinksPage: ColumnLayout {
                        spacing: 8
                        RowLayout {
                            Layout.fillWidth: true
                            SettingNote {
                                text: ColorSchemes.translate(panel.widgetEditor.editPills ? "widgets.linksHint" : "settings.pillsOnly")
                            }
                            Chip {
                                visible: panel.widgetEditor.editPills
                                text: ColorSchemes.translate("widgets.resetLinks")
                                enabled: panel.widgetEditor.linkDraft.length > 0
                                    || new Set(Object.values(panel.widgetEditor.indicatorLayout.groups)).size > 1
                                onClicked: {
                                    panel.widgetEditor.linkEdits = []
                                    panel.widgetEditor.stageIndicators({ groups: Hardware.IndicatorPreferences.defaults().groups })
                                }
                            }
                            Chip {
                                visible: !panel.widgetEditor.editPills
                                text: ColorSchemes.translate("appearance.barTab")
                                onClicked: panel.navigate("bar")
                            }
                        }
                        WidgetLinks {
                            Layout.fillWidth: true
                            editor: panel.widgetEditor
                            theme: panel.theme
                            glyphs: panel.widgetGlyphs
                            groups: panel.route === "links" && editor.editPills ? panel.presentationGroups : []
                        }
                    }

                    PageLoader {
                        active: panel.settingsVisible && panel.route === "text"
                        sourceComponent: TextPage {}
                    }

                    component TextPage: ColumnLayout {
                        spacing: 8
                        Repeater {
                            model: panel.route === "text" ? panel.presentationGroups : []
                            delegate: ColumnLayout {
                                id: textGroup
                                required property var modelData
                                Layout.fillWidth: true
                                SectionTitle { text: textGroup.modelData.title }
                                SettingsCard {
                                    Repeater {
                                        model: textGroup.modelData.entries
                                        delegate: RowLayout {
                                            id: captionRow
                                            required property var modelData
                                            Layout.fillWidth: true
                                            spacing: 10
                                            Glyph { text: panel.widgetGlyphs[captionRow.modelData.name] ?? "\ue1bd" }
                                            Text {
                                                Layout.fillWidth: true
                                                text: captionRow.modelData.label
                                                font: panel.font
                                                color: panel.theme.colors.text
                                            }
                                            SettingSwitch {
                                                Accessible.name: ColorSchemes.translate("hardware.indicatorTextFor").arg(captionRow.modelData.label)
                                                checked: (textGroup.modelData.hardware
                                                    ? panel.widgetEditor.indicatorLayout.labels[captionRow.modelData.name]
                                                    : panel.widgetEditor.textChoices[captionRow.modelData.name]) === true
                                                onToggled: {
                                                    const editor = panel.widgetEditor
                                                    const key = captionRow.modelData.name
                                                    if (textGroup.modelData.hardware) {
                                                        editor.stageIndicators({ labels: Object.assign({}, editor.indicatorLayout.labels, { [key]: checked }) })
                                                    } else {
                                                        editor.toggleText(key)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    PageLoader {
                        active: panel.settingsVisible && panel.route === "gallery"
                        sourceComponent: GalleryPage {}
                    }

                    component GalleryPage: ColumnLayout {
                        spacing: 7

                        SectionTitle { text: ColorSchemes.translate("common.wallpapers") }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: folderRow.implicitHeight + 20
                            radius: 18
                            color: panel.theme.colors.card

                            ColumnLayout {
                                id: folderRow

                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.margins: 10
                                spacing: 6

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 7

                                    Glyph { text: "\ue2c7" }
                                    Text {
                                        Layout.fillWidth: true
                                        text: ColorSchemes.translate("appearance.galleryFolders")
                                        color: panel.theme.colors.text
                                        font: panel.font
                                    }
                                    Chip {
                                        visible: ColorSchemes.options.wallpaperFolders.length > 0
                                        text: ColorSchemes.translate("appearance.default")
                                        onClicked: {
                                            folderDialog.messageKey = ""
                                            ColorSchemes.updateOptions({ wallpaperFolders: [] })
                                        }
                                    }
                                    Chip {
                                        text: ColorSchemes.translate("appearance.addGalleryFolder")
                                        selected: true
                                        onClicked: folderDialog.open()
                                    }
                                }

                                Repeater {
                                    model: ColorSchemes.wallpaperFolders
                                    delegate: RowLayout {
                                        id: folderEntry
                                        required property string modelData
                                        required property int index
                                        Layout.fillWidth: true
                                        spacing: 7

                                        Text {
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: 0
                                            text: folderEntry.modelData
                                            textFormat: Text.PlainText
                                            elide: Text.ElideMiddle
                                            color: panel.theme.colors.textSecondary
                                            font.family: panel.font.family
                                            font.pixelSize: 11
                                            Accessible.name: text
                                        }

                                        Chip {
                                            glyph: "\ue5cd"
                                            visible: ColorSchemes.options.wallpaperFolders.length > 0
                                            Accessible.name: ColorSchemes.translate("appearance.removeGalleryFolder").arg(folderEntry.modelData)
                                            onClicked: {
                                                folderDialog.messageKey = ""
                                                ColorSchemes.updateOptions({
                                                    wallpaperFolders: ColorSchemes.options.wallpaperFolders.filter((_, position) => position !== folderEntry.index)
                                                })
                                            }
                                        }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: ColorSchemes.translate(folderDialog.messageKey || "appearance.galleryFoldersHint")
                                    wrapMode: Text.WordWrap
                                    color: panel.theme.colors.textSecondary
                                    font: panel.font
                                    Accessible.role: Accessible.StaticText
                                    Accessible.name: text
                                }
                            }
                        }

                        SettingsCard {
                            SettingRow {
                                label: ColorSchemes.translate("appearance.galleryTransition")

                                ComboBox {
                                    id: transitionPicker
                                    Layout.preferredWidth: 200
                                    Accessible.name: parent.label
                                    font: panel.font
                                    model: ColorSchemes.wallpaperTransitions.map(name =>
                                        ColorSchemes.translate("wallpapers.transition." + (name || "none")))
                                    currentIndex: ColorSchemes.wallpaperTransitions.indexOf(ColorSchemes.options.wallpaperTransition)
                                    popup.popupType: Popup.Item
                                    popup.y: height + 4
                                    popup.background: Rectangle {
                                        radius: 12
                                        color: panel.theme.colors.card
                                        border.width: panel.felidbarTheme?.popupOutline ? 1 : 0
                                        border.color: panel.theme.colors.cardBorder
                                    }
                                    onActivated: index => ColorSchemes.updateOptions({
                                        wallpaperTransition: ColorSchemes.wallpaperTransitions[index]
                                    })
                                    onVisibleChanged: if (!visible) popup.close()
                                    Connections {
                                        target: panel
                                        function onActiveChanged() {
                                            if (!panel.active)
                                                transitionPicker.popup.close()
                                        }
                                    }
                                }
                            }
                            SettingNote {
                                visible: ColorSchemes.options.wallpaperTransition !== ""
                                text: ColorSchemes.translate("appearance.galleryTransitionHint")
                            }
                        }

                        SectionTitle { text: ColorSchemes.translate("appearance.galleryRotation") }
                        SettingsCard {
                            SettingRow {
                                label: ColorSchemes.translate("appearance.galleryAutoChange")

                                SettingSwitch {
                                    Accessible.name: parent.label
                                    checked: ColorSchemes.options.wallpaperAutoChange
                                    onToggled: ColorSchemes.updateOptions({ wallpaperAutoChange: checked })
                                }
                            }

                            SettingNote { text: ColorSchemes.translate("appearance.galleryAutoChangeHint") }

                            Text {
                                Layout.fillWidth: true
                                text: ColorSchemes.translate("appearance.galleryRotationInterval")
                                color: panel.theme.colors.text
                                font: panel.font
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: width >= 370 ? ColorSchemes.wallpaperIntervals.length : 3
                                uniformCellWidths: true
                                columnSpacing: 4
                                rowSpacing: 4
                                enabled: ColorSchemes.options.wallpaperAutoChange

                                Repeater {
                                    model: ColorSchemes.wallpaperIntervals

                                    delegate: Chip {
                                        required property int modelData
                                        Layout.fillWidth: true
                                        text: ColorSchemes.translate("format.minutes").arg(modelData)
                                        selected: ColorSchemes.options.wallpaperInterval === modelData
                                        Accessible.role: Accessible.RadioButton
                                        Accessible.checkable: true
                                        Accessible.checked: selected
                                        onClicked: {
                                            if (!selected)
                                                ColorSchemes.updateOptions({ wallpaperInterval: modelData })
                                        }
                                    }
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: !panel.searching && panel.route === "colors"
                        spacing: 7

                        SectionTitle { text: ColorSchemes.translate("appearance.colorMode") }

                        SettingsCard {
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                uniformCellSizes: true

                                Repeater {
                                    model: [
                                        { key: "palette", label: ColorSchemes.translate("appearance.palette") },
                                        { key: "system", label: ColorSchemes.translate("appearance.windows") },
                                        { key: "dark", label: ColorSchemes.translate("appearance.dark") },
                                        { key: "light", label: ColorSchemes.translate("appearance.light") }
                                    ]

                                    delegate: Chip {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        text: modelData.label
                                        selected: !ColorSchemes.materialYouEnabled && ColorSchemes.mode === modelData.key
                                        Accessible.role: Accessible.RadioButton
                                        Accessible.checkable: true
                                        Accessible.checked: selected
                                        onClicked: ColorSchemes.updateOptions({ mode: modelData.key, materialYou: false })
                                    }
                                }
                            }
                            SettingNote {
                                text: {
                                    if (ColorSchemes.materialYouEnabled)
                                        return ColorSchemes.translate("appearance.colorModeOverridesMaterialYou")
                                    if (panel.felidbarTheme?.useWindowsColors)
                                        return ColorSchemes.translate(panel.theme.dark
                                            ? "appearance.windowsColorsDark" : "appearance.windowsColorsLight")
                                    return ColorSchemes.translate("appearance.activePalette")
                                        .arg((panel.felidbarTheme?.activeScheme ?? ColorSchemes.activePalette).name)
                                }
                            }
                        }

                        SectionTitle {
                            Layout.topMargin: 4
                            text: "Material You"
                        }
                        SettingsCard {
                            SettingRow {
                                label: ColorSchemes.translate("appearance.useWallpaperColors")
                                SettingSwitch {
                                    Accessible.name: parent.label
                                    checked: ColorSchemes.materialYouEnabled
                                    onToggled: ColorSchemes.updateOptions({ materialYou: checked })
                                }
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                visible: ColorSchemes.materialYouEnabled
                                spacing: 2
                                uniformCellSizes: true

                                Repeater {
                                    model: [
                                        { key: "auto", label: ColorSchemes.translate("appearance.automatic") },
                                        { key: "light", label: ColorSchemes.translate("appearance.light") },
                                        { key: "dark", label: ColorSchemes.translate("appearance.dark") }
                                    ]

                                    delegate: Chip {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        text: modelData.label
                                        Accessible.name: "Material You · " + text
                                        selected: ColorSchemes.options.materialYouVariant === modelData.key
                                        Accessible.role: Accessible.RadioButton
                                        Accessible.checkable: true
                                        Accessible.checked: selected
                                        onClicked: ColorSchemes.updateOptions({ materialYouVariant: modelData.key })
                                    }
                                }
                            }
                            SettingRow {
                                visible: ColorSchemes.materialYouEnabled
                                label: ColorSchemes.translate("appearance.materialYouStyle")
                            }
                            GridLayout {
                                Layout.fillWidth: true
                                visible: ColorSchemes.materialYouEnabled
                                columns: 3
                                columnSpacing: 2
                                rowSpacing: 4
                                uniformCellWidths: true

                                Repeater {
                                    model: ColorSchemes.materialYouStyles

                                    delegate: Chip {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        text: ColorSchemes.translate(modelData.label)
                                        Accessible.name: "Material You · " + text
                                        selected: ColorSchemes.options.materialYouStyle === modelData.key
                                        Accessible.role: Accessible.RadioButton
                                        Accessible.checkable: true
                                        Accessible.checked: selected
                                        onClicked: {
                                            if (!selected)
                                                ColorSchemes.updateOptions({ materialYouStyle: modelData.key })
                                        }
                                    }
                                }
                            }
                            SettingNote {
                                visible: ColorSchemes.materialYouEnabled
                                text: {
                                    if (!visible)
                                        return ""
                                    switch (ColorSchemes.wallpaperColorStatus) {
                                    case "loading":
                                        return ColorSchemes.translate(ColorSchemes.wallpaperPalettes
                                            ? "appearance.wallpaperColorsUpdatingPrevious" : "appearance.generatingWallpaperColors")
                                    case "missing":
                                        return ColorSchemes.translate(ColorSchemes.wallpaperPalettes
                                            ? "appearance.wallpaperColorsUsingPrevious" : "appearance.matugenMissing")
                                    case "unavailable":
                                        return ColorSchemes.translate(ColorSchemes.wallpaperPalettes
                                            ? "appearance.wallpaperColorsUsingPrevious" : "appearance.wallpaperColorsUnavailable")
                                    }
                                    return ColorSchemes.translate((panel.felidbarTheme?.materialYouDark ?? panel.theme.dark)
                                        ? "appearance.materialYouDark" : "appearance.materialYouLight")
                                }
                            }
                        }

                        SectionTitle {
                            Layout.topMargin: 4
                            visible: !ColorSchemes.materialYouEnabled && ColorSchemes.mode !== "system"
                            text: ColorSchemes.translate("appearance.accentColor")
                        }
                        SettingsCard {
                            visible: !ColorSchemes.materialYouEnabled && ColorSchemes.mode !== "system"
                            SettingRow {
                                label: ColorSchemes.translate("appearance.windowsAccentColor")
                                Rectangle {
                                    implicitWidth: 12
                                    implicitHeight: 12
                                    radius: width / 2
                                    color: panel.theme.system.accent
                                    border.color: panel.theme.colors.textSecondary
                                    border.width: 1
                                }
                                SettingSwitch {
                                    Accessible.name: parent.label
                                    checked: panel.felidbarTheme?.useSystemAccent ?? false
                                    onToggled: ColorSchemes.updateOptions({ systemAccent: checked })
                                }
                            }
                        }

                        SectionTitle {
                            Layout.topMargin: 5
                            text: ColorSchemes.translate("appearance.colorScheme")
                        }
                        SettingNote {
                            visible: ColorSchemes.mode !== "palette" || ColorSchemes.materialYouEnabled
                            text: ColorSchemes.translate("appearance.paletteSetsMode")
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: viewport.width >= 536 ? 5 : 3
                            uniformCellWidths: true
                            columnSpacing: 5
                            rowSpacing: 5

                            Repeater {
                                model: ColorSchemes.schemes
                                delegate: SchemeCard {
                                    required property var modelData
                                    scheme: modelData
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: !panel.searching && panel.route === "general"
                        spacing: 7

                        SectionTitle {
                            Layout.topMargin: 4
                            text: ColorSchemes.translate("appearance.interface")
                        }
                        SettingsCard {
                            SettingRow {
                                label: ColorSchemes.translate("appearance.language")

                                ComboBox {
                                    id: languagePicker

                                    Layout.preferredWidth: 168
                                    Accessible.name: ColorSchemes.translate("appearance.languageSelector")
                                    font: panel.font
                                    model: ColorSchemes.languages
                                    textRole: "label"
                                    valueRole: "code"
                                    currentIndex: ColorSchemes.languages.findIndex(language => language.code === ColorSchemes.language)
                                    // Keep the list inside this window so opening it doesn't transfer native focus.
                                    popup.popupType: Popup.Item
                                    popup.y: languagePicker.height + 4
                                    popup.background: Rectangle {
                                        radius: 12
                                        color: panel.theme.colors.card
                                        border.width: panel.felidbarTheme?.popupOutline ? 1 : 0
                                        border.color: panel.theme.colors.cardBorder
                                    }
                                    onActivated: index => ColorSchemes.updateOptions({ language: valueAt(index) })
                                }
                            }
                        }

                    }
                    PageLoader {
                        active: panel.settingsVisible && panel.route === "bar"
                        sourceComponent: BarPage {}
                    }

                    component BarPage: ColumnLayout {
                        spacing: 7
                        SectionTitle {
                            Layout.topMargin: 4
                            text: ColorSchemes.translate("appearance.barStyle")
                        }
                        SettingsCard {
                            SettingRow {
                                label: ColorSchemes.translate("appearance.barFormat")

                                Repeater {
                                    model: ["classic", "pills"]

                                    delegate: Chip {
                                        required property string modelData

                                        text: ColorSchemes.translate(modelData === "pills"
                                            ? "appearance.barFormatPills" : "appearance.barFormatClassic")
                                        selected: ColorSchemes.options.barFormat === modelData
                                        Accessible.role: Accessible.RadioButton
                                        Accessible.checkable: true
                                        Accessible.checked: selected
                                        onClicked: {
                                            if (!selected)
                                                ColorSchemes.updateOptions({ barFormat: modelData })
                                        }
                                    }
                                }
                            }

                            BarMarginPicker {
                                Layout.fillWidth: true
                                Layout.topMargin: 4
                                theme: panel.theme
                                font: panel.font
                                enabled: panel.savedMargins !== null
                                floating: panel.floatingBar
                                onPicked: floating => panel.setFloating(floating)
                            }
                            SettingNote {
                                text: panel.marginMessage || ColorSchemes.translate(Addon.Storage.exportOnly
                                    ? "appearance.configExportHint" : "appearance.floatingBarHint")
                            }

                        }
                        SectionTitle { text: ColorSchemes.translate("settings.barSurface") }
                        SettingsCard {
                            SettingRow {
                                label: ColorSchemes.translate("appearance.barOutline")
                                SettingSwitch {
                                    Accessible.name: parent.label
                                    checked: ColorSchemes.options.barOutline
                                    onToggled: ColorSchemes.updateOptions({ barOutline: checked })
                                }
                            }

                            SettingRow {
                                label: ColorSchemes.translate("appearance.barOpacity")
                                SettingSlider {
                                    Accessible.name: parent.label
                                    from: 55
                                    to: 100
                                    value: ColorSchemes.options.barOpacity
                                    onAdjusted: nextValue => ColorSchemes.updateOptions({ barOpacity: Math.round(nextValue) }, true)
                                }
                                Text {
                                    Layout.preferredWidth: 39
                                    horizontalAlignment: Text.AlignRight
                                    text: ColorSchemes.translate("format.percent").arg(ColorSchemes.options.barOpacity)
                                    color: panel.theme.colors.textSecondary
                                    font: panel.font
                                }
                            }

                            SettingRow {
                                label: ColorSchemes.translate("appearance.barCorners")
                                SettingSlider {
                                    id: barCorners

                                    Accessible.name: ColorSchemes.translate("appearance.barCornerRadius")
                                    from: 0
                                    to: 18
                                    value: panel.floatingBar ? ColorSchemes.floatingBarRadius : ColorSchemes.options.barRadius
                                    onAdjusted: nextValue => ColorSchemes.updateOptions(panel.floatingBar
                                        ? { floatingBarRadius: Math.round(nextValue) } : { barRadius: Math.round(nextValue) }, true)
                                }
                                Text {
                                    Layout.preferredWidth: 39
                                    horizontalAlignment: Text.AlignRight
                                    text: ColorSchemes.translate("format.pixels").arg(barCorners.value)
                                    color: panel.theme.colors.textSecondary
                                    font: panel.font
                                }
                                Chip {
                                    text: ColorSchemes.translate("appearance.default")
                                    Accessible.name: ColorSchemes.translate("appearance.restoreDefaultBarCorners")
                                    enabled: panel.floatingBar ? ColorSchemes.options.floatingBarRadius !== null
                                        : ColorSchemes.options.barRadius !== 0
                                    onClicked: ColorSchemes.updateOptions(panel.floatingBar
                                        ? { floatingBarRadius: null } : { barRadius: 0 })
                                }
                            }

                            SettingRow {
                                label: ColorSchemes.translate("appearance.barGroupInset")
                                SettingSwitch {
                                    Accessible.name: parent.label
                                    checked: ColorSchemes.options.autoBarGroupInset
                                    onToggled: ColorSchemes.updateOptions({ autoBarGroupInset: checked })
                                }
                            }

                        }
                        SectionTitle { text: ColorSchemes.translate("settings.behavior") }
                        SettingsCard {
                            SettingRow {
                                label: ColorSchemes.translate("appearance.barTooltips")
                                SettingSwitch {
                                    Accessible.name: parent.label
                                    checked: ColorSchemes.options.barTooltips
                                    onToggled: ColorSchemes.updateOptions({ barTooltips: checked })
                                }
                            }

                        }
                    }
                    PageLoader {
                        active: panel.settingsVisible && ["launcher", "popup", "notifications"].includes(panel.route)
                        sourceComponent: PopupPage {}
                    }

                    component PopupPage: ColumnLayout {
                        SettingsCard {
                            visible: panel.route === "launcher"
                            SettingRow {
                                label: ColorSchemes.translate("appearance.quickLaunchBarIcon")
                                SettingSwitch {
                                    Accessible.name: parent.label
                                    checked: ColorSchemes.options.quickLaunchBarIcon
                                    onToggled: ColorSchemes.updateOptions({ quickLaunchBarIcon: checked })
                                }
                            }
                            SettingNote { text: panel.launcherHint }
                        }

                        SettingsCard {
                            visible: panel.route === "popup"
                            SettingRow {
                                label: ColorSchemes.translate("appearance.popupOutlines")
                                SettingSwitch {
                                    Accessible.name: parent.label
                                    checked: ColorSchemes.options.popupOutline
                                    onToggled: ColorSchemes.updateOptions({ popupOutline: checked })
                                }
                            }

                            SettingRow {
                                label: ColorSchemes.translate("appearance.popupOpacity")
                                SettingSlider {
                                    Accessible.name: parent.label
                                    from: 55
                                    to: 100
                                    value: ColorSchemes.options.popupOpacity
                                    onAdjusted: nextValue => ColorSchemes.updateOptions({ popupOpacity: Math.round(nextValue) }, true)
                                }
                                Text {
                                    Layout.preferredWidth: 39
                                    horizontalAlignment: Text.AlignRight
                                    text: ColorSchemes.translate("format.percent").arg(ColorSchemes.options.popupOpacity)
                                    color: panel.theme.colors.textSecondary
                                    font: panel.font
                                }
                            }

                            SettingRow {
                                label: ColorSchemes.translate("appearance.popupCorners")
                                SettingSlider {
                                    Accessible.name: ColorSchemes.translate("appearance.popupCorners")
                                    from: 0
                                    to: ColorSchemes.maxPopupRadius
                                    value: ColorSchemes.options.popupRadius ?? panel.defaultPopupRadius
                                    onAdjusted: nextValue => ColorSchemes.updateOptions({ popupRadius: Math.round(nextValue) }, true)
                                }
                                Text {
                                    Layout.preferredWidth: 39
                                    horizontalAlignment: Text.AlignRight
                                    text: ColorSchemes.translate("format.pixels").arg(ColorSchemes.options.popupRadius ?? panel.defaultPopupRadius)
                                    color: panel.theme.colors.textSecondary
                                    font: panel.font
                                }
                                Chip {
                                    text: ColorSchemes.translate("appearance.default")
                                    Accessible.name: ColorSchemes.translate("appearance.restoreDefaultPopupCorners")
                                    enabled: ColorSchemes.options.popupRadius !== null
                                    onClicked: ColorSchemes.updateOptions({ popupRadius: null })
                                }
                            }
                        }

                        SettingsCard {
                            visible: panel.route === "notifications"
                            SettingRow {
                                label: ColorSchemes.translate("appearance.alwaysShowNotificationIcon")
                                SettingSwitch {
                                    Accessible.name: parent.label
                                    checked: ColorSchemes.options.alwaysShowNotificationIcon
                                    onToggled: ColorSchemes.updateOptions({ alwaysShowNotificationIcon: checked })
                                }
                            }
                            SettingRow { label: ColorSchemes.translate("appearance.notificationPreviewDuration") }
                            SettingNote { text: ColorSchemes.translate("appearance.notificationPreviewHint") }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: width >= 375 ? 4 : 2
                                uniformCellWidths: true
                                columnSpacing: 4
                                rowSpacing: 4

                                Repeater {
                                    model: ColorSchemes.notificationPreviewDurations

                                    delegate: Chip {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        text: ColorSchemes.translate(modelData.label)
                                        selected: ColorSchemes.options.notificationPreviewTimeout === modelData.timeout
                                        Accessible.role: Accessible.RadioButton
                                        Accessible.checkable: true
                                        Accessible.checked: selected
                                        onClicked: {
                                            if (!selected)
                                                ColorSchemes.updateOptions({ notificationPreviewTimeout: modelData.timeout })
                                        }
                                    }
                                }
                            }
                        }

                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: !panel.searching && panel.route === "weather"
                        spacing: 7

                        SectionTitle { text: ColorSchemes.translate("appearance.weatherLocation") }

                        Loader {
                            active: panel.visible && panel.settingsVisible && panel.route === "weather"
                            Layout.fillWidth: true

                            sourceComponent: Rectangle {
                                implicitHeight: weatherRows.implicitHeight + 20
                                radius: 18
                                color: panel.theme.colors.card

                                WeatherForecast {
                                    id: weather
                                    locationId: "weather"
                                    units: ColorSchemes.options.weatherUnits
                                }

                                ColumnLayout {
                                    id: weatherRows

                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.margins: 10
                                    spacing: 6

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 4

                                        Glyph { text: "\ue55f" }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1

                                            Text {
                                                Layout.fillWidth: true
                                                text: weather.hasLocation ? weather.location.name : ColorSchemes.translate("appearance.noCitySet")
                                                color: panel.theme.colors.text
                                                font: panel.font
                                                elide: Text.ElideRight
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                visible: text !== ""
                                                text: weather.location.region ?? ""
                                                color: panel.theme.colors.textSecondary
                                                font.family: panel.font.family
                                                font.pixelSize: 11
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }

                                    TextField {
                                        id: citySearch

                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 36
                                        leftPadding: 10
                                        rightPadding: 10
                                        placeholderText: ColorSchemes.translate("appearance.searchCityState")
                                        Accessible.name: placeholderText
                                        color: panel.theme.colors.text
                                        placeholderTextColor: panel.theme.colors.textSecondary
                                        onTextEdited: weather.search(text)
                                        onAccepted: {
                                            if (weather.searchResults.length > 0)
                                                placeResults.pick(weather.searchResults[0])
                                        }
                                        background: Rectangle {
                                            radius: 12
                                            color: panel.theme.colors.background
                                            border.width: citySearch.activeFocus ? 1 : 0
                                            border.color: panel.theme.colors.accent
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        visible: text !== ""
                                        text: weather.searching ? ColorSchemes.translate("common.searching") : weather.searchError
                                        color: panel.theme.colors.textSecondary
                                        font: panel.font
                                        wrapMode: Text.Wrap
                                    }

                                    ListView {
                                        id: placeResults

                                        function pick(place: var) {
                                            weather.setLocation(place)
                                            citySearch.clear()
                                            weather.search("")
                                        }

                                        Layout.fillWidth: true
                                        Layout.preferredHeight: Math.min(112, contentHeight)
                                        visible: count > 0 && citySearch.text.trim().length >= 2
                                        clip: true
                                        boundsBehavior: Flickable.StopAtBounds
                                        model: weather.searchResults
                                        delegate: ItemDelegate {
                                            required property var modelData
                                            width: ListView.view.width
                                            text: [modelData.name, modelData.region].filter(Boolean).join(" · ")
                                            onClicked: placeResults.pick(modelData)
                                        }
                                    }
                                }
                            }
                        }

                        SectionTitle { text: ColorSchemes.translate("appearance.weatherUnits") }
                        SettingsCard {
                            GridLayout {
                                Layout.fillWidth: true
                                columns: width >= 340 ? 2 : 1
                                uniformCellWidths: true
                                columnSpacing: 4
                                rowSpacing: 4

                                Repeater {
                                    model: [
                                        { key: "metric", label: "appearance.weatherMetric" },
                                        { key: "imperial", label: "appearance.weatherImperial" }
                                    ]

                                    delegate: Chip {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        text: ColorSchemes.translate(modelData.label)
                                        selected: ColorSchemes.options.weatherUnits === modelData.key
                                        Accessible.role: Accessible.RadioButton
                                        Accessible.checkable: true
                                        Accessible.checked: selected
                                        onClicked: {
                                            if (!selected)
                                                ColorSchemes.updateOptions({ weatherUnits: modelData.key })
                                        }
                                    }
                                }
                            }
                        }

                    }
                    PageLoader {
                        active: panel.settingsVisible && panel.route === "clock"
                        sourceComponent: ClockPage {}
                    }

                    component ClockPage: ColumnLayout {
                        SectionTitle { text: ColorSchemes.translate("appearance.clockFormat") }
                        SettingsCard {
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                Repeater {
                                    model: [
                                        { key: "auto", label: "appearance.clockAsWindows" },
                                        { key: "24h", label: "appearance.clock24h" },
                                        { key: "12h", label: "appearance.clock12h" }
                                    ]

                                    delegate: Chip {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        text: ColorSchemes.translate(modelData.label)
                                        selected: ColorSchemes.options.clockFormat === modelData.key
                                        Accessible.role: Accessible.RadioButton
                                        Accessible.checkable: true
                                        Accessible.checked: selected
                                        onClicked: {
                                            if (!selected)
                                                ColorSchemes.updateOptions({ clockFormat: modelData.key })
                                        }
                                    }
                                }
                            }
                        }
                        SectionTitle { text: ColorSchemes.translate("calendar.calendar") }
                        SettingsCard {
                            SettingRow {
                                label: ColorSchemes.translate("calendar.showHolidays")
                                SettingSwitch {
                                    Accessible.name: parent.label
                                    checked: ColorSchemes.options.showHolidays
                                    onToggled: ColorSchemes.updateOptions({ showHolidays: checked })
                                }
                            }
                            SettingNote { text: ColorSchemes.translate("calendar.holidaySource") }
                        }
                    }
                    PageLoader {
                        active: panel.settingsVisible && panel.route === "shortcuts"
                        sourceComponent: ShortcutsPage {}
                    }

                    component ShortcutsPage: ColumnLayout {
                        spacing: 7

                        SectionTitle { text: ColorSchemes.translate("showKeys.title") }
                        SettingsCard {
                            SettingRow {
                                label: ColorSchemes.translate("showKeys.enable")
                                SettingSwitch {
                                    Accessible.name: parent.label
                                    checked: ShowKeys.requested
                                    enabled: !ShowKeys.stopping
                                    onClicked: ShowKeys.toggle(panel.anchor)
                                }
                            }
                            SettingNote { text: ColorSchemes.translate("showKeys.privacy") }
                            SettingNote {
                                visible: ShowKeys.unavailable
                                text: ColorSchemes.translate("showKeys.failed")
                                color: panel.theme.colors.critical
                                Accessible.role: Accessible.AlertMessage
                                Accessible.name: text
                            }
                            SettingRow {
                                label: ColorSchemes.translate("showKeys.duration").arg(ColorSchemes.options.keyDisplayTime)
                                SettingSlider {
                                    Accessible.name: parent.label
                                    from: 500
                                    to: 5000
                                    stepSize: 250
                                    snapMode: Slider.SnapAlways
                                    value: ColorSchemes.options.keyDisplayTime
                                    onAdjusted: nextValue => ColorSchemes.updateOptions({ keyDisplayTime: Math.round(nextValue) }, true)
                                }
                            }
                            SettingRow {
                                label: ColorSchemes.translate("showKeys.position")
                                Repeater {
                                    model: ["top", "center", "bottom"]
                                    delegate: Chip {
                                        required property string modelData
                                        text: ColorSchemes.translate("showKeys." + modelData)
                                        selected: ColorSchemes.options.keyPlacement === modelData
                                        Accessible.role: Accessible.RadioButton
                                        Accessible.checkable: true
                                        Accessible.checked: selected
                                        onClicked: ColorSchemes.updateOptions({ keyPlacement: modelData })
                                    }
                                }
                            }
                            Chip {
                                Layout.fillWidth: true
                                text: ColorSchemes.translate("showKeys.preview")
                                onClicked: ShowKeys.preview(panel.anchor)
                            }
                            SettingNote { text: ColorSchemes.translate("showKeys.hotkey") }
                            ShortcutRecorder {
                                id: showKeysRecorder
                                option: "showKeys"
                                actionName: ColorSchemes.translate("showKeys.title")
                            }
                            SettingNote {
                                visible: showKeysRecorder.problem !== ""
                                text: visible ? ColorSchemes.translate(showKeysRecorder.problem) : ""
                                color: panel.theme.colors.critical
                                Accessible.role: Accessible.AlertMessage
                                Accessible.name: text
                            }
                        }

                        Repeater {
                            model: [
                                { option: "launcher", title: "launcher.quickLaunch", detail: "appearance.shortcutLauncherHint" },
                                { option: "gallery", title: "appearance.galleryTab", detail: "appearance.shortcutGalleryHint" },
                                { option: "clipboard", title: "clipboard.clipboard", detail: "appearance.shortcutClipboardHint" }
                            ]

                            delegate: SettingsCard {
                                id: shortcutCard

                                required property var modelData

                                SettingRow { label: ColorSchemes.translate(shortcutCard.modelData.title) }
                                SettingNote { text: ColorSchemes.translate(shortcutCard.modelData.detail) }
                                ShortcutRecorder {
                                    id: shortcutRecorder

                                    option: shortcutCard.modelData.option
                                    actionName: ColorSchemes.translate(shortcutCard.modelData.title)
                                }
                                SettingNote {
                                    visible: shortcutRecorder.problem !== ""
                                    text: visible ? ColorSchemes.translate(shortcutRecorder.problem) : ""
                                    color: panel.theme.colors.critical
                                    Accessible.role: Accessible.AlertMessage
                                    Accessible.name: text
                                }
                            }
                        }

                        SettingsCard {
                            SettingRow { label: ColorSchemes.translate("appearance.shortcutPanelScreen") }
                            SettingNote { text: ColorSchemes.translate("appearance.shortcutPanelScreenHint") }

                            RowLayout {
                                enabled: !panel.shortcutEditor.applying
                                spacing: 4

                                Repeater {
                                    model: [
                                        { value: "primary", label: "appearance.systemPrimaryScreen" },
                                        { value: "cursor", label: "appearance.shortcutCursorScreen" }
                                    ]

                                    delegate: Chip {
                                        required property var modelData
                                        text: ColorSchemes.translate(modelData.label)
                                        selected: panel.shortcutEditor.values.panelScreen === modelData.value
                                        Accessible.role: Accessible.RadioButton
                                        Accessible.checkable: true
                                        Accessible.checked: selected
                                        onClicked: {
                                            if (!selected)
                                                panel.shortcutEditor.edit("panelScreen", modelData.value)
                                        }
                                    }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true

                            Chip {
                                text: ColorSchemes.translate("appearance.shortcutRestore")
                                enabled: panel.shortcutEditor.canRestore
                                onClicked: panel.shortcutEditor.draft = ColorSchemes.shortcutDefaults
                            }
                            Item { Layout.fillWidth: true }
                            Chip {
                                text: ColorSchemes.translate("appearance.apply")
                                Accessible.name: ColorSchemes.translate("appearance.shortcutApply")
                                enabled: panel.shortcutEditor.modified && !panel.shortcutEditor.applying
                                selected: enabled
                                onClicked: panel.shortcutEditor.apply()
                            }
                        }
                        SettingNote { text: ColorSchemes.translate("appearance.shortcutApplyHint") }
                        SettingNote { text: ColorSchemes.translate("appearance.shortcutExternalHint") }
                    }

                    PageLoader {
                        active: panel.settingsVisible && panel.route === "general"
                        sourceComponent: GeneralPage {}
                    }

                    component GeneralPage: ColumnLayout {
                        spacing: 7

                        SettingsCard {
                            SettingRow { label: ColorSchemes.translate("appearance.systemScreens") }
                            SettingNote { text: ColorSchemes.translate("appearance.systemScreensHint") }

                            RowLayout {
                                enabled: panel.systemEditor.saved?.screens != null
                                spacing: 4

                                Repeater {
                                    model: [
                                        { value: "primary", label: "appearance.systemPrimaryScreen" },
                                        { value: "all", label: "appearance.systemAllScreens" }
                                    ]

                                    delegate: Chip {
                                        required property var modelData
                                        text: ColorSchemes.translate(modelData.label)
                                        selected: panel.systemEditor.screenMode === modelData.value
                                        Accessible.role: Accessible.RadioButton
                                        Accessible.checkable: true
                                        Accessible.checked: selected
                                        onClicked: panel.systemEditor.screenMode = modelData.value
                                    }
                                }
                            }
                            SettingNote {
                                visible: panel.systemEditor.saved !== null && panel.systemEditor.saved.screens === null
                                text: ColorSchemes.translate("appearance.systemScreensUnsupported")
                            }
                        }

                        SettingsCard {
                            SettingRow {
                                label: ColorSchemes.translate("appearance.systemUpdates")

                                SettingSwitch {
                                    Accessible.name: parent.label
                                    enabled: panel.systemEditor.saved?.updates != null
                                    checked: panel.systemEditor.updateCheck
                                    onToggled: panel.systemEditor.updateCheck = checked
                                }
                            }
                            SettingNote {
                                text: ColorSchemes.translate(panel.systemEditor.saved?.updates != null
                                    ? "appearance.systemUpdatesHint" : "appearance.systemUpdatesUnsupported")
                            }
                        }

                        Chip {
                            Layout.alignment: Qt.AlignRight
                            text: ColorSchemes.translate("appearance.apply")
                            Accessible.name: ColorSchemes.translate("appearance.systemApply")
                            enabled: panel.systemEditor.modified
                            selected: enabled
                            onClicked: panel.systemEditor.apply()
                        }
                        SettingNote {
                            text: ColorSchemes.translate(panel.systemEditor.messageKey || (Addon.Storage.exportOnly
                                ? "appearance.configExportHint" : panel.systemEditor.updatesModified
                                ? "appearance.systemRestartHint" : "appearance.systemApplyHint"))
                            color: panel.systemEditor.messageKey && panel.systemEditor.messageKey !== "appearance.configExported"
                                ? panel.theme.colors.critical : panel.theme.colors.textSecondary
                            Accessible.name: text
                            Accessible.role: panel.systemEditor.messageKey ? Accessible.AlertMessage : Accessible.StaticText
                        }

                    }
                    PageLoader {
                        active: panel.settingsVisible && panel.route === "updates"
                        sourceComponent: UpdatesPage {}
                    }

                    component UpdatesPage: ColumnLayout {
                        SectionTitle { text: ColorSchemes.translate("updates.schedule") }
                        SettingsCard {
                            Repeater {
                                model: [
                                    { key: "windowsCheckHours", label: "Windows Update", hours: [6, 12, 24, 48] },
                                    { key: "packageCheckHours", label: "Winget / Scoop", hours: [1, 4, 8, 24] }
                                ]
                                delegate: SettingRow {
                                    id: schedule
                                    required property var modelData
                                    label: modelData.label
                                    Repeater {
                                        model: schedule.modelData.hours
                                        delegate: Chip {
                                            required property int modelData
                                            text: ColorSchemes.translate("format.hours").arg(modelData)
                                            selected: ColorSchemes.options[schedule.modelData.key] === modelData
                                            Accessible.role: Accessible.RadioButton
                                            Accessible.name: schedule.label + " · " + text
                                            Accessible.checkable: true
                                            Accessible.checked: selected
                                            onClicked: ColorSchemes.updateOptions({ [schedule.modelData.key]: modelData })
                                        }
                                    }
                                }
                            }
                            SettingNote { text: ColorSchemes.translate("updates.scheduleHint") }
                        }
                    }

                    PageLoader {
                        active: panel.settingsVisible && panel.route === "workspaces"
                        sourceComponent: WorkspacesPage {}
                    }

                    component WorkspacesPage: ColumnLayout {
                        spacing: 7

                        SettingsCard {
                            SettingRow {
                                label: ColorSchemes.translate("appearance.hideEmptyWorkspaces")
                                SettingSwitch {
                                    Accessible.name: parent.label
                                    checked: ColorSchemes.options.hideEmptyWorkspaces
                                    onToggled: ColorSchemes.updateOptions({ hideEmptyWorkspaces: checked })
                                }
                            }
                            SettingNote { text: ColorSchemes.translate("appearance.hideEmptyWorkspacesHint") }
                        }

                        SettingsCard {
                            SettingRow {
                                label: ColorSchemes.translate("appearance.workspaceVirtualDesktops")
                                SettingSwitch {
                                    Accessible.name: parent.label
                                    checked: ColorSchemes.options.workspaceVirtualDesktops
                                    onToggled: ColorSchemes.updateOptions({ workspaceVirtualDesktops: checked })
                                }
                            }
                            SettingNote { text: ColorSchemes.translate("appearance.workspaceVirtualDesktopsHint") }
                        }
                    }

                    Loader {
                        Layout.fillWidth: true
                        active: panel.visible && panel.settingsVisible && panel.route === "hardware"
                        visible: active && !panel.searching
                        sourceComponent: Hardware.HardwareSettings {
                            theme: panel.theme
                            settingsViewport: viewport
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: ColorSchemes.saveFailed
                        text: ColorSchemes.translate("appearance.couldNotSavePreferences")
                        color: panel.theme.colors.critical
                        font: panel.font
                        wrapMode: Text.Wrap
                        Accessible.role: Accessible.AlertMessage
                    }
                }
            }

            RowLayout {
                Layout.row: panel.sideNavigation ? 3 : 4
                Layout.column: panel.sideNavigation ? 1 : 0
                Layout.columnSpan: panel.sideNavigation ? 1 : 2
                Layout.fillWidth: true
                visible: panel.settingsVisible && panel.editingWidgets && !panel.searching && (panel.widgetEditor.widgetsChanged || panel.widgetEditor.widgetMessageKey !== "")

                Text {
                    Layout.fillWidth: true
                    text: ColorSchemes.translate(panel.widgetEditor.widgetMessageKey || (Addon.Storage.exportOnly
                        ? (panel.widgetEditor.widgetConfigChanged ? "appearance.configExportHint" : "widgets.exportHint")
                        : "settings.draft"))
                    wrapMode: Text.WordWrap
                    color: panel.theme.colors.textSecondary
                    font: panel.font
                }

                Chip {
                    text: ColorSchemes.translate("common.cancel")
                    visible: panel.widgetEditor.widgetsChanged
                    onClicked: panel.widgetEditor.loadWidgets()
                }

                Chip {
                    text: ColorSchemes.translate("appearance.apply")
                    Accessible.name: ColorSchemes.translate("widgets.apply")
                    enabled: panel.widgetEditor.widgetsChanged
                    selected: enabled
                    onClicked: panel.widgetEditor.applyWidgets()
                }
            }

            Loader {
                Layout.row: 5
                visible: active
                Layout.column: 0
                Layout.columnSpan: 2
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: 1
                active: panel.visible && !panel.settingsVisible
                sourceComponent: RowLayout {
                    id: guide
                    spacing: 18
                    property var checks: null
                    property string lhmStatus: "checking"
                    property bool notificationSettingsFailed: false
                    readonly property list<string> checkKeys: ["fonts", "powershell", "matugen", "komorebi", "lhm"]
                    readonly property bool checking: panel.guiding && panel.step === 1
                    onCheckingChanged: if (checking) Qt.callLater(checkEnvironment)
                    Connections {
                        target: panel
                        function onPageKeyChanged() { scroll.contentY = 0 }
                    }

                    Shared.LhmReader {
                        active: guide.checking
                        endpoint: "http://localhost:8085/data.json"
                        timeout: 2500
                        onActiveChanged: if (active) Qt.callLater(read)
                        onSample: tree => guide.lhmStatus = Array.isArray(tree?.Children) ? "connected" : "notConnected"
                    }

                    function executableStatus(name: string, locations: list<string>): string {
                        if (locations.some(path => path !== "" && FileStore.exists(path)))
                            return "available"
                        const path = Environment.value("PATH")
                        let incomplete = path.trim() === ""
                        for (const entry of path.split(";")) {
                            const directory = entry.trim().replace(/^"|"$/g, "").replace(/\\/g, "/")
                            // Avoid probing network paths or resolving relative PATH entries against the config folder.
                            if (!/^[a-z]:\//i.test(directory)) {
                                incomplete = true
                                continue
                            }
                            if (FileStore.exists(directory + "/" + name))
                                return "available"
                        }
                        return incomplete ? "notChecked" : "missing"
                    }

                    function checkEnvironment() {
                        const fonts = Qt.fontFamilies()
                        const windows = Environment.value("SystemRoot")
                        const powershell = windows === "" ? "notChecked"
                            : FileStore.exists(windows + "/System32/WindowsPowerShell/v1.0/powershell.exe") ? "available" : "missing"
                        checks = {
                            fonts: fonts.length === 0 ? "notChecked"
                                : fonts.includes("Segoe UI Variable") && fonts.includes("Material Symbols Rounded") ? "available" : "missing",
                            powershell: powershell,
                            matugen: executableStatus("matugen.exe", ["%USERPROFILE%/.cargo/bin/matugen.exe",
                                "%LOCALAPPDATA%/YASB/matugen/bin/matugen.exe"]),
                            komorebi: executableStatus("komorebic.exe", [Environment.value("KOMOREBIC_PATH"),
                                "%ProgramFiles%/komorebi/bin/komorebic.exe"])
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 216
                        Layout.fillHeight: true
                        visible: panel.guiding && panel.width >= 620 && panel.height >= 420
                        radius: 21
                        color: panel.theme.colors.card
                        Accessible.ignored: true

                        Column {
                            anchors.centerIn: parent
                            width: parent.width - 28
                            spacing: 14

                            Rectangle {
                                width: parent.width
                                height: 119
                                radius: 16
                                color: panel.theme.colors.background
                                border.width: 1
                                border.color: panel.theme.popup.border

                                Rectangle {
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.margins: 8
                                    height: 17
                                    radius: 8
                                    color: panel.theme.colors.card

                                    Row {
                                        anchors.left: parent.left
                                        anchors.leftMargin: 7
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 4
                                        Repeater {
                                            model: 4
                                            Rectangle {
                                                required property int index
                                                width: index === 0 ? 18 : 6
                                                height: 6
                                                radius: 3
                                                color: index === 0 ? panel.theme.colors.accent
                                                    : Qt.alpha(panel.theme.colors.textSecondary, 0.45)
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    anchors.centerIn: parent
                                    anchors.verticalCenterOffset: 9
                                    width: 101
                                    height: 57
                                    radius: 13
                                    color: panel.theme.colors.card
                                    border.width: 1
                                    border.color: Qt.alpha(panel.theme.colors.accent, 0.4)

                                    Row {
                                        anchors.centerIn: parent
                                        spacing: 8
                                        Rectangle {
                                            width: 23
                                            height: 23
                                            radius: 8
                                            color: panel.theme.colors.accent

                                            Text {
                                                anchors.centerIn: parent
                                                text: "\ue40a"
                                                font.family: panel.theme.popup.iconFont.family
                                                font.pixelSize: 15
                                                color: panel.theme.colors.textOnAccent
                                            }
                                        }
                                        Column {
                                            anchors.verticalCenter: parent.verticalCenter
                                            spacing: 5
                                            Rectangle {
                                                width: 45
                                                height: 5
                                                radius: 3
                                                color: panel.theme.colors.accent
                                            }
                                            Rectangle {
                                                width: 33
                                                height: 4
                                                radius: 2
                                                color: panel.theme.colors.textSecondary
                                                opacity: 0.5
                                            }
                                        }
                                    }
                                }
                            }

                            Text {
                                width: parent.width
                                text: ColorSchemes.translate("common.barName")
                                horizontalAlignment: Text.AlignHCenter
                                font.family: panel.theme.popup.font.family
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                                color: panel.theme.colors.text
                            }
                        }

                        Row {
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 18
                            anchors.horizontalCenter: parent.horizontalCenter
                            spacing: 5

                            Repeater {
                                model: panel.steps.length
                                Rectangle {
                                    required property int index
                                    width: index === panel.step ? 16 : 6
                                    height: 6
                                    radius: 3
                                    color: index === panel.step ? panel.theme.colors.accent
                                        : Qt.alpha(panel.theme.colors.textSecondary, 0.55)
                                }
                            }
                        }
                    }

                    Flickable {
                        id: scroll
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        clip: true
                        contentWidth: width
                        contentHeight: contents.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds
                        ScrollBar.vertical: ScrollBar {}
                        ColumnLayout {
                            id: contents
                            y: Math.max(0, (scroll.height - implicitHeight) / 2)
                            width: scroll.width - 12
                            spacing: 12
                            BodyLabel {
                                text: ColorSchemes.translate(panel.pageKey + "Body")
                                color: panel.theme.colors.text
                                font.pixelSize: 17
                                font.weight: Font.DemiBold
                            }
                            Repeater {
                                model: panel.guiding ? [] : ["v2", "v1"]
                                delegate: Rectangle {
                                    required property string modelData
                                    Layout.fillWidth: true
                                    implicitHeight: entry.implicitHeight + 24
                                    radius: 16
                                    color: panel.theme.colors.card
                                    ColumnLayout {
                                        id: entry
                                        anchors.fill: parent
                                        anchors.margins: 12
                                        spacing: 8
                                        BodyLabel {
                                            text: ColorSchemes.translate("gettingStarted." + modelData)
                                            color: panel.theme.colors.accent
                                            font.weight: Font.DemiBold
                                        }
                                        BodyLabel { text: ColorSchemes.translate("gettingStarted." + modelData + "Body") }
                                    }
                                }
                            }
                            BodyLabel {
                                visible: panel.guiding && panel.lastStep
                                text: ColorSchemes.activeLanguage.label + " · " + (panel.felidbarTheme?.activeScheme ?? ColorSchemes.activePalette).name
                                color: panel.theme.colors.accent
                                font.weight: Font.DemiBold
                            }
                            BodyLabel {
                                visible: panel.guiding && panel.lastStep
                                text: ColorSchemes.translate("gettingStarted.readyReturn")
                            }

                            BodyLabel {
                                visible: panel.guiding && panel.lastStep
                                text: ColorSchemes.translate("gettingStarted.readyShortcuts")
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                visible: panel.guiding && panel.step === 0

                                BodyLabel { text: ColorSchemes.translate("appearance.language") }

                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: width >= 300 ? 2 : 1
                                    uniformCellWidths: true

                                    Repeater {
                                        model: ColorSchemes.languages
                                        delegate: GuideButton {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            text: modelData.label
                                            selected: modelData.code === ColorSchemes.language
                                            Accessible.role: Accessible.RadioButton
                                            Accessible.checkable: true
                                            Accessible.checked: selected
                                            onClicked: {
                                                const code = modelData.code
                                                if (!selected)
                                                    ColorSchemes.updateOptions({ language: code })
                                            }
                                        }
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                visible: guide.checking
                                spacing: 4

                                Repeater {
                                    model: guide.checking ? guide.checkKeys : []

                                    delegate: Rectangle {
                                        id: check

                                        required property string modelData
                                        readonly property string status: modelData === "lhm" ? guide.lhmStatus
                                            : guide.checks?.[modelData] ?? "notChecked"
                                        Layout.fillWidth: true
                                        implicitHeight: checkText.implicitHeight + 12
                                        radius: 12
                                        color: panel.theme.colors.card

                                        ColumnLayout {
                                            id: checkText

                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.margins: 10
                                            spacing: 2

                                            RowLayout {
                                                Rectangle {
                                                    implicitWidth: 8
                                                    implicitHeight: 8
                                                    radius: width / 2
                                                    color: check.status === "available" || check.status === "connected" ? panel.theme.colors.success
                                                        : check.status === "missing" ? panel.theme.colors.critical
                                                        : panel.theme.colors.textSecondary
                                                    Accessible.ignored: true
                                                }

                                                BodyLabel {
                                                    text: ColorSchemes.translate("gettingStarted.checkStatus")
                                                        .arg(ColorSchemes.translate("gettingStarted." + check.modelData))
                                                        .arg(ColorSchemes.translate("gettingStarted." + check.status))
                                                    color: panel.theme.colors.text
                                                    font.weight: Font.DemiBold
                                                }
                                            }

                                            BodyLabel { text: ColorSchemes.translate("gettingStarted." + check.modelData + "Impact") }
                                        }
                                    }
                                }

                            }
                            BodyLabel {
                                visible: panel.guiding && panel.lastStep
                                Layout.topMargin: 8
                                text: ColorSchemes.translate("gettingStarted.thideHint")
                            }
                            GuideButton {
                                visible: panel.guiding && panel.lastStep
                                Layout.fillWidth: true
                                text: ColorSchemes.translate("gettingStarted.thideDownloads")
                                onClicked: Qt.openUrlExternally("https://github.com/amnweb/thide/releases/latest")
                            }
                            BodyLabel {
                                visible: panel.guiding && panel.step === 3
                                text: panel.launcherHint + " " + ColorSchemes.translate("gettingStarted.tourTools")
                            }
                            BodyLabel {
                                visible: panel.guiding && panel.step === 3
                                text: ColorSchemes.translate("gettingStarted.notifications")
                                font.weight: Font.DemiBold
                                color: panel.theme.colors.accent
                            }
                            ColumnLayout {
                                Layout.fillWidth: true
                                visible: panel.guiding && panel.step === 3
                                spacing: 10

                                BodyLabel { text: ColorSchemes.translate("gettingStarted.notificationsBody") }
                                BodyLabel { text: ColorSchemes.translate("gettingStarted.notificationsEnable") }
                                BodyLabel { text: ColorSchemes.translate("gettingStarted.notificationsDuplicates") }
                                BodyLabel { text: ColorSchemes.translate("gettingStarted.notificationsAccess") }

                                GuideButton {
                                    Layout.fillWidth: true
                                    text: ColorSchemes.translate("gettingStarted.openNotificationSettings")
                                    onClicked: guide.notificationSettingsFailed = !Qt.openUrlExternally("ms-settings:notifications")
                                }

                                BodyLabel {
                                    visible: guide.notificationSettingsFailed
                                    color: panel.theme.colors.critical
                                    text: ColorSchemes.translate("notifications.couldNotOpenWindowsSettings")
                                }
                            }
                        }
                    }
                }
            }

            BodyLabel {
                Layout.row: 6
                Layout.column: 0
                Layout.columnSpan: 2
                visible: panel.guiding && (panel.saveFailed || ColorSchemes.saveFailed)
                text: ColorSchemes.translate(panel.saveFailed ? "gettingStarted.saveFailed" : "appearance.couldNotSavePreferences")
                color: panel.theme.colors.critical
                Accessible.role: Accessible.AlertMessage
            }
            RowLayout {
                objectName: "layoutRecovery"
                Layout.row: 8
                Layout.column: 0
                Layout.columnSpan: 2
                Layout.fillWidth: true
                visible: panel.settingsVisible && Addon.Storage.recoveryReady
                spacing: 8

                BodyLabel {
                    text: ColorSchemes.translate(Addon.Storage.recoveryFailed
                        ? "appearance.recoveryFailed" : "appearance.layoutRecovered")
                    Accessible.role: Accessible.AlertMessage
                }
                GuideButton {
                    text: ColorSchemes.translate("appearance.keepLayout")
                    onClicked: Addon.Storage.resolveRecovery(false)
                }
                GuideButton {
                    text: ColorSchemes.translate("appearance.restoreLayout")
                    prominent: true
                    onClicked: {
                        if (Addon.Storage.resolveRecovery(true))
                            panel.dismiss()
                    }
                }
            }
            GridLayout {
                Layout.row: 7
                Layout.minimumWidth: 1
                Layout.column: 0
                Layout.columnSpan: 2
                Layout.fillWidth: true
                visible: panel.guiding
                enabled: !panel.finishing && !panel.shortcutEditor.applying
                columns: 3
                uniformCellWidths: true
                columnSpacing: 8
                GuideButton {
                    Layout.fillWidth: true
                    text: ColorSchemes.translate("gettingStarted.skip")
                    onClicked: panel.finish("skipped")
                }

                GuideButton {
                    Layout.fillWidth: true
                    enabled: panel.step > 0
                    text: ColorSchemes.translate("gettingStarted.back")
                    onClicked: {
                        panel.step--
                        if (!enabled)
                            advance.forceActiveFocus(Qt.TabFocusReason)
                    }
                }

                GuideButton {
                    id: advance

                    Layout.fillWidth: true
                    prominent: true
                    text: ColorSchemes.translate(panel.guiding && panel.lastStep ? "gettingStarted.finish" : "gettingStarted.next")
                    onClicked: {
                        if (panel.guiding && panel.lastStep)
                            panel.finish("completed")
                        else
                            panel.step++
                    }
                }
            }
        }
    }
}
