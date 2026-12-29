pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import "../../layouts" as Layouts
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Shapes
import Yasb
import Yasb.Bar
import Yasb.Common
import Yasb.Themes
import "../../components"
import "../../components/Audio"
import "../../themes/ColorSchemes"
import "../../integrations/ShowKeys"
import "Bluetooth"
import "Displays" as Displays
import "Displays/displays-logic.js" as DisplayLogic

Item {
    id: center

    component Icons: QtObject {
        property string settings
        property string power
        // The arrow on a tile that opens its page in Windows Settings
        property string chevron
        property string wifi
        property string ethernet
        property string bluetooth
        property string microphone
        property string microphoneOff
        property string volumeMuted
        property string previous
        property string play
        property string pause
        property string next
        // The button at the end of a slider that picks its screen or device
        property string sourceSelector
    }

    component Settings: QtObject {
        required property Theme theme

        property string icon: "\udb80\udd1b"
        property int iconSize: 20
        property color textColor: theme.colors.accent
        property font iconFont
        iconFont.family: "JetBrainsMono NFP"
        iconFont.weight: theme.bar.iconFont.weight
        // Hotkey that opens the popup, such as "alt+shift+c"
        property string hotkey: ""
        // A button at the end of the brightness, volume and microphone sliders that picks the screen or device
        property bool sourceSelector: true
        property bool showBrightness: true
        readonly property Icons icons: Icons {
            settings: "\ue8b8"
            power: "\uf8c7"
            chevron: "\ue5cc"
            wifi: "\ue63e"
            ethernet: "\ueb2f"
            bluetooth: "\ue1a7"
            microphone: "\ue31d"
            microphoneOff: "\ue02b"
            volumeMuted: "\ue04f"
            previous: "\ue045"
            play: "\ue037"
            pause: "\ue034"
            next: "\ue044"
            sourceSelector: "\ue5d7"
        }
        property int popupWidth: 360
        readonly property int tileHeight: 60
        property color popupColor: theme.popup.background
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupCardColor: theme.colors.card
        property color errorColor: theme.colors.critical
        property real popupRadius: 28
        property real popupGap: theme.popup.gap
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property color controlHoverColor: theme.colors.controlHover
        // A tile that is on, the sliders and the loading line
        property color accentColor: theme.colors.accent
        property color textOnAccentColor: theme.colors.textOnAccent
        // Shared geometry tokens for cards, rows, actions, menus, and selectors.
        readonly property real cardRadius: 16
        readonly property real cardPressedRadius: 11
        readonly property real groupedRadius: 5
        readonly property real rowRadius: 13
        readonly property real editorRadius: 8
        readonly property real actionRadius: 13
        readonly property real actionPressedRadius: 10
        readonly property real menuRadius: 17
        readonly property real menuItemRadius: 10
        readonly property int actionHeight: 36
        readonly property int rowHeight: 54
        readonly property int compactRowHeight: 43
        readonly property int rowGap: 4
        readonly property int footerHeight: 29
        readonly property int contentGap: 8
        readonly property int controlGap: 6
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        // Your name in the header, and the tiles' and the media's titles
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 13
        popupTitleFont.weight: Font.DemiBold
        property font headingFont
        headingFont.family: theme.popup.font.family
        headingFont.pixelSize: 17
        headingFont.weight: Font.DemiBold
        property font popupIconFont
        popupIconFont.family: theme.popup.iconFont.family
        popupIconFont.weight: theme.popup.iconFont.weight
        popupIconFont.variableAxes: theme.popup.iconFont.variableAxes
    }

    component PanelText: Text {
        textFormat: Text.PlainText
        color: center.settings.popupTextColor
        font: center.settings.popupFont
    }

    function tr(key: string): string {
        return ColorSchemes.translate("controlCenter." + key)
    }

    function tonal(base: color, tint: color, amount: real): color {
        return Qt.tint(Qt.rgba(base.r, base.g, base.b, 1), Qt.alpha(tint, amount))
    }

    component Glyph: Text {
        color: center.settings.popupTextColor
        font.family: center.settings.popupIconFont.family
        font.weight: center.settings.popupIconFont.weight
        font.variableAxes: center.settings.popupIconFont.variableAxes
        font.pixelSize: 16
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    component ToneButton: CenterButton {
        settings: center.settings
    }

    component TonalAction: ToneButton {
        id: action
        property color restingFill: center.tileIdleFill
        property color surface: hovered || down ? center.tileHoverFill : restingFill
        background: Rectangle {
            radius: action.down ? center.settings.actionPressedRadius : action.restRadius
            color: action.selected ? action.tone : action.surface
            border.width: action.visualFocus ? 1 : 0
            border.color: action.ink
        }
    }

    component HeaderAction: TonalAction {
        idleInk: center.theme.colors.accent
        surface: ColorSchemes.headerActionFill(center.theme, hovered || down)
        implicitWidth: 30
        implicitHeight: 30
        restRadius: 13
        glyphSize: 19
    }

    component QuickTile: Rectangle {
        id: tile
        required property bool paired
        required property bool rightSide

        required property string heading
        required property string glyph
        required property string detail
        property string accessibleHeading: heading
        property color tone: center.settings.accentColor
        property bool highlighted: false
        property bool drillDown: false
        property bool split: false
        property bool toggleable: false
        property bool available: true
        signal triggered(bool keyboardFocus)
        signal detailsRequested(bool keyboardFocus)

        readonly property bool filled: highlighted
        readonly property color ink: filled ? center.settings.textOnAccentColor
            : available ? center.settings.popupTextColor : center.settings.popupSecondaryTextColor

        Layout.fillWidth: true
        Layout.minimumWidth: 0
        implicitHeight: center.settings.tileHeight
        radius: !split && main.down ? center.settings.cardPressedRadius : center.settings.cardRadius
        topLeftRadius: rightSide ? center.settings.groupedRadius : radius
        bottomLeftRadius: topLeftRadius
        topRightRadius: paired && !rightSide ? center.settings.groupedRadius : radius
        bottomRightRadius: topRightRadius
        color: split ? "transparent" : filled ? (main.hovered ? center.tonal(tone, ink, 0.08) : tone)
            : main.enabled && main.hovered ? center.tileHoverFill
            : center.tileIdleFill
        Behavior on color { ColorAnimation { duration: 160 } }

        RowLayout {
            anchors.fill: parent
            spacing: 0

            Button {
                id: main
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 0
                enabled: tile.available
                leftPadding: 9
                rightPadding: 3
                topPadding: 0
                bottomPadding: 0
                Accessible.role: tile.toggleable ? Accessible.CheckBox : Accessible.Button
                Accessible.checkable: tile.toggleable
                Accessible.checked: tile.toggleable && tile.highlighted
                Accessible.name: `${tile.accessibleHeading}, ${tile.detail}`
                onClicked: tile.triggered(main.visualFocus)

                background: Rectangle {
                    radius: tile.split ? 0 : 14
                    topLeftRadius: tile.split ? tile.rightSide ? tile.topLeftRadius
                        : main.down ? center.settings.cardPressedRadius : tile.radius : radius
                    bottomLeftRadius: topLeftRadius
                    color: tile.split ? tile.face(main) : "transparent"
                    Behavior on color { ColorAnimation { duration: 160 } }
                    border.width: main.visualFocus ? 1 : 0
                    border.color: tile.ink
                }
                contentItem: RowLayout {
                    spacing: 6
                    Glyph {
                        Layout.preferredWidth: 28
                        text: tile.glyph
                        font.pixelSize: 26
                        color: tile.ink
                        Accessible.ignored: true
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 0
                        spacing: 2
                        PanelText {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: tile.heading
                            color: tile.ink
                            font: center.settings.popupTitleFont
                            fontSizeMode: Text.HorizontalFit
                            minimumPixelSize: 11
                            elide: Text.ElideRight
                        }
                        PanelText {
                            Layout.fillWidth: true
                            text: tile.detail
                            color: tile.filled ? tile.ink : center.settings.popupSecondaryTextColor
                            font.pixelSize: 11
                            Layout.minimumWidth: 0
                            elide: Text.ElideRight
                        }
                    }
                    Glyph {
                        visible: !tile.split && tile.drillDown && tile.available
                        text: center.settings.icons.chevron
                        color: tile.ink
                        font.pixelSize: 17
                        Accessible.ignored: true
                    }
                }
                HoverHandler {
                    enabled: main.enabled
                    cursorShape: Qt.PointingHandCursor
                }
            }
            Button {
                id: details
                visible: tile.split
                Layout.preferredWidth: 32
                Layout.fillHeight: true
                padding: 0
                rightPadding: main.rightPadding
                Accessible.name: ColorSchemes.translate("controlCenter.openOptions").arg(tile.accessibleHeading)
                onClicked: tile.detailsRequested(visualFocus)
                background: Rectangle {
                    topRightRadius: tile.paired && !tile.rightSide ? tile.topRightRadius
                        : details.down ? center.settings.cardPressedRadius : tile.radius
                    bottomRightRadius: topRightRadius
                    color: tile.face(details)
                    Behavior on color { ColorAnimation { duration: 160 } }
                    border.width: details.visualFocus ? 1 : 0
                    border.color: tile.ink
                }
                contentItem: Glyph {
                    text: center.settings.icons.chevron
                    color: tile.filled ? tile.ink : center.settings.popupTextColor
                    font.pixelSize: 17
                    horizontalAlignment: Text.AlignRight
                    verticalAlignment: Text.AlignVCenter
                    Accessible.ignored: true
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }

        function face(button: Button): color {
            if (filled)
                return center.activeFill(button.enabled && button.hovered, button.down)
            return button.enabled && (button.hovered || button.down) ? center.tileHoverFill : center.tileIdleFill
        }
    }

    component LevelControl: GridLayout {
        id: level

        required property string heading
        required property int value
        property string detail: ""
        property string muteGlyph: ""
        property string muteHint: ""
        property string selectorHint: ""
        property bool available: true
        property bool muted: false
        property bool wheelAdjustable: false
        property color tone: center.settings.accentColor
        signal levelMoved(int value)
        signal wheelAdjusted(real delta)
        signal muteClicked()
        signal selectorClicked(Item button)

        Layout.fillWidth: true
        columns: 3
        rowSpacing: 0
        columnSpacing: 7

        TonalAction {
            visible: level.muteGlyph !== ""
            Layout.column: 0
            Layout.row: 0
            Layout.rowSpan: 2
            Layout.preferredWidth: 32
            Layout.preferredHeight: 32
            restRadius: 12
            glyphSize: 22
            enabled: level.available
            glyph: level.muteGlyph
            hint: level.muteHint
            selected: level.muted
            tone: level.tone
            Accessible.checkable: true
            Accessible.checked: level.muted
            onClicked: level.muteClicked()

            AudioWheel {
                enabled: level.wheelAdjustable && level.available
                onAdjust: delta => level.wheelAdjusted(delta)
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.row: 0
            Layout.column: level.muteGlyph === "" ? 0 : 1
            Layout.columnSpan: level.muteGlyph === "" ? 2 : 1
            spacing: 8
            PanelText {
                text: level.heading
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
            PanelText {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: level.detail
                elide: Text.ElideRight
                color: center.settings.popupSecondaryTextColor
                font.pixelSize: 11
            }
            PanelText {
                text: level.available ? ColorSchemes.translate("format.percent").arg(Math.round(slider.value)) : "—"
                color: level.available && !level.muted ? center.settings.popupTextColor : center.settings.popupSecondaryTextColor
                font.pixelSize: 11
                font.weight: Font.DemiBold
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.row: 1
            Layout.column: level.muteGlyph === "" ? 0 : 1
            Layout.columnSpan: level.muteGlyph === "" ? 2 : 1
            spacing: 8

            Slider {
                id: slider
                Layout.fillWidth: true
                enabled: level.available
                value: Math.max(0, level.value)
                from: 0
                to: 100
                stepSize: 1
                implicitHeight: 19
                leftPadding: 2
                rightPadding: 2
                topPadding: 0
                bottomPadding: 0
                opacity: enabled ? 1 : 0.4
                wheelEnabled: false
                Accessible.name: level.heading
                onMoved: level.levelMoved(Math.round(value))

                background: Item {
                    id: track

                    x: slider.leftPadding
                    y: (slider.height - height) / 2
                    width: slider.availableWidth
                    height: 7
                    readonly property real split: slider.handle.x + slider.handle.width / 2 - x

                    Rectangle {
                        width: track.width
                        height: parent.height
                        radius: height / 2
                        color: center.tonal(center.settings.popupCardColor, center.settings.popupTextColor, 0.16)
                    }
                    Rectangle {
                        width: track.split
                        height: parent.height
                        radius: height / 2
                        color: level.muted ? center.settings.popupSecondaryTextColor : level.tone
                    }
                }

                handle: Rectangle {
                    x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
                    y: (slider.height - height) / 2
                    width: slider.pressed ? 14 : 10
                    height: width
                    radius: width / 2
                    color: level.muted ? center.settings.popupSecondaryTextColor : level.tone
                    border.width: slider.visualFocus ? 2 : 0
                    border.color: slider.visualFocus ? center.settings.popupTextColor : center.settings.popupCardColor
                    Behavior on x {
                        enabled: popup.visible && !slider.pressed
                        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                    }
                }
                AudioWheel {
                    enabled: level.wheelAdjustable && slider.enabled && !slider.pressed
                    onAdjust: delta => level.wheelAdjusted(delta)
                }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }

        }
        TonalAction {
            id: selector
            Layout.column: 2
            Layout.row: 0
            Layout.rowSpan: 2
            implicitWidth: 28
            implicitHeight: 30
            restRadius: 12
            glyphSize: 21
            visible: center.settings.sourceSelector && level.selectorHint !== ""
            glyph: center.settings.icons.sourceSelector
            hint: level.selectorHint
            onClicked: level.selectorClicked(selector)
        }
    }

    component DetailRow: Button {
        id: detailRow
        property bool showSwitch: false
        property bool footer: glyph === "\ue89e"
        readonly property bool filled: selected
        readonly property color ink: filled ? center.settings.textOnAccentColor : center.settings.popupTextColor
        readonly property color secondaryInk: filled ? ink : center.settings.popupSecondaryTextColor
        readonly property color iconInk: filled ? ink : center.settings.accentColor
        property string detail: ""
        property string glyph: ""
        property bool selected: false
        property string actionLabel: ""
        property bool externalAction: false
        property bool drillDown: false
        property Component accessory: null

        Layout.fillWidth: true
        implicitHeight: footer ? center.settings.footerHeight : detail ? center.settings.rowHeight : center.settings.compactRowHeight
        leftPadding: 11
        rightPadding: 11
        topPadding: 0
        bottomPadding: 0
        opacity: enabled ? 1 : 0.62
        Accessible.name: detail ? `${text}, ${detail}` : text

        background: Rectangle {
            radius: detailRow.footer ? 11 : center.settings.rowRadius
            color: detailRow.filled ? center.activeFill(detailRow.hovered, detailRow.down)
                : detailRow.hovered || detailRow.down ? center.tileHoverFill
                : detailRow.footer ? center.subtleFill : center.tileIdleFill
            border.width: detailRow.visualFocus ? 2 : 0
            border.color: detailRow.iconInk
        }
        contentItem: RowLayout {
            spacing: center.settings.contentGap
            Glyph {
                visible: detailRow.glyph !== "" && !detailRow.footer
                text: detailRow.glyph
                color: detailRow.iconInk
                font.pixelSize: detailRow.footer ? 16 : 21
                Accessible.ignored: true
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                spacing: 1
                PanelText {
                    Layout.fillWidth: true
                    text: detailRow.text
                    horizontalAlignment: Text.AlignLeft
                    color: detailRow.ink
                    font: detailRow.footer ? center.settings.popupSmallFont : center.settings.popupTitleFont
                    elide: Text.ElideRight
                }
                PanelText {
                    Layout.fillWidth: true
                    visible: detailRow.detail !== ""
                    text: detailRow.detail
                    color: detailRow.secondaryInk
                    font: center.settings.popupSmallFont
                    elide: Text.ElideRight
                }
            }
            Loader {
                active: detailRow.accessory !== null
                visible: active
                sourceComponent: detailRow.accessory
            }
            Loader {
                active: detailRow.showSwitch
                visible: active
                sourceComponent: PanelSwitch {
                    theme: center.theme
                    accentSurface: detailRow.filled
                    checkable: false
                    checked: detailRow.selected
                    focusPolicy: Qt.NoFocus
                    Accessible.ignored: true
                    onClicked: detailRow.click()
                }
            }
            Glyph {
                visible: detailRow.footer || detailRow.drillDown || detailRow.externalAction || (detailRow.selected && !detailRow.actionLabel && !detailRow.showSwitch)
                text: detailRow.drillDown ? "\ue5cc" : detailRow.externalAction || detailRow.footer ? "\ue89e" : "\ue5ca"
                color: detailRow.iconInk
                font.pixelSize: detailRow.footer ? 15 : 18
                Accessible.ignored: true
            }
            Rectangle {
                visible: detailRow.actionLabel !== ""
                implicitWidth: Math.max(112, label.implicitWidth + 20)
                Layout.maximumWidth: 138
                implicitHeight: 30
                radius: 12
                color: detailRow.selected ? center.tonal(center.settings.accentColor, detailRow.ink, 0.12)
                    : center.tonal(center.tileIdleFill, center.settings.accentColor, 0.14)
                Accessible.ignored: true
                PanelText {
                    id: label
                    anchors.centerIn: parent
                    width: parent.width - 12
                    horizontalAlignment: Text.AlignHCenter
                    text: detailRow.actionLabel
                    font: center.settings.popupSmallFont
                    elide: Text.ElideRight
                    color: (center.theme as Themes.FelidbarTheme)?.readableText(detailRow.ink, parent.color) ?? detailRow.ink
                    Accessible.ignored: true
                }
            }
        }
    }

    component BluetoothDevice: DetailRow {
        id: device

        required property string address
        required property string name
        required property string kind
        required property bool connected
        required property bool known
        required property int battery
        required property var profiles
        required property bool canConnect

        readonly property string statusText: BluetoothState.deviceStatus(address, connected, known, profiles)
        readonly property bool pending: center.bluetooth.pending === address
        readonly property string actionKey: BluetoothState.actionKey(connected, known, canConnect)
        text: name
        detail: known && !canConnect && !connected ? center.tr("windowsManaged") : statusText
        readonly property string charge: device.battery >= 0 && device.battery <= 100 ? ColorSchemes.translate("format.percent").arg(device.battery) : ""
        accessory: charge ? batteryIndicator : null
        Component {
            id: batteryIndicator
            RowLayout {
                spacing: 2
                Glyph {
                    text: center.batteryIcon(device.battery, false)
                    color: device.iconInk
                    Accessible.ignored: true
                }
                PanelText {
                    text: device.charge
                    font: center.settings.popupSmallFont
                    color: device.secondaryInk
                    Accessible.ignored: true
                }
            }
        }
        glyph: BluetoothState.deviceIcons[kind] ?? BluetoothState.deviceIcons.generic
        selected: connected
        enabled: center.bluetooth.radioOn && !pending && (!known || canConnect) && !BluetoothState.working
        actionLabel: known && !canConnect ? "" : ColorSchemes.translate("bluetooth." + actionKey)
        Accessible.name: (actionLabel ? `${actionLabel}: ` : "") + `${text}, ${detail}` + (charge ? `, ${charge}` : "")
        Accessible.description: known && !canConnect ? ColorSchemes.translate("bluetooth.connectionUnavailable") : ""
        onClicked: {
            if (!known)
                center.pairing.start(address, name, center)
            else
                BluetoothState.activateDevice(address, connected, known, canConnect)
        }
        onActiveFocusChanged: {
            if (activeFocus)
                popup.revealControl(device)
        }
    }

    component DetailPage: Loader {
        Layout.fillWidth: true
        visible: active
    }

    component PageNote: CenterNote {
        settings: center.settings
    }

    component PanelMenu: Menu {
        property int separators: 0
        popupType: Popup.Item
        width: Math.min(326, surface.width - 16)
        height: Math.min(12 + Math.max(0, count * 40 - 2 - separators * 28), Math.max(0, surface.height - 16))
        padding: 6
        spacing: 2
        topInset: 0
        leftInset: 0
        rightInset: 0
        bottomInset: 0
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        background: Rectangle {
            radius: center.settings.menuRadius
            color: center.settings.popupCardColor
            border.width: (center.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: center.theme.colors.cardBorder
        }
    }

    component MenuOption: MenuItem {
        id: option
        property bool current: false
        property string trailingGlyph: current ? "\ue668" : ""
        readonly property color ink: current ? center.settings.textOnAccentColor : center.settings.popupTextColor

        implicitHeight: center.settings.actionHeight
        height: implicitHeight
        leftPadding: 10
        rightPadding: 10
        topPadding: 0
        bottomPadding: 0
        Accessible.checked: current

        contentItem: RowLayout {
            spacing: 6
            PanelText {
                Layout.fillWidth: true
                text: option.text
                color: option.ink
                elide: Text.ElideRight
            }
            Glyph {
                visible: option.trailingGlyph !== ""
                text: option.trailingGlyph
                color: option.ink
                font.pixelSize: 13
            }
        }
        background: Rectangle {
            radius: center.settings.menuItemRadius
            color: option.current ? center.activeFill(option.highlighted, option.down)
                : option.highlighted ? center.tileHoverFill : "transparent"
            border.width: option.visualFocus ? 1 : 0
            border.color: option.ink
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    component PowerChoice: Button {
        id: choice

        required property string heading
        required property var options
        required property string selectedId
        property string placeholder: ColorSchemes.translate("common.unavailable")
        signal selected(string id)

        Layout.fillWidth: true
        implicitHeight: center.settings.rowHeight
        leftPadding: 12
        rightPadding: 10
        topPadding: 0
        bottomPadding: 0
        enabled: !center.powerBusy && options.length > 0
        readonly property string selection: options.find(option => option.id === selectedId)?.name ?? placeholder
        Accessible.name: `${heading}, ${selection}`
        onClicked: {
            Qt.callLater(() => { if (popup.visible && choice.visible) center.toggleMenu(choiceMenu, choice) })
        }
        onActiveFocusChanged: {
            if (activeFocus)
                popup.revealControl(choice)
        }

        background: Rectangle {
            radius: center.settings.rowRadius
            color: !choice.enabled ? center.subtleFill : choice.hovered || choice.down ? center.tileHoverFill : center.tileIdleFill
            border.width: choice.visualFocus ? 1 : 0
            border.color: center.settings.accentColor
        }
        contentItem: RowLayout {
            spacing: 8
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                PanelText {
                    Layout.fillWidth: true
                    text: choice.heading
                    color: center.settings.popupSecondaryTextColor
                    font: center.settings.popupSmallFont
                    elide: Text.ElideRight
                }
                PanelText {
                    Layout.fillWidth: true
                    text: choice.selection
                    font: center.settings.popupTitleFont
                    elide: Text.ElideRight
                }
            }
            Glyph {
                visible: choice.enabled
                text: "\ue5cf"
                font.pixelSize: 12
            }
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    component MonitorControls: ColumnLayout {
        id: controls

        property string selectedMonitor: ""
        readonly property var snapshot: Displays.DisplaysState.state
        readonly property var target: DisplayLogic.find(snapshot, selectedMonitor)
            ?? DisplayLogic.mainMonitor(snapshot) ?? center.monitors[0] ?? null
        readonly property var mode: target?.display ?? null
        readonly property var features: DisplayLogic.controlsFor(target)
        readonly property var resolutions: DisplayLogic.modeTable(mode, ColorSchemes.translate)
        readonly property var currentMode: resolutions.find(entry => entry.width === mode?.width && entry.height === mode?.height)
        readonly property var rates: currentMode?.rates ?? []
        readonly property bool multiple: center.monitors.length > 1
        spacing: 6
        enabled: Displays.DisplaysState.canChange

        function changeMode(entry: var, rate: int) {
            if (!entry || !mode || !entry.rates.includes(rate) || (entry === currentMode && rate === mode.rate))
                return
            Displays.DisplaysState.setMode(target.id, entry.width, entry.height, rate,
                DisplayLogic.modeLabel(entry.width, entry.height, rate, entry.rates, ColorSchemes.translate))
        }

        PowerChoice {
            heading: controls.target ? DisplayLogic.subtitle(controls.snapshot, controls.target, ColorSchemes.translate)
                                     : center.tr("chooseMonitor")
            options: center.monitors.map(m => ({ id: m.id, name: DisplayLogic.displayName(controls.snapshot, m) }))
            selectedId: controls.target?.id ?? ""
            enabled: controls.multiple
            onSelected: id => controls.selectedMonitor = id
        }
        PowerChoice {
            visible: controls.multiple
            heading: ColorSchemes.translate("displays.layout")
            options: DisplayLogic.tiles(controls.snapshot, ColorSchemes.translate).map(t => ({ id: t.value, name: t.label }))
            selectedId: DisplayLogic.current(controls.snapshot)
            placeholder: ColorSchemes.translate("displays.custom")
            enabled: options.length > 0
            onSelected: id => {
                if (id !== selectedId && options.some(option => option.id === id))
                    Displays.DisplaysState.apply(id)
            }
        }
        ToneButton {
            Layout.fillWidth: true
            visible: center.monitors.length >= 3
            text: ColorSchemes.translate("displays.use").arg(controls.target?.name ?? "")
            selected: controls.target?.active ?? false
            enabled: !selected || DisplayLogic.activeMonitors(controls.snapshot).length > 1
            Accessible.role: Accessible.CheckBox
            Accessible.checked: selected
            onClicked: Displays.DisplaysState.apply(DisplayLogic.customLayout(controls.snapshot, controls.target.id, !selected))
        }
        PowerChoice {
            visible: controls.features.settings
            heading: ColorSchemes.translate("displays.refreshRate")
            options: controls.rates.map(rate => ({ id: String(rate), name: DisplayLogic.rateLabel(rate, controls.rates) }))
            selectedId: String(controls.mode?.rate ?? "")
            placeholder: center.tr("displayHertz").arg(controls.mode?.hz ?? "")
            enabled: options.length > 1
            onSelected: id => controls.changeMode(controls.currentMode, Number(id))
        }
        PowerChoice {
            visible: controls.features.settings
            heading: ColorSchemes.translate("displays.resolution")
            options: controls.resolutions.map(entry => ({ id: entry.value, name: entry.label }))
            selectedId: controls.currentMode?.value ?? ""
            placeholder: controls.mode ? DisplayLogic.resolutionLabel(controls.mode.width, controls.mode.height) : ""
            enabled: options.length > 1
            onSelected: id => {
                const entry = controls.resolutions.find(item => item.value === id)
                if (entry && controls.mode)
                    controls.changeMode(entry, DisplayLogic.rateFor(entry, controls.mode.rate))
            }
        }
        PowerChoice {
            visible: controls.features.settings
            heading: ColorSchemes.translate("displays.orientation")
            options: DisplayLogic.orientations(ColorSchemes.translate).map(o => ({ id: String(o.value), name: o.label }))
            selectedId: String(controls.mode?.rotation ?? 0)
            enabled: controls.features.settings
            onSelected: id => {
                const orientation = options.find(option => option.id === id)
                if (orientation && id !== selectedId)
                    Displays.DisplaysState.setRotation(controls.target.id, Number(id), orientation.name)
            }
        }
        Repeater {
            model: center.screenBrightness?.displays ?? null
            delegate: ColumnLayout {
                id: levels
                required property int monitor
                required property int brightness
                required property int contrast
                readonly property var supported: DisplayLogic.levelControls(controls.target ?? {}, monitor, brightness, contrast)
                visible: supported.brightness || supported.contrast
                Layout.fillWidth: true
                Layout.leftMargin: 10
                Layout.rightMargin: 10
                Layout.topMargin: 4
                spacing: 4
                LevelControl {
                    visible: levels.supported.brightness
                    heading: center.tr("brightness")
                    tone: center.theme.colors.warning
                    value: levels.brightness
                    onLevelMoved: value => center.screenBrightness?.setDisplayBrightness(levels.monitor, value)
                }
                LevelControl {
                    visible: levels.supported.contrast
                    heading: ColorSchemes.translate("displays.contrast")
                    value: levels.contrast
                    onLevelMoved: value => center.screenBrightness?.setDisplayContrast(levels.monitor, value)
                }
            }
        }
        ToneButton {
            Layout.fillWidth: true
            visible: controls.features.hdr
            text: ColorSchemes.translate("displays.hdrOn").arg(controls.target?.name ?? "")
            selected: controls.mode?.hdrOn ?? false
            Accessible.role: Accessible.CheckBox
            Accessible.checked: selected
            onClicked: Displays.DisplaysState.setHdr(controls.target.id, !selected, controls.target.name)
        }
        ToneButton {
            Layout.fillWidth: true
            visible: controls.features.makeMain
            text: ColorSchemes.translate("displays.makeMain")
            onClicked: Displays.DisplaysState.makeMain(controls.target.id, controls.target.name)
        }
    }

    required property BarBase bar
    LogitechMonitor { id: logitech }

    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: center.theme
    }
    property string wifiPasswordSsid: ""
    // Bring low-contrast tile surfaces forward while preserving palettes that already separate them.
    readonly property bool liftTileSurfaces: ((theme as Themes.FelidbarTheme)?.contrastRatio(settings.popupCardColor, surface.color) ?? 1.2) < 1.2
    readonly property color tileIdleFill: liftTileSurfaces
        ? tonal(settings.popupCardColor, settings.popupTextColor, 0.08) : settings.popupCardColor
    readonly property color tileHoverFill: liftTileSurfaces
        ? tonal(settings.controlHoverColor, settings.popupTextColor, 0.12) : settings.controlHoverColor
    readonly property color subtleFill: tonal(settings.popupCardColor, settings.popupColor, 0.48)
    readonly property color switchRowFill: tonal(settings.popupCardColor, settings.accentColor, 0.09)
    function activeFill(hovered: bool, down: bool): color {
        const fill = settings.accentColor
        if (!hovered && !down)
            return fill
        const mixed = tonal(fill, settings.textOnAccentColor, down ? 0.12 : 0.06)
        return ((theme as Themes.FelidbarTheme)?.contrastRatio(settings.textOnAccentColor, mixed) ?? 0) >= 4.5 ? mixed : fill
    }

    readonly property string activePlanId: PowerPlans.activeId
    readonly property string planPlaceholder: tr(PowerPlans.loading ? "loading" : "noPlanAvailable")
    readonly property bool powerBusy: PowerPlans.loading || PowerModes.loading
    // The plan the power modes were read for; they belong to the active plan
    property string modesPlanId: ""
    property bool refreshModesPending: false
    property double plansRequestedAt: 0
    property int brightnessMonitor: 0
    property var brightnessTargets: []
    readonly property var brightnessTarget: brightnessTargets.find(item => item.monitor === brightnessMonitor)
        ?? brightnessTargets[0] ?? null
    readonly property var monitors: DisplayLogic.monitorsOf(Displays.DisplaysState.state)
    readonly property var displayMonitors: monitors.filter(monitor => monitor.active && monitor.display)
    readonly property string mainRate: {
        const mode = DisplayLogic.mainMonitor(Displays.DisplaysState.state)?.display
        if (!mode)
            return windowsDetail
        const current = mode.modes.find(entry => entry.width === mode.width && entry.height === mode.height)
        return DisplayLogic.rateLabel(mode.rate, current?.rates)
    }
    readonly property var projectionModes: [
        { id: "pc", label: tr("projectPc") }, { id: "clone", label: tr("projectClone") },
        { id: "extend", label: tr("projectExtend") }, { id: "second", label: tr("projectSecond") }
    ]
    readonly property var focusModes: [
        { id: "disabled", label: ColorSchemes.translate("common.disabled") },
        { id: "priority", label: tr("priorityOnly") }, { id: "alarms", label: tr("alarmsOnly") }
    ]
    readonly property string focusLabel: focusModes.find(mode => mode.id === dnd?.status)?.label
        ?? ColorSchemes.translate("common.unavailable")
    readonly property string windowsDetail: tr("openInWindows")
    readonly property string unavailableDetail: ColorSchemes.translate("common.unavailable")
    readonly property var hotspotState: quickTiles.state?.hotspot ?? null
    readonly property bool hotspotOn: hotspotState?.state === "On"
    readonly property bool hotspotReady: hotspotOn || hotspotState?.state === "Off"
    readonly property string hotspotDetail: hotspotReady ? powerState(hotspotOn)
        : !hotspotState || hotspotState.state === "InTransition" ? tr("checking")
        : hotspotState.reason === "noConnection" ? tr("hotspotNeedsConnection")
        : hotspotState.reason === "serviceInactive" ? tr("hotspotServiceInactive") : unavailableDetail
    readonly property var vpnState: quickTiles.state?.vpn ?? null
    readonly property var vpnProfiles: vpnState?.profiles ?? []
    readonly property int vpnConnectedCount: vpnProfiles.filter(profile => profile.status === "Connected").length
    readonly property string vpnDetail: vpnConnectedCount > 0 ? tr("vpnConnected").arg(vpnConnectedCount)
        : vpnProfiles.length > 0 ? tr("vpnConfigured").arg(vpnProfiles.length)
        : !vpnState ? tr("checking") : vpnState.partial ? unavailableDetail : tr("vpnNone")
    readonly property bool ethernetLinked: network.primary.kind === "ethernet"
    readonly property bool wifiLinked: network.primary.kind === "wifi"
    readonly property string networkName: ethernetLinked ? tr("ethernet")
        : network.primary.ssid || network.primary.name || network.primary.adapter
            || (wifiLinked ? tr("wiFi") : ColorSchemes.translate("common.connected"))
    readonly property var cards: ({
        network: { title: tr("network"), glyph: ethernetLinked ? settings.icons.ethernet : settings.icons.wifi,
            detail: network.primary.kind === "none" ? tr("disconnected")
                : network.primary.connectivity === "internet" ? networkName : tr("noInternet"),
            active: network.primary.connectivity === "internet", drillDown: true,
            action: keyboardFocus => popup.openPage("network", keyboardFocus) },
        wifi: { title: tr("wiFi"), glyph: settings.icons.wifi,
            detail: wifiLinked ? networkName
                : !wifi.available ? (wifi.scanning ? tr("checking") : unavailableDetail)
                : !wifi.enabled ? powerState(false) : wifi.scanning ? tr("wifiScanning") : tr("wifiOn"),
            active: wifi.available && wifi.enabled, split: true, toggle: true,
            enabled: wifi.available && !wifi.connecting,
            action: () => wifi.setEnabled(!wifi.enabled) },
        bluetooth: { title: ColorSchemes.translate("common.bluetooth"), glyph: settings.icons.bluetooth,
            detail: bluetooth?.radioOn ? bluetooth.connected[0] || powerState(true)
                : quickTiles.state?.bluetoothPresent === false ? unavailableDetail
                : quickTiles.state?.bluetoothPresent === true ? powerState(false) : tr("checking"),
            active: bluetooth?.radioOn ?? false, split: true, toggle: true,
            enabled: !!bluetooth && (bluetooth.radioOn || quickTiles.state?.bluetoothPresent === true) && !BluetoothState.working,
            action: () => bluetooth.setRadio(!bluetooth.radioOn) },
        energy: { title: ColorSchemes.translate("common.power"), glyph: "\uea0b",
            detail: PowerPlans.plans.find(plan => plan.id === activePlanId)?.name ?? planPlaceholder,
            action: keyboardFocus => popup.openPage("energy", keyboardFocus) },
        focus: { title: tr("focus"), glyph: "\ue39e", detail: focusLabel, active: dnd?.active ?? false,
            split: true, toggle: true, enabled: !!dnd?.available,
            action: () => dnd.toggle(CardPreferences.lastFocusMode) },
        nightLight: { title: tr("nightLight"), glyph: "\uf03d",
            detail: nightLight.toggling ? tr("changing") : !nightLight.state ? tr("checking")
                : !nightLight.state.available ? ColorSchemes.translate("common.unavailable")
                : ColorSchemes.translate(nightLight.state.enabled ? "common.enabledFeminine" : "common.disabledFeminine"),
            active: nightLight.state?.enabled ?? false, toggle: true,
            enabled: (nightLight.state?.available ?? false) && !nightLight.toggling,
            action: () => nightLight.request(true) },
        capture: { title: tr("screenshot"), glyph: "\ue3c2", detail: tr("screenSnip"),
            action: () => { popup.hide(); Qt.callLater(() => Qt.openUrlExternally("ms-screenclip:")) } },
        darkMode: { title: tr("darkMode"), glyph: "\ue51c",
            detail: ColorSchemes.translate(windowsTheme?.dark ? "common.enabled" : "common.disabled"),
            active: windowsTheme?.dark ?? false, toggle: true, action: () => windowsTheme?.toggle() },
        refreshRate: { title: ColorSchemes.translate("displays.monitors"),
            glyph: "\ue30a", drillDown: true, detail: mainRate,
            action: keyboardFocus => popup.openPage("refreshRate", keyboardFocus) },
        onScreenKeyboard: { title: tr("onScreenKeyboard"), glyph: "\ue312",
            detail: osk.changing ? tr("changing") : osk.ready ? powerState(osk.status === "On")
                : osk.status ? unavailableDetail : tr("checking"),
            active: osk.status === "On", toggle: true, enabled: osk.ready && !osk.changing,
            action: () => osk.request(true) },
        audio: { title: tr("audioLevels") },
        media: { title: tr("mediaCard") }
    })
    readonly property var visibleCards: CardPreferences.cards.filter(card => card.shown
        && (card.id !== "media" || player.available))
    readonly property var quickCards: visibleCards.filter(card => !CardPreferences.panels.includes(card.id))
    readonly property var panelCards: visibleCards.filter(card => CardPreferences.panels.includes(card.id))
    readonly property bool wantsDisplayTiles: visibleCards.some(card => card.id === "refreshRate")
    readonly property bool wantsAudio: panelCards.some(card => card.id === "audio")
    readonly property bool brightnessEnabled: wantsAudio && settings.showBrightness

    function powerState(on: bool): string {
        return ColorSchemes.translate(on ? "common.powerOn" : "common.powerOff")
    }

    function tileFeedback(operation: var): string {
        if (!operation)
            return ""
        const message = tr(operation.error || "tileStateConfirmed")
        return operation.code ? `${message} (${operation.code})` : message
    }

    function openWindowsPage(page: string) {
        popup.nativeLaunchFailed = !Qt.openUrlExternally("ms-settings:" + page)
        if (!popup.nativeLaunchFailed)
            popup.close()
    }

    function syncBrightnessTargets() {
        const supported = []
        for (let i = 0; i < brightnessDisplays.count; ++i) {
            const item = brightnessDisplays.objectAt(i) as BrightnessDisplay
            if (item?.supported)
                supported.push(item)
        }
        brightnessTargets = supported
    }

    function showDisplayConfirmation() {
        const pending = Displays.DisplaysState.pending
        const mainScreen = center.Screen.virtualX === 0 && center.Screen.virtualY === 0
        if (!pending || pending.deadline === Displays.DisplaysState.shownDeadline
                || !mainScreen || !center.Window.window?.visible)
            return
        Displays.DisplaysState.shownDeadline = pending.deadline
        contentLoader.active = true
        popup.openPage(pending.id === "projection" ? "projection" : "refreshRate", false)
        if (popup.visible)
            return
        placePopup()
        popup.open()
    }
    readonly property bool modesReady: PowerModes.supported && modesPlanId === activePlanId
    readonly property var localizedModes: {
        const labels = { efficiency: ColorSchemes.translate("controlCenter.bestPowerEfficiency"), balanced: ColorSchemes.translate("controlCenter.balanced"), performance: ColorSchemes.translate("controlCenter.bestPerformance") }
        return Array.from(PowerModes.modes, mode => ({ id: mode.id, name: labels[mode.id] ?? mode.name }))
    }

    function refreshPlansForView() {
        const age = Date.now() - plansRequestedAt
        if (PowerPlans.loading || (age >= 0 && age < 3000 && activePlanId && !PowerPlans.error))
            return
        plansRequestedAt = Date.now()
        PowerPlans.refresh()
    }

    function syncPowerModes() {
        if (!popup.showEnergy || powerBusy || (!refreshModesPending && modesPlanId === activePlanId))
            return
        refreshModesPending = false
        modesPlanId = activePlanId
        PowerModes.refresh()
    }

    function batteryIcon(percent: int, charging: bool): string {
        const level = Math.round(Math.max(0, Math.min(100, percent)) / 10)
        return charging
            ? ["\uf0a2", "\uf0a2", "\uf0a2", "\uf0a3", "\uf0a3", "\uf0a4",
                "\uf0a5", "\uf0a5", "\uf0a6", "\uf0a7", "\ue1a3"][level]
            : ["\uebdc", "\uebdc", "\uf09c", "\uf09d", "\uf09d", "\uf09e",
                "\uf09f", "\uf09f", "\uf0a0", "\uf0a1", "\ue1a5"][level]
    }

    function uptimeText(seconds: int): string {
        const days = Math.floor(seconds / 86400)
        const hours = Math.floor(seconds % 86400 / 3600)
        const minutes = Math.floor(seconds % 3600 / 60)
        if (days > 0)
            return ColorSchemes.translate("controlCenter.uptimeDH").arg(days).arg(hours)
        return hours > 0 ? ColorSchemes.translate("controlCenter.uptimeHM").arg(hours).arg(minutes) : ColorSchemes.translate("controlCenter.uptimeM").arg(minutes)
    }

    function openUrl(url: string) {
        popup.close()
        Qt.openUrlExternally(url)
    }

    function toggleMenu(source: Component, button: Item) {
        if (menuHost.sourceComponent === source && menuHost.item?.visible) {
            menuHost.item.close()
            return
        }
        popup.closeMenus()
        menuHost.sourceComponent = source
        const menu = menuHost.item
        if (!menu)
            return
        if (source === choiceMenu)
            menu.owner = button
        const point = button.mapToItem(surface, 0, 0)
        const x = Math.max(8, Math.min(point.x + button.width - menu.width, surface.width - menu.width - 8))
        const below = point.y + button.height + 4
        const above = point.y - menu.height - 4
        const limit = Math.max(8, surface.height - menu.height - 8)
        const y = below <= limit ? below : above >= 8 ? above : limit
        menu.popup(surface, x, y)
    }

    function placePopup() {
        if (popup.manuallyPositioned)
            return
        const start = mapToGlobal(0, 0)
        let px = start.x + (width - popup.width) / 2
        const screen = center.Screen
        px = Math.max(screen.virtualX + 8, Math.min(px, screen.virtualX + screen.width - popup.width - 8))
        popup.x = Math.round(px)
        popup.y = Math.round(popup.topBound)
    }

    function togglePopup() {
        popup.hoverPreview?.dismissForClick(popup)
        if (popup.visible) {
            popup.close()
            return
        }
        contentLoader.active = true
        session.refresh()
        placePopup()
        popup.open()
    }

    implicitWidth: Math.max(34, label.implicitWidth)
    implicitHeight: label.height
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: ColorSchemes.translate("controlCenter.controlCenter")
    Accessible.expanded: popup.visible
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onEnterPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    onActivePlanIdChanged: Qt.callLater(syncPowerModes)
    onPowerBusyChanged: Qt.callLater(syncPowerModes)
    onWantsDisplayTilesChanged: {
        if (wantsDisplayTiles && popup.visible)
            Displays.DisplaysState.refreshForView()
    }

    // The popup is a window of its own, so it goes when the widget does
    Component.onDestruction: {
        if (pairing?.owner === center)
            pairing.cancel()
        if (bluetooth)
            BluetoothState.watch?.(center, false)
        popup.hide()
    }
    Component.onCompleted: Qt.callLater(showDisplayConfirmation)

    NetworkConnections {
        id: network
        // Connection changes are event driven. Only the tooltip displays signal strength.
        signalInterval: center.wifiLinked && centerTip.visible ? 1000 : 60000
    }
    WifiNetworks {
        id: wifi
        // Keep the same WLAN session when returning from a network subpage.
        watching: popup.visible && (["network", "wifi", "vpn", "hotspot"].includes(popup.page)
            || (popup.mainPage && center.quickCards.some(card => card.id === "wifi")))

        // YASB starts a scan when watching begins. Reuse it only within this live session.
        property double scanStartedAt: 0
        onScanningChanged: if (scanning) scanStartedAt = Date.now()

        function scanForView() {
            if (!watching || !enabled || scanning || connecting)
                return
            const age = Date.now() - scanStartedAt
            if (!available || error !== "" || age < 0 || age >= 3000)
                scan()
        }
    }

    function openWindowsNetworks() {
        const wifiAvailable = wifi.available
        popup.close()
        if (!wifiAvailable) {
            Qt.openUrlExternally("ms-settings:network-status")
        } else if (!Qt.openUrlExternally("ms-availablenetworks:")) {
            Qt.openUrlExternally("ms-settings:network-wifi")
        }
    }

    function mediaTime(seconds: real): string {
        const whole = Math.max(0, Math.floor(seconds))
        return `${Math.floor(whole / 60)}:${String(whole % 60).padStart(2, "0")}`
    }
    readonly property bool needsBluetooth: popup.showBluetooth || centerTip.visible
        || quickCards.some(card => card.id === "bluetooth")
    readonly property BluetoothMonitor bluetooth: needsBluetooth ? BluetoothState.monitor : null
    readonly property BluetoothPairing pairing: needsBluetooth ? BluetoothState.pairing : null
    Loader {
        id: focusService
        active: center.quickCards.some(card => card.id === "focus") || popup.page === "focus"
        sourceComponent: DoNotDisturb {
            Component.onCompleted: CardPreferences.rememberFocus(status)
            onStatusChanged: CardPreferences.rememberFocus(status)
        }
    }
    readonly property DoNotDisturb dnd: focusService.item as DoNotDisturb
    Loader {
        id: inputService
        active: center.wantsAudio
        sourceComponent: AudioInput {}
    }
    readonly property AudioInput microphone: inputService.item as AudioInput
    readonly property AudioOutput speakers: wantsAudio ? SharedOutput : null
    AudioWheelLevel {
        id: speakerWheel
        actual: center.speakers?.volume ?? 0
        deviceName: center.speakers?.deviceName ?? ""
        onCommit: value => center.speakers?.setVolume(value)
    }
    AudioWheelLevel {
        id: micWheel
        actual: center.microphone?.volume ?? 0
        deviceName: center.microphone?.deviceName ?? ""
        onCommit: value => center.microphone?.setVolume(value)
    }
    // The first DisplayBrightness starts Windows monitor detection for the whole process.
    // Defer it until a page needs levels, then reuse its model across openings.
    Loader {
        id: levelService
        active: false
        // All operations target an explicit monitor, independent of the bar window.
        sourceComponent: DisplayBrightness { pollInterval: 0 }
    }
    readonly property DisplayBrightness screenBrightness: levelService.item as DisplayBrightness
    Timer {
        id: levelPoll
        interval: 60000
        repeat: true
        running: popup.monitorPage || popup.wantsBrightness
        onTriggered: if (!Displays.DisplaysState.pending) center.refreshMonitorLevels(false)
    }
    property double levelsRequestedAt: 0
    function refreshMonitorLevels(force: bool) {
        if (!levelService.active) {
            levelService.active = true
            // The native service takes its first sample asynchronously on startup.
            levelsRequestedAt = Date.now()
            return
        }
        const now = Date.now()
        const age = now - levelsRequestedAt
        if (screenBrightness && (force || age < 0 || age >= (popup.monitorPage ? 3000 : levelPoll.interval))) {
            levelsRequestedAt = now
            screenBrightness.refresh()
        }
    }
    component BrightnessDisplay: QtObject {
        required property int monitor
        required property string name
        required property int brightness
        readonly property var display: {
            const matches = center.monitors.filter(item => item.active && item.hmonitor === monitor)
            return matches.length === 1 ? matches[0] : matches.find(item => item.name === name)
        }
        readonly property bool supported: !!display && DisplayLogic.levelControls(display, monitor, brightness, -1).brightness
        onSupportedChanged: Qt.callLater(center.syncBrightnessTargets)
    }
    Instantiator {
        id: brightnessDisplays
        model: center.brightnessEnabled ? center.screenBrightness?.displays ?? null : null
        delegate: BrightnessDisplay {}
        onObjectAdded: Qt.callLater(center.syncBrightnessTargets)
        onObjectRemoved: Qt.callLater(center.syncBrightnessTargets)
    }
    Connections {
        target: Displays.DisplaysState
        function onStateChanged() {
            center.levelsRequestedAt = 0
            if (popup.monitorPage && !Displays.DisplaysState.pending)
                center.refreshMonitorLevels(false)
        }
        function onPendingChanged() { Qt.callLater(center.showDisplayConfirmation) }
    }
    readonly property NowPlaying player: (bar as Layouts.TopBarServices)?.mediaPlayer ?? localPlayer.createObject(center)
    Component {
        id: localPlayer
        NowPlaying {}
    }
    Loader {
        id: batteryService
        active: popup.visible
        sourceComponent: BatteryMonitor {}
    }
    readonly property BatteryMonitor battery: batteryService.item as BatteryMonitor
    readonly property bool hasBattery: battery?.available ?? false
    PowerSession { id: session }
    User { id: userProfile }
    Loader {
        id: themeService
        active: center.quickCards.some(card => card.id === "darkMode")
        sourceComponent: WindowsTheme {}
    }
    readonly property WindowsTheme windowsTheme: themeService.item as WindowsTheme
    readonly property var quickTileCommand: [
        (Environment.value("SystemRoot") || "C:\\Windows") + "\\System32\\WindowsPowerShell\\v1.0\\powershell.exe",
        "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass",
        "-File", FileStore.resolve(Qt.resolvedUrl("QuickTiles.ps1").toString()), "-Group"
    ]
    QuickTileService {
        id: quickTiles
        baseCommand: center.quickTileCommand
        readArguments: {
            if (!popup.visible || popup.closing)
                return []
            if (popup.page === "network")
                return ["Connectivity", "-Features", "hotspot,vpn"]
            if (popup.page === "hotspot" || popup.page === "vpn")
                return ["Connectivity", "-Features", popup.page]
            return popup.mainPage && !center.bluetooth?.radioOn && center.quickCards.some(card => card.id === "bluetooth")
                ? ["Connectivity", "-Features", "bluetoothPresent"] : []
        }
    }

    Process {
        id: osk
        property string status: ""
        property bool changing: false
        property bool queued: false
        readonly property bool ready: status === "On" || status === "Off"
        format: "json"
        timeout: 7000
        function request(toggle: bool) {
            if (running) {
                if (toggle && !changing)
                    queued = true
                return
            }
            changing = toggle
            command = [...center.quickTileCommand, "Keyboard", ...(toggle ? ["-Action", "Toggle"] : [])]
            run()
        }
        function finish(value: string) {
            status = value
            changing = false
            if (queued) {
                queued = false
                Qt.callLater(() => request(true))
            }
        }
        onFinished: finish(data?.state ?? "Unavailable")
        onFailed: finish("Unavailable")
    }
    Timer {
        interval: 3000
        repeat: true
        triggeredOnStart: true
        running: popup.visible && !popup.closing && popup.mainPage
            && center.quickCards.some(card => card.id === "onScreenKeyboard")
        onTriggered: osk.request(false)
    }

    NightLightService { id: nightLight }
    Timer {
        interval: 4500
        repeat: true
        running: popup.visible && popup.mainPage && center.quickCards.some(card => card.id === "nightLight")
        triggeredOnStart: true
        onTriggered: nightLight.request(false)
    }

    Hotkey {
        keys: center.settings.hotkey
        onActivated: center.togglePopup()
    }

    // YASB registers global shortcuts only under a loaded widget.
    Hotkey {
        keys: ColorSchemes.shortcutCapture ? "" : ColorSchemes.savedShortcuts.showKeys
        screen: "cursor"
        onActivated: ShowKeys.toggle(center.bar)
    }

    Connections {
        target: center.Window.window
        function onVisibleChanged() {
            if (!center.Window.window?.visible)
                popup.hide()
            else
                Qt.callLater(center.showDisplayConfirmation)
        }
        function onXChanged() { if (popup.visible) center.placePopup() }
        function onYChanged() { if (popup.visible) center.placePopup() }
        function onHeightChanged() { if (popup.visible) center.placePopup() }
    }

    Connections {
        target: popup
        function onHeightChanged() { if (popup.visible) center.placePopup() }
    }

    Rectangle {
        readonly property int sideInset: center.bar.pillFormat === true ? 6 : 4
        readonly property real outerRadius: center.bar.pillFormat === true ? radius
            : Math.min(radius, Math.max(0, center.bar.radius - sideInset))

        anchors.centerIn: parent
        width: parent.width
        height: Math.max(0, parent.height - 2 * sideInset)
        radius: Math.min(width, height) / 2
        topLeftRadius: outerRadius
        bottomLeftRadius: outerRadius
        color: triggerHover.hovered || popup.visible ? center.theme.colors.accent
            : Qt.alpha(center.theme.colors.accent, 0.18)
        Behavior on color { ColorAnimation { duration: 125 } }
    }

    Text {
        id: label

        readonly property bool drawCat: center.settings.icon === "\udb80\udd1b"
            && !Qt.fontFamilies().includes(center.settings.iconFont.family)

        anchors.centerIn: parent
        height: drawCat ? center.settings.iconSize : implicitHeight
        text: drawCat ? "" : center.settings.icon
        textFormat: Text.PlainText
        color: triggerHover.hovered || popup.visible ? center.theme.colors.textOnAccent : center.settings.textColor
        font.family: center.settings.iconFont.family
        font.weight: center.settings.iconFont.weight
        font.variableAxes: center.settings.iconFont.variableAxes
        font.pixelSize: center.settings.iconSize
    }

    Loader {
        anchors.centerIn: parent
        active: label.drawCat
        sourceComponent: Shape {
            width: 20
            height: 20
            scale: center.settings.iconSize / 20
            ShapePath {
                strokeWidth: -1
                fillColor: label.color
                fillRule: ShapePath.OddEvenFill
                PathSvg {
                    path: "M3 4 Q3 3 4 3.6 L8 6 Q10 5.5 12 6 L16 3.6 Q17 3 17 4 L16.5 9"
                        + " Q19 16 10 16 Q1 16 3.5 9 Z"
                        + " M6 9 h1.6 v2 H6 Z M12.4 9 H14 v2 h-1.6 Z M8.5 11.5 h3 L10 13 Z"
                }
            }
        }
    }

    MouseArea {
        id: centerButton

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: center.togglePopup()
    }

    HoverHandler { id: triggerHover }

    BarInfoToolTip {
        id: centerTip

        readonly property bool watchBattery: visible && !!center.bluetooth?.connected.length
        readonly property string networkStatus: {
            const connection = network.primary
            if (connection.kind === "none")
                return center.tr("disconnected")
            const status = connection.connectivity !== "internet" ? center.tr("noInternet")
                : connection.kind === "wifi" && connection.signal >= 0
                    ? ColorSchemes.translate("format.percent").arg(connection.signal)
                    : ColorSchemes.translate("common.connected")
            return ColorSchemes.translate("format.dotSeparated").arg(center.networkName).arg(status)
        }

        bar: center.bar
        anchorItem: label
        hoverRequested: triggerHover.hovered && !centerButton.pressed && !popup.visible
        text: ColorSchemes.translate("controlCenter.controlCenter")
        onWatchBatteryChanged: BluetoothState.watch(centerTip, watchBattery)
        Component.onDestruction: if (watchBattery) BluetoothState.watch(centerTip, false)

        extraContent: ColumnLayout {
            spacing: 4

            BarInfoBadge {
                theme: center.theme
                glyph: network.primary.kind === "ethernet" ? center.settings.icons.ethernet : center.settings.icons.wifi
                tone: network.primary.connectivity === "internet" ? center.settings.accentColor : center.theme.colors.warning
                text: centerTip.networkStatus
            }

            BarInfoBadge {
                theme: center.theme
                visible: centerTip.watchBattery
                glyph: center.settings.icons.bluetooth
                text: {
                    const device = batteryRows.count > 0 ? batteryRows.itemAt(0) : null
                    const name = device?.connected ? device.name : center.bluetooth?.connected[0] ?? ""
                    if (!device?.connected || device.battery < 0)
                        return name
                    return ColorSchemes.translate("format.dotSeparated").arg(name)
                        .arg(ColorSchemes.translate("format.percent").arg(device.battery))
                }
            }

            Repeater {
                id: batteryRows
                model: centerTip.watchBattery ? center.bluetooth?.devices ?? null : null

                delegate: Item {
                    required property string name
                    required property bool connected
                    required property int battery
                    visible: false
                }
            }
        }
    }

    MovableBackdropPopup {
        id: popup
        readonly property ControlView view: contentLoader.item as ControlView
        dragHandle: null

        property Layouts.PopupHoverPreview hoverPreview
        property real reveal: 0
        property string page: "controls"
        property bool nativeLaunchFailed: false
        readonly property bool mainPage: page === "controls"
        readonly property real topBound: bar
            ? Math.max(center.Screen.virtualY + 8, bar.y + bar.height + center.settings.popupGap)
            : center.Screen.virtualY + 8
        readonly property real screenBottom: center.Screen.virtualY
            + Math.min(center.Screen.height, center.Screen.desktopAvailableHeight) - 8
        readonly property bool displayPage: page === "refreshRate"
        readonly property bool monitorPage: visible && displayPage
        readonly property bool networkDetail: ["vpn", "hotspot"].includes(page)
        readonly property string parentPage: networkDetail ? "network" : page === "projection" ? "refreshRate"
            : page === "batteryHistory" ? "energy" : "controls"
        readonly property bool wantsBrightness: visible && mainPage && center.brightnessEnabled
            && center.monitors.some(display => DisplayLogic.canReadBrightness(display))
        onWantsBrightnessChanged: {
            if (wantsBrightness && !Displays.DisplaysState.pending)
                center.refreshMonitorLevels(false)
        }
        readonly property bool displayLocked: (displayPage || page === "projection")
            && (Displays.DisplaysState.switchRunning || Displays.DisplaysState.pending !== null)
        readonly property bool showBluetooth: visible && page === "bluetooth"
        // BluetoothMonitor only clears busy on radio updates while watching.
        readonly property bool watchBluetooth: visible && (page === "bluetooth"
            || (mainPage && center.quickCards.some(card => card.id === "bluetooth")))
        onWatchBluetoothChanged: BluetoothState.watch(center, watchBluetooth)
        readonly property bool showEnergy: visible && page === "energy"
        readonly property bool showPlan: visible && mainPage && center.quickCards.some(card => card.id === "energy")
        onShowPlanChanged: if (showPlan) center.refreshPlansForView()
        onShowEnergyChanged: {
            if (showEnergy) {
                center.refreshPlansForView()
                center.refreshModesPending = true
                Qt.callLater(center.syncPowerModes)
            }
        }
        property bool bluetoothSearched: false
        readonly property bool menusOpen: pinned || !!menuHost.item?.visible

        Component.onCompleted: Qt.callLater(() => {
            hoverPreview = (center.bar as Layouts.PopupWatchingBar)?.watchPopup(popup, () => center.togglePopup(),
                () => triggerHover.hovered, () => panelHover.hovered, () => menusOpen) ?? null
        })

        function closeMenus() {
            menuHost.item?.close()
        }

        function openPage(next: string, keyboardFocus: bool) {
            page = next
            if (!mainPage)
                view?.backButton.forceActiveFocus(keyboardFocus ? Qt.TabFocusReason : Qt.OtherFocusReason)
            if (next === "projection" || displayPage)
                Displays.DisplaysState.refreshForView()
            if (next === "refreshRate" && !Displays.DisplaysState.pending)
                center.refreshMonitorLevels(false)
            if (next === "wifi")
                wifi.scanForView()
        }

        function revealControl(control: Item) {
            const scroll = view
            if (!scroll)
                return
            const top = control.mapToItem(scroll.contentItem, 0, 0).y
            if (top < scroll.contentY)
                scroll.contentY = top
            else if (top + control.height > scroll.contentY + scroll.height)
                scroll.contentY = Math.min(Math.max(0, scroll.contentHeight - scroll.height),
                    top + control.height - scroll.height)
        }

        objectName: "popup"
        title: ColorSchemes.translate("controlCenter.controlCenter")
        pinned: displayLocked || (!!center.pairing?.active && center.pairing.owner === center)
        width: Math.min(center.settings.popupWidth, center.Screen.width - 16)
        readonly property real availablePanelHeight: Math.max(1, screenBottom - topBound)
        readonly property real editorHeight: Math.min(560, availablePanelHeight)
        height: page === "customize" ? editorHeight
            : Math.min((view?.naturalHeight ?? 0) + 24, availablePanelHeight)
        anchor: center
        font: center.settings.popupFont
        theme: center.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: center.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: center.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onPageChanged: {
            center.wifiPasswordSsid = ""
            closeMenus()
            nativeLaunchFailed = false
            if (view)
                view.contentY = 0
        }
        onShowBluetoothChanged: {
            if (!showBluetooth && center.pairing?.owner === center)
                center.pairing.cancel()
            if (!showBluetooth) {
                bluetoothSearched = false
                if (center.pairing && !center.pairing.active)
                    center.pairing.status = ""
            }
        }
        Connections {
            target: center.bluetooth
            function onRadioOnChanged() {
                if (!center.bluetooth.radioOn)
                    popup.bluetoothSearched = false
            }
        }
        onVisibleChanged: {
            if (visible) {
                if (center.wantsDisplayTiles)
                    Displays.DisplaysState.refreshForView()
            } else {
                reveal = 0
                closeMenus()
                nativeLaunchFailed = false
                page = "controls"
                if (view)
                    view.contentY = 0
            }
        }

        PanelSurface {
            id: surface

            anchors.fill: parent
            radius: (center.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? center.settings.popupRadius
            border.width: (center.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: center.theme.popup.border
            color: ColorSchemes.popupSurface(center.tonal(center.settings.popupColor, center.settings.accentColor, 0.035))
            progress: popup.reveal
            HoverHandler { id: panelHover }

            PanelContentLoader {
                id: contentLoader
                anchors.fill: parent
                anchors.margins: 12
                panelVisible: popup.visible
                sourceComponent: ControlView {}
            }

            component ControlView: Flickable {
                id: scroll
                readonly property alias heading: panelHeading
                readonly property alias backButton: pageBack

                contentWidth: width
                readonly property bool editingCards: popup.page === "customize"
                readonly property real naturalHeight: popupContent.implicitHeight
                readonly property real editorViewport: Math.max(0, popup.editorHeight - 24)
                contentHeight: editingCards ? editorViewport : naturalHeight
                interactive: !editingCards
                flickableDirection: Flickable.VerticalFlick
                boundsBehavior: Flickable.StopAtBounds
                clip: true
                onContentYChanged: { if (popup.menusOpen) popup.closeMenus() }
                ScrollBar.vertical: ThemedScrollBar {
                    ink: center.settings.popupSecondaryTextColor
                }

                ColumnLayout {
                    id: popupContent

                    width: scroll.width - (!scroll.editingCards && scroll.naturalHeight + 24 > popup.availablePanelHeight + 0.5 ? 9 : 0)
                    height: scroll.editingCards ? scroll.editorViewport : implicitHeight
                    spacing: scroll.editingCards ? 6 : 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Rectangle {
                            implicitWidth: 34
                            implicitHeight: 34
                            Layout.rightMargin: 3
                            radius: 17
                            color: center.tonal(center.settings.popupCardColor, center.settings.accentColor, 0.23)
                            PanelText {
                                anchors.centerIn: parent
                                visible: avatar.status !== Image.Ready
                                text: userProfile.name.charAt(0).toUpperCase()
                                color: center.settings.accentColor
                                font: center.settings.popupTitleFont
                            }
                            RoundedImage {
                                id: avatar
                                anchors.fill: parent
                                radius: 17
                                source: userProfile.picture
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            PanelText {
                                id: panelHeading
                                Layout.fillWidth: true
                                text: ColorSchemes.translate("controlCenter.controlCenter")
                                font: center.settings.headingFont
                                elide: Text.ElideRight
                            }
                            PanelText {
                                Layout.fillWidth: true
                                text: userProfile.name
                                color: center.settings.popupSecondaryTextColor
                                font: center.settings.popupSmallFont
                                elide: Text.ElideRight
                            }
                        }

                        HeaderAction {
                            glyph: "\ue3c9"
                            hint: center.tr("customize")
                            enabled: !popup.displayLocked
                            selected: popup.page === "customize"
                            onClicked: popup.openPage(selected ? "controls" : "customize", visualFocus)
                        }
                        HeaderAction {
                            id: settingsButton
                            glyph: center.settings.icons.settings
                            hint: ColorSchemes.translate("common.windowsSettings")
                            selected: menuHost.sourceComponent === settingsMenu && !!menuHost.item?.visible
                            Accessible.expanded: menuHost.sourceComponent === settingsMenu && !!menuHost.item?.visible
                            onClicked: center.toggleMenu(settingsMenu, settingsButton)
                        }
                        HeaderAction {
                            glyph: center.settings.icons.power
                            hint: ColorSchemes.translate("controlCenter.powerActions")
                            onClicked: {
                                const keyboard = visualFocus
                                popup.hide()
                                Qt.callLater(() => (center.bar as Layouts.TopBarServices)?.togglePowerMenu(center, keyboard))
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: popup.page === "controls"
                        spacing: 10

                        PageNote {
                            visible: center.quickCards.length === 0 && center.panelCards.length === 0
                            text: center.tr("noCards")
                        }
                        PageNote {
                            visible: popup.nativeLaunchFailed
                            text: center.tr("windowsLaunchFailed")
                            color: center.settings.errorColor
                        }
                        GridLayout {
                            visible: center.quickCards.length > 0
                            Layout.fillWidth: true
                            Layout.maximumWidth: Math.floor(popupContent.width / 2) * 2
                            Layout.alignment: Qt.AlignHCenter
                            columns: 2
                            columnSpacing: 2
                            rowSpacing: 4
                            uniformCellWidths: true

                            Repeater {
                                model: center.quickCards
                                delegate: QuickTile {
                                    required property var modelData
                                    required property int index
                                    readonly property var card: center.cards[modelData.id]

                                    Layout.row: Math.floor(index / 2)
                                    Layout.column: index % 2
                                    rightSide: index % 2 === 1
                                    paired: rightSide || index + 1 < center.quickCards.length
                                    Layout.columnSpan: paired ? 1 : 2
                                    Layout.minimumHeight: center.settings.tileHeight
                                    Layout.maximumHeight: center.settings.tileHeight
                                    heading: card.title
                                    accessibleHeading: card.title
                                    detail: card.detail
                                    glyph: card.glyph
                                    highlighted: card.active ?? false
                                    split: card.split ?? false
                                    drillDown: card.drillDown ?? (modelData.id === "energy")
                                    toggleable: card.toggle ?? false
                                    available: card.enabled ?? true
                                    onTriggered: keyboardFocus => card.action(keyboardFocus)
                                    onDetailsRequested: keyboardFocus => popup.openPage(modelData.id, keyboardFocus)
                                }
                            }
                        }
                        Repeater {
                            model: center.panelCards
                            delegate: Loader {
                                required property var modelData
                                Layout.fillWidth: true
                                active: modelData.id !== "audio" || (!!center.speakers && !!center.microphone)
                                sourceComponent: modelData.id === "audio" ? audioCard : mediaCard
                            }
                        }
                        Component {
                            id: audioCard
                        Rectangle {
                            implicitHeight: levels.implicitHeight + 14
                            radius: 19
                            color: center.settings.popupCardColor

                            ColumnLayout {
                                id: levels
                                x: 8
                                y: 7
                                width: parent.width - 16
                                spacing: 3

                                LevelControl {
                                    visible: center.brightnessTarget !== null
                                    heading: ColorSchemes.translate("controlCenter.brightness")
                                    detail: center.brightnessTarget?.name ?? ""
                                    tone: center.theme.colors.warning
                                    value: center.brightnessTarget?.brightness ?? 0
                                    available: visible
                                    selectorHint: center.brightnessTargets.length > 1 ? center.tr("chooseMonitor") : ""
                                    onLevelMoved: value => {
                                        const target = center.brightnessTarget
                                        if (target?.supported)
                                            center.screenBrightness?.setDisplayBrightness(target.monitor, value)
                                    }
                                    onSelectorClicked: button => center.toggleMenu(screenMenu, button)
                                }
                                LevelControl {
                                    heading: ColorSchemes.translate("common.volume")
                                    detail: center.speakers?.deviceName ?? ""
                                    selectorHint: center.speakers?.devices.length > 0 ? ColorSchemes.translate("controlCenter.chooseAudioOutput") : ""
                                    value: speakerWheel.displayLevel
                                    available: !!center.speakers?.available
                                    muted: !!center.speakers?.muted
                                    muteGlyph: muted ? center.settings.icons.volumeMuted : "\ue050"
                                    muteHint: muted ? ColorSchemes.translate("common.unmute") : ColorSchemes.translate("controlCenter.mute")
                                    onMuteClicked: {
                                        speakerWheel.reset()
                                        center.speakers?.toggleMute()
                                    }
                                    wheelAdjustable: true
                                    onWheelAdjusted: delta => speakerWheel.adjust(delta)
                                    onLevelMoved: value => {
                                        speakerWheel.reset()
                                        center.speakers?.setVolume(value)
                                    }
                                    onSelectorClicked: button => center.toggleMenu(speakerMenu, button)
                                }
                                Rectangle {
                                    visible: inputLevel.visible
                                    Layout.fillWidth: true
                                    Layout.leftMargin: 39
                                    Layout.rightMargin: 35
                                    implicitHeight: 1
                                    color: center.theme.colors.cardBorder
                                }
                                LevelControl {
                                    id: inputLevel
                                    visible: available
                                    heading: ColorSchemes.translate("controlCenter.microphone")
                                    detail: center.microphone?.deviceName ?? ""
                                    selectorHint: center.microphone?.devices.length > 0 ? ColorSchemes.translate("controlCenter.chooseAudioInput") : ""
                                    value: micWheel.displayLevel
                                    available: !!center.microphone?.available
                                    muted: !!center.microphone?.muted
                                    muteGlyph: muted ? center.settings.icons.microphoneOff : center.settings.icons.microphone
                                    muteHint: muted ? ColorSchemes.translate("controlCenter.unmuteMicrophone") : ColorSchemes.translate("controlCenter.muteMicrophone")
                                    onMuteClicked: {
                                        micWheel.reset()
                                        center.microphone?.toggleMute()
                                    }
                                    wheelAdjustable: true
                                    onWheelAdjusted: delta => micWheel.adjust(delta)
                                    onLevelMoved: value => {
                                        micWheel.reset()
                                        center.microphone?.setVolume(value)
                                    }
                                    onSelectorClicked: button => center.toggleMenu(microphoneMenu, button)
                                }
                            }
                        }
                        }

                        Component {
                            id: mediaCard
                            Rectangle {
                                implicitHeight: miniPlayerContent.implicitHeight + 18
                                radius: 20
                                color: center.settings.popupCardColor

                                ColumnLayout {
                                    id: miniPlayerContent

                                    anchors.fill: parent
                                    anchors.margins: 9
                                    spacing: 6

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Layout.minimumHeight: 44
                                        spacing: 4
                                        Rectangle {
                                            visible: cover.status !== Image.Ready
                                            implicitWidth: 52
                                            implicitHeight: 44
                                            radius: 11
                                            color: center.tonal(center.settings.popupCardColor, center.settings.accentColor, 0.15)
                                            Glyph {
                                                anchors.centerIn: parent
                                                text: "\ue405"
                                                font.pixelSize: 24
                                                color: center.settings.accentColor
                                            }
                                        }
                                        RoundedImage {
                                            id: cover
                                            Layout.preferredWidth: 52
                                            Layout.preferredHeight: 44
                                            Layout.rightMargin: 3
                                            radius: 10
                                            source: popup.visible && popup.mainPage ? center.player.thumbnail : ""
                                            visible: status === Image.Ready
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 2
                                            PanelText {
                                                Layout.fillWidth: true
                                                text: center.player.title
                                                elide: Text.ElideRight
                                                font: center.settings.popupTitleFont
                                            }
                                            PanelText {
                                                Layout.fillWidth: true
                                                text: center.player.artist || center.player.appName
                                                elide: Text.ElideRight
                                                font: center.settings.popupSmallFont
                                                color: center.settings.popupSecondaryTextColor
                                            }
                                        }
                                        ToneButton {
                                            implicitWidth: 30
                                            glyph: center.settings.icons.previous
                                            glyphSize: 20
                                            hint: ColorSchemes.translate("controlCenter.previousTrack")
                                            enabled: center.player.canPrevious
                                            onClicked: center.player.previous()
                                        }
                                        ToneButton {
                                            Layout.preferredWidth: 38
                                            Layout.preferredHeight: 38
                                            restRadius: 15
                                            glyph: center.player.playing ? center.settings.icons.pause : center.settings.icons.play
                                            glyphSize: 20
                                            hint: center.player.playing ? ColorSchemes.translate("common.pause") : ColorSchemes.translate("common.play")
                                            enabled: center.player.canPlayPause
                                            selected: true
                                            onClicked: center.player.playPause()
                                        }
                                        ToneButton {
                                            implicitWidth: 30
                                            glyph: center.settings.icons.next
                                            glyphSize: 20
                                            hint: ColorSchemes.translate("controlCenter.nextTrack")
                                            enabled: center.player.canNext
                                            onClicked: center.player.next()
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        visible: center.player.duration > 0
                                        spacing: 9
                                        PanelText {
                                            text: center.mediaTime(center.player.position)
                                            font: center.settings.popupSmallFont
                                            color: center.settings.popupSecondaryTextColor
                                        }
                                         Item {
                                             id: mediaProgress

                                             Layout.fillWidth: true
                                             implicitHeight: 4
                                             property real fraction: popup.visible && center.player.duration > 0
                                                 ? Math.max(0, Math.min(1, center.player.position / center.player.duration)) : 0

                                             Behavior on fraction {
                                                 id: progressMotion
                                                 enabled: popup.visible && mediaProgress.visible && center.player.playing
                                                 NumberAnimation {
                                                     duration: Math.abs(progressMotion.targetValue - mediaProgress.fraction) < 0.035 ? 160 : 0
                                                     easing.type: Easing.OutCubic
                                                 }
                                             }

                                             Rectangle {
                                                 anchors.fill: parent
                                                 radius: height / 2
                                                 color: center.tonal(center.settings.popupCardColor, center.settings.popupTextColor, 0.2)
                                                 Rectangle {
                                                     width: parent.width * mediaProgress.fraction
                                                     height: parent.height
                                                     radius: height / 2
                                                     color: center.settings.accentColor
                                                 }
                                             }
                                             Rectangle {
                                                 x: Math.max(0, Math.min(mediaProgress.width - width,
                                                     mediaProgress.width * mediaProgress.fraction - width / 2))
                                                anchors.verticalCenter: parent.verticalCenter
                                                visible: mediaProgress.width >= width
                                                width: 9
                                                height: width
                                                radius: width / 2
                                                color: center.settings.accentColor
                                            }
                                        }
                                        PanelText {
                                            text: center.mediaTime(center.player.duration)
                                            font: center.settings.popupSmallFont
                                            color: center.settings.popupSecondaryTextColor
                                        }
                                    }
                                }
                            }
                        }

                    }

                    RowLayout {
                        Layout.fillWidth: true
                        visible: !popup.mainPage
                        ToneButton {
                            id: pageBack
                            implicitWidth: 32
                            implicitHeight: 32
                            glyphSize: 19
                            enabled: !popup.displayLocked
                            glyph: "\ue5c4"
                            hint: center.tr("back")
                            onClicked: popup.openPage(popup.parentPage, visualFocus)
                        }
                        PanelText {
                            Layout.fillWidth: true
                            text: popup.mainPage ? "" : popup.page === "wifi" ? center.tr("wiFi")
                                : center.cards[popup.page]?.title ?? center.tr(popup.page)
                            font: center.settings.headingFont
                            elide: Text.ElideRight
                            Accessible.role: Accessible.Heading
                        }
                        ToneButton {
                            visible: popup.page === "devices"
                            implicitWidth: 32
                            implicitHeight: 32
                            glyph: "\ue5d5"
                            hint: ColorSchemes.translate("bluetooth.refresh")
                            enabled: !logitech.loading
                            onClicked: logitech.refresh()
                        }
                        ToneButton {
                            visible: popup.displayPage
                            implicitWidth: 32
                            implicitHeight: 32
                            enabled: !Displays.DisplaysState.busy && !popup.displayLocked
                            glyph: "\ue5d5"
                            hint: center.tr("refreshDisplays")
                            onClicked: {
                                Displays.DisplaysState.refresh()
                                if (popup.monitorPage)
                                    center.refreshMonitorLevels(true)
                            }
                        }
                        ToneButton {
                            visible: popup.page === "wifi" && wifi.available && wifi.enabled
                            implicitWidth: 32
                            implicitHeight: 32
                            enabled: !wifi.scanning && !wifi.connecting
                            glyph: "\ue5d5"
                            hint: center.tr("refreshNetworks")
                            onClicked: wifi.scan()
                        }
                        ToneButton {
                            visible: popup.showBluetooth && !!center.bluetooth?.radioOn
                            enabled: popup.showBluetooth && !BluetoothState.working
                            glyph: "\ue5d5"
                            implicitWidth: 32
                            implicitHeight: 32
                            Accessible.name: ColorSchemes.translate("bluetooth.refresh")
                            hint: ColorSchemes.translate("bluetooth.scanForNearbyDevices")
                            onClicked: {
                                popup.bluetoothSearched = true
                                center.pairing.lastPairedAddress = ""
                                center.bluetooth.scan()
                            }
                        }
                    }

                    Loader {
                        Layout.fillWidth: true
                        active: popup.showBluetooth && !!center.bluetooth && !!center.pairing
                        visible: active
                        focus: active
                        sourceComponent: ColumnLayout {
                        spacing: center.settings.rowGap

                        DetailRow {
                            text: ColorSchemes.translate("common.bluetooth")
                            detail: ColorSchemes.translate(center.bluetooth.radioOn ? "common.powerOn" : "common.powerOff")
                            glyph: center.settings.icons.bluetooth
                            selected: center.bluetooth.radioOn
                            showSwitch: true
                            enabled: !BluetoothState.working
                            Accessible.role: Accessible.CheckBox
                            Accessible.checked: center.bluetooth.radioOn
                            onClicked: center.bluetooth.setRadio(!center.bluetooth.radioOn)
                        }
                        PageNote {
                            text: BluetoothState.radioDetail(center.bluetooth.connected.length)
                        }
                        LoadingLine {
                            Layout.fillWidth: true
                            visible: BluetoothState.working
                            running: visible && popup.showBluetooth
                            color: center.settings.accentColor
                        }
                        PageNote {
                            visible: BluetoothState.errorText !== ""
                            text: BluetoothState.errorText
                            color: center.settings.errorColor
                        }
                        PageNote {
                            visible: !center.pairing.active && text !== ""
                            text: {
                                const status = center.pairing.status
                                if (status === "" || status === "PairingCanceled")
                                    return ""
                                if (status === "Paired" || status === "AlreadyPaired")
                                    return ColorSchemes.translate("bluetooth.pairingComplete")
                                if (status === "NotFound")
                                    return ColorSchemes.translate("bluetooth.pairingNotFound")
                                if (status === "TimedOut" || status === "AuthenticationTimeout")
                                    return ColorSchemes.translate("bluetooth.pairingTimeout")
                                return ColorSchemes.translate("bluetooth.pairingFailed").arg(status)
                            }
                        }
                        Loader {
                            Layout.fillWidth: true
                            active: popup.showBluetooth && center.pairing.active && center.pairing.owner === center
                            visible: active
                            focus: active
                            sourceComponent: PairingForm {
                                settings: center.settings
                                pairing: center.pairing
                            }
                        }
                        Repeater {
                            model: popup.showBluetooth && center.bluetooth.radioOn && !center.pairing.active ? center.bluetooth.devices : null
                            delegate: ColumnLayout {
                                required property int index
                                required property var model
                                Layout.fillWidth: true
                                spacing: center.settings.rowGap
                                PageNote {
                                    visible: parent.index === 0 || parent.index === center.bluetooth.connected.length
                                    text: ColorSchemes.translate(parent.model.connected ? "bluetooth.connectedDevices" : "bluetooth.savedGroup")
                                    Accessible.role: Accessible.Heading
                                }
                                BluetoothDevice {
                                    address: parent.model.address
                                    name: parent.model.name
                                    kind: parent.model.kind
                                    connected: parent.model.connected
                                    known: parent.model.known
                                    battery: parent.model.battery
                                    profiles: parent.model.profiles
                                    canConnect: parent.model.canConnect
                                }
                            }
                        }
                        PageNote {
                            visible: center.bluetooth.radioOn && !center.pairing.active
                            text: ColorSchemes.translate("bluetooth.nearby")
                            Accessible.role: Accessible.Heading
                        }
                        Repeater {
                            model: popup.showBluetooth && center.bluetooth.radioOn && !center.pairing.active ? center.bluetooth.nearby : null
                            delegate: BluetoothDevice {
                                visible: address.replace(/[:-]/g, "").toUpperCase() !== center.pairing.lastPairedAddress
                            }
                        }
                        PageNote {
                            visible: center.bluetooth.radioOn && !center.pairing.active && center.bluetooth.nearby.count === 0
                                && BluetoothState.errorText === ""
                            text: center.bluetooth.busy ? ColorSchemes.translate(popup.bluetoothSearched ? "common.searching" : "bluetooth.loadingDevices")
                                : ColorSchemes.translate(popup.bluetoothSearched ? "bluetooth.noNearbyDevicesFound" : "bluetooth.useRefreshToFindNearby")
                        }
                        DetailRow {
                            id: bluetoothSettingsButton
                            footer: true
                            visible: !center.pairing.active
                            Layout.fillWidth: true
                            Layout.topMargin: 3
                            text: ColorSchemes.translate("common.windowsSettings")
                            onClicked: center.openUrl("ms-settings:bluetooth")
                            onActiveFocusChanged: {
                                if (activeFocus)
                                    popup.revealControl(bluetoothSettingsButton)
                            }

                        }
                    }

                    }

                    DetailPage {
                        active: popup.page === "network"
                        sourceComponent: ColumnLayout {
                            spacing: center.settings.rowGap

                            DetailRow {
                                text: center.tr("ethernet")
                                detail: !center.ethernetLinked ? center.tr("ethernetSettings")
                                    : network.primary.connectivity === "internet" ? ColorSchemes.translate("common.connected")
                                    : center.tr("noInternet")
                                glyph: center.settings.icons.ethernet
                                selected: center.ethernetLinked
                                externalAction: true
                                onClicked: center.openWindowsPage("network-ethernet")
                            }
                            DetailRow {
                                text: center.tr("vpn")
                                glyph: "\ue0da"
                                detail: center.vpnDetail
                                selected: center.vpnConnectedCount > 0
                                drillDown: true
                                onClicked: popup.openPage("vpn", visualFocus)
                            }
                            DetailRow {
                                text: center.tr("hotspot")
                                glyph: "\ue1e2"
                                detail: center.hotspotDetail
                                selected: center.hotspotOn
                                drillDown: true
                                onClicked: popup.openPage("hotspot", visualFocus)
                            }
                            DetailRow {
                                text: center.tr("networkInternet")
                                footer: true
                                glyph: center.settings.icons.settings
                                externalAction: true
                                onClicked: center.openWindowsPage("network-status")
                            }
                            PageNote {
                                visible: popup.nativeLaunchFailed
                                text: center.tr("windowsLaunchFailed")
                                color: center.settings.errorColor
                            }
                        }
                    }

                    DetailPage {
                        active: popup.page === "wifi"
                        sourceComponent: ColumnLayout {
                            spacing: center.settings.rowGap

                            DetailRow {
                                visible: wifi.available
                                text: center.tr("wiFi")
                                detail: ColorSchemes.translate(wifi.enabled ? "common.powerOn" : "common.powerOff")
                                glyph: center.settings.icons.wifi
                                selected: wifi.enabled
                                showSwitch: true
                                Accessible.role: Accessible.CheckBox
                                Accessible.checkable: true
                                Accessible.checked: wifi.enabled
                                onClicked: wifi.setEnabled(!wifi.enabled)
                            }
                            PageNote {
                                visible: !wifi.available || (wifi.enabled && (wifi.error !== "" || networks.count === 0 || wifi.connecting))
                                text: !wifi.available ? center.tr("wifiUnavailable")
                                    : wifi.error === "accessDenied" ? center.tr("wifiLocation")
                                    : wifi.error !== "" ? center.tr("wifiFailed")
                                    : wifi.connecting ? center.tr("wifiConnecting").arg(wifi.connectingTo)
                                    : wifi.scanning ? center.tr("wifiScanning") : center.tr("wifiEmpty")
                            }
                             ListView {
                                id: networks
                                // Delegates are recycled; keep edits only for this page and SSID.
                                readonly property var draft: center.wifiPasswordSsid
                                    ? { password: "", automatic: false, focusPending: true } : null
                                onVisibleChanged: if (!visible) center.wifiPasswordSsid = ""
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.min(contentHeight, center.wifiPasswordSsid ? 360 : 248)
                                visible: wifi.available && wifi.enabled && count > 0
                                model: wifi.enabled ? wifi.networks : null
                                clip: true
                                spacing: center.settings.rowGap
                                boundsBehavior: Flickable.StopAtBounds
                                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AlwaysOff }

                                section.property: "connected"
                                section.delegate: PageNote {
                                    required property string section
                                    width: networks.width
                                    text: center.tr(section === "true" || section === "1" ? "wifiCurrent" : "wifiAvailable")
                                    Accessible.role: Accessible.Heading
                                }
                                delegate: Column {
                                    id: entry
                                    required property int index
                                    required property string ssid
                                    required property int quality
                                    required property bool hidden
                                    required property bool secured
                                    required property bool known
                                    required property bool connected
                                    required property bool autoConnect
                                    readonly property bool needsPassword: secured && !known && !hidden && !connected
                                    readonly property bool expanded: needsPassword && ssid !== "" && center.wifiPasswordSsid === ssid
                                    width: ListView.view.width
                                    DetailRow {
                                        width: entry.width
                                        visible: !entry.expanded
                                        text: entry.hidden ? center.tr("wifiHidden") : entry.ssid
                                        detail: `${entry.connected ? ColorSchemes.translate("common.connected") + " · " : ""}`
                                            + `${center.tr(entry.secured ? "wifiSecured" : "wifiOpen")} · `
                                            + ColorSchemes.translate("format.percent").arg(entry.quality)
                                        glyph: center.settings.icons.wifi
                                        selected: entry.connected
                                        actionLabel: entry.connected ? center.tr("wifiDisconnect") : ""
                                        drillDown: !entry.secured && !entry.connected
                                        accessory: entry.secured && !entry.connected ? lockIcon : null
                                        Component {
                                            id: lockIcon
                                            Glyph { text: "\ue897"; Accessible.ignored: true }
                                        }
                                        enabled: !wifi.connecting
                                        Accessible.description: center.tr(entry.connected ? "wifiDisconnect"
                                            : entry.needsPassword ? "wifiPassword" : entry.hidden ? "wifiWindowsHint" : "wifiConnect")
                                        onActiveFocusChanged: if (activeFocus) networks.positionViewAtIndex(entry.index, ListView.Contain)
                                        onClicked: {
                                            center.wifiPasswordSsid = entry.needsPassword ? entry.ssid : ""
                                            if (entry.connected)
                                                wifi.disconnectNetwork()
                                            else if (entry.hidden)
                                                center.openWindowsNetworks()
                                            else if (!entry.needsPassword)
                                                wifi.connectTo(entry.ssid, "", entry.known && entry.autoConnect)
                                        }
                                    }
                                    Loader {
                                        width: entry.width
                                        active: entry.expanded
                                        visible: active
                                        sourceComponent: passwordForm
                                        onLoaded: {
                                            if (!networks.draft?.focusPending)
                                                return
                                            networks.draft.focusPending = false
                                            item.focusPassword()
                                            Qt.callLater(() => {
                                                if (entry?.expanded)
                                                    networks.positionViewAtIndex(entry.index, ListView.Contain)
                                            })
                                        }
                                    }
                                }
                            }
                            Component {
                                id: passwordForm
                                Pane {
                                 id: form
                                 property bool reveal: false
                                 function focusPassword() { wifiPasswordField.forceActiveFocus() }
                                 function submit() {
                                     if (!wifi.connecting && wifi.enabled && center.wifiPasswordSsid && wifiPasswordField.text) {
                                         wifi.connectTo(center.wifiPasswordSsid, wifiPasswordField.text, automatic.checked)
                                         center.wifiPasswordSsid = ""
                                     }
                                 }
                                 padding: 12
                                 background: Rectangle {
                                     radius: center.settings.rowRadius
                                     color: center.tileIdleFill
                                 }
                                 contentItem: ColumnLayout {
                                 spacing: center.settings.contentGap
                                 PanelText {
                                     Layout.fillWidth: true
                                     text: center.wifiPasswordSsid
                                     textFormat: Text.PlainText
                                     font: center.settings.popupTitleFont
                                     elide: Text.ElideRight
                                 }
                                 TextField {
                                     id: wifiPasswordField
                                     Layout.fillWidth: true
                                     implicitHeight: 40
                                     leftPadding: 11
                                     rightPadding: 46
                                     maximumLength: 256
                                     font: center.settings.popupFont
                                     color: center.settings.popupTextColor
                                     placeholderText: center.tr("wifiPassword")
                                     placeholderTextColor: center.settings.popupSecondaryTextColor
                                     echoMode: form.reveal ? TextInput.Normal : TextInput.Password
                                     Component.onCompleted: text = networks.draft?.password ?? ""
                                     onTextEdited: if (networks.draft) networks.draft.password = text
                                     selectByMouse: true
                                     Accessible.name: center.tr("wifiPassword")
                                     onAccepted: form.submit()
                                     ToneButton {
                                         anchors.right: parent.right
                                         anchors.rightMargin: 4
                                         implicitWidth: 32
                                         implicitHeight: 32
                                         anchors.verticalCenter: parent.verticalCenter
                                         glyph: form.reveal ? "\ue8f5" : "\ue8f4"
                                         hint: center.tr(form.reveal ? "hidePassword" : "showPassword")
                                         onClicked: form.reveal = !form.reveal
                                     }
                                     background: Rectangle {
                                         radius: 10
                                         color: center.settings.popupColor
                                         border.width: wifiPasswordField.activeFocus ? 1 : 0
                                         border.color: center.settings.accentColor
                                     }
                                 }
                                 PanelSwitch {
                                     id: automatic
                                     theme: center.theme
                                     Component.onCompleted: checked = networks.draft?.automatic ?? false
                                     onToggled: if (networks.draft) networks.draft.automatic = checked
                                     Layout.fillWidth: true
                                     Accessible.name: center.tr("wifiAutomatic")
                                     contentItem: PanelText {
                                         leftPadding: automatic.implicitIndicatorWidth + 9
                                         verticalAlignment: Text.AlignVCenter
                                         text: center.tr("wifiAutomatic")
                                     }
                                 }
                                 RowLayout {
                                     Layout.fillWidth: true
                                     ToneButton {
                                         Layout.fillWidth: true
                                         text: ColorSchemes.translate("common.cancel")
                                         onClicked: center.wifiPasswordSsid = ""
                                     }
                                     ToneButton {
                                         Layout.fillWidth: true
                                         selected: true
                                         text: center.tr("wifiConnect")
                                         enabled: wifiPasswordField.text !== "" && !wifi.connecting
                                         onClicked: form.submit()
                                     }
                                 }
                                 }
                             }
                            }
                             DetailRow {
                                 visible: wifi.error === "accessDenied"
                                text: center.tr("locationSettings")
                                glyph: "\ue0c8"
                                onClicked: center.openUrl("ms-settings:privacy-location")
                            }
                            DetailRow {
                                text: center.tr("windowsNetworks")
                                glyph: "\ue89e"
                                onClicked: center.openWindowsNetworks()
                            }
                        }
                    }

                    DetailPage {
                        active: popup.page === "focus"
                        sourceComponent: ColumnLayout {
                            spacing: center.settings.rowGap
                            Repeater {
                                model: center.focusModes
                                delegate: DetailRow {
                                    required property var modelData
                                    text: modelData.label
                                    glyph: "\ue644"
                                    selected: center.dnd?.status === modelData.id
                                    enabled: !!center.dnd?.available
                                    Accessible.role: Accessible.RadioButton
                                    Accessible.checked: selected
                                    onClicked: center.dnd?.setStatus(modelData.id)
                                }
                            }
                            PageNote {
                                visible: !center.dnd?.available
                                text: center.tr("focusUnavailable")
                            }
                            DetailRow {
                                text: ColorSchemes.translate("common.notifications")
                                glyph: "\ue89e"
                                onClicked: center.openUrl("ms-settings:notifications")
                            }
                        }
                    }

                    DetailPage {
                        active: popup.page === "projection"
                        sourceComponent: ColumnLayout {
                            id: projectionPage
                            spacing: center.settings.rowGap
                            readonly property bool pending: Displays.DisplaysState.pending?.id === "projection"

                            PageNote {
                                visible: projectionPage.pending
                                text: ColorSchemes.translate("displays.keepPrompt") + " " + (Displays.DisplaysState.pending?.label ?? "")
                            }
                            RowLayout {
                                Layout.fillWidth: true
                                visible: projectionPage.pending
                                ToneButton {
                                    Layout.fillWidth: true
                                    text: ColorSchemes.translate("displays.keep")
                                    selected: true
                                    enabled: Displays.DisplaysState.answered !== Displays.DisplaysState.pending?.deadline
                                    onClicked: Displays.DisplaysState.keep()
                                }
                                ToneButton {
                                    Layout.fillWidth: true
                                    text: ColorSchemes.translate("displays.revert").arg(Displays.DisplaysState.countdown.seconds)
                                    enabled: Displays.DisplaysState.answered !== Displays.DisplaysState.pending?.deadline
                                    onClicked: Displays.DisplaysState.revert()
                                }
                            }
                            PageNote {
                                visible: !projectionPage.pending && center.monitors.length < 2
                                text: Displays.DisplaysState.state ? center.tr("projectNeedsDisplay") : ColorSchemes.translate("displays.reading")
                            }
                            Repeater {
                                model: center.projectionModes
                                delegate: DetailRow {
                                    required property var modelData
                                    text: modelData.label
                                    glyph: ({ pc: "\ue31e", clone: "\ue3e0", extend: "\ue30a", second: "\ue30c" })[modelData.id]
                                    enabled: center.monitors.length > 1 && Displays.DisplaysState.canChange
                                    selected: (modelData.id === "clone" || modelData.id === "extend")
                                        && modelData.id === DisplayLogic.current(Displays.DisplaysState.state)
                                    onClicked: {
                                        if (!selected)
                                            Displays.DisplaysState.project(modelData.id, modelData.label)
                                    }
                                }
                            }
                            PageNote {
                                visible: Displays.DisplaysState.error !== ""
                                text: Displays.DisplaysState.error
                                color: center.settings.errorColor
                            }
                            DetailRow {
                                text: center.tr("displaySettings")
                                glyph: "\ue89e"
                                onClicked: center.openUrl("ms-settings:display")
                            }
                        }
                    }

                    PanelContentLoader {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: 0
                        panelVisible: popup.visible && scroll.editingCards
                        visible: panelVisible
                        onPanelVisibleChanged: {
                            if (panelVisible)
                                active = true
                            else if (item)
                                item.tileLimitRejected = false
                        }
                        sourceComponent: CardEditor {
                            settings: center.settings
                            cards: center.cards
                            activeColor: center.switchRowFill
                        }
                    }

                    DetailPage {
                        active: popup.page === "hotspot" || popup.page === "vpn"
                        sourceComponent: ColumnLayout {
                            id: connectionPage
                            spacing: center.settings.rowGap
                            readonly property bool hotspotPage: popup.page === "hotspot"
                            readonly property bool showFeedback: !!quickTiles.feedback
                                && quickTiles.feedbackSource === (hotspotPage ? "Hotspot" : "Vpn")

                            PageNote {
                                text: connectionPage.hotspotPage ? center.hotspotDetail : center.tr("vpnNativeOnly")
                            }
                            LoadingLine {
                                Layout.fillWidth: true
                                visible: running
                                running: quickTiles.running && (!quickTiles.state?.vpn || quickTiles.actingOn !== "")
                                color: center.settings.accentColor
                            }
                            DetailRow {
                                visible: connectionPage.hotspotPage && center.hotspotReady
                                text: center.tr("hotspot")
                                detail: center.hotspotDetail
                                glyph: "\ue1e2"
                                selected: center.hotspotOn
                                enabled: !quickTiles.running
                                showSwitch: true
                                Accessible.role: Accessible.CheckBox
                                Accessible.checked: selected
                                onClicked: quickTiles.act("Hotspot", selected ? "Off" : "On", "")
                            }
                            PageNote {
                                visible: !connectionPage.hotspotPage && (center.vpnState?.partial === true || center.vpnProfiles.length === 0)
                                text: center.vpnState?.partial ? center.tr("vpnReadFailed") : center.vpnDetail
                            }
                            Repeater {
                                model: popup.page === "vpn" ? center.vpnProfiles.slice().sort((a, b) =>
                                    Number(b.status === "Connected") - Number(a.status === "Connected")) : []
                                delegate: ColumnLayout {
                                    id: profile
                                    required property var modelData
                                    required property int index
                                    Layout.fillWidth: true
                                    spacing: center.settings.rowGap
                                    PageNote {
                                        visible: profile.index === 0 || profile.index === center.vpnConnectedCount
                                        text: profile.modelData.status === "Connected" ? ColorSchemes.translate("common.connected") : center.tr("vpnOther")
                                        Accessible.role: Accessible.Heading
                                    }
                                    DetailRow {
                                    id: vpnRow
                                    readonly property var modelData: profile.modelData
                                    readonly property bool disconnected: modelData.status === "Disconnected"
                                    text: modelData.name
                                    detail: (selected ? ColorSchemes.translate("common.connected")
                                        : disconnected ? center.tr("vpnDisconnected")
                                        : center.tr("checking")) + (modelData.shared ? " · " + center.tr("vpnAllUsers") : "")
                                    glyph: "\ue0da"
                                    selected: modelData.status === "Connected"
                                    enabled: !quickTiles.running && (selected || disconnected)
                                    actionLabel: ColorSchemes.translate(selected ? "bluetooth.disconnect" : "bluetooth.connect")
                                    Accessible.name: `${actionLabel}: ${text}, ${detail}`
                                    onClicked: quickTiles.act("Vpn", selected ? "Disconnect" : "Connect", modelData.id)
                                    onActiveFocusChanged: { if (activeFocus) popup.revealControl(vpnRow) }
                                    }
                                }
                            }
                            PageNote {
                                visible: connectionPage.showFeedback
                                text: center.tileFeedback(quickTiles.feedback)
                                color: quickTiles.feedback?.error ? center.settings.errorColor : center.settings.popupSecondaryTextColor
                                Accessible.role: Accessible.StaticText
                                Accessible.name: text
                            }
                            DetailRow {
                                text: ColorSchemes.translate("common.windowsSettings")
                                glyph: "\ue89e"
                                enabled: quickTiles.actingOn === ""
                                onClicked: center.openWindowsPage(connectionPage.hotspotPage ? "network-mobilehotspot" : "network-vpn")
                            }
                            PageNote {
                                visible: popup.nativeLaunchFailed
                                text: center.tr("windowsLaunchFailed")
                                color: center.settings.errorColor
                            }
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        visible: popup.displayPage
                        spacing: center.settings.rowGap

                        PageNote {
                            id: modePrompt
                            visible: popup.monitorPage && Displays.DisplaysState.pending !== null
                                && Displays.DisplaysState.pending.id !== "projection"
                            text: ColorSchemes.translate("displays.keepPrompt") + " " + (Displays.DisplaysState.pending?.label ?? "")
                            onVisibleChanged: if (visible) scroll.contentY = 0
                        }
                        RowLayout {
                            Layout.fillWidth: true
                            visible: modePrompt.visible
                            ToneButton {
                                Layout.fillWidth: true
                                selected: true
                                text: ColorSchemes.translate("displays.keep")
                                enabled: Displays.DisplaysState.answered !== Displays.DisplaysState.pending?.deadline
                                onClicked: Displays.DisplaysState.keep()
                            }
                            ToneButton {
                                Layout.fillWidth: true
                                text: ColorSchemes.translate("displays.revert").arg(Displays.DisplaysState.countdown.seconds)
                                enabled: Displays.DisplaysState.answered !== Displays.DisplaysState.pending?.deadline
                                onClicked: Displays.DisplaysState.revert()
                            }
                        }
                        DetailRow {
                            text: center.tr("projection")
                            glyph: "\ue307"
                            detail: !Displays.DisplaysState.state ? ColorSchemes.translate("displays.reading")
                                : center.monitors.length < 2 ? center.tr("singleDisplay")
                                : DisplayLogic.layoutName(Displays.DisplaysState.state, ColorSchemes.translate)
                            enabled: !popup.displayLocked
                            drillDown: true
                            onClicked: popup.openPage("projection", visualFocus)
                        }
                        Loader {
                            active: popup.monitorPage && center.monitors.length > 0
                            visible: active
                            Layout.fillWidth: true
                            sourceComponent: MonitorControls {}
                        }
                        PageNote {
                            text: Displays.DisplaysState.error || (!Displays.DisplaysState.state
                                ? center.tr("checking") : center.displayMonitors.length === 0 ? center.unavailableDetail : "")
                            visible: text !== ""
                        }
                        DetailRow {
                            text: ColorSchemes.translate("common.windowsSettings")
                            glyph: "\ue89e"
                            enabled: Displays.DisplaysState.canChange
                            onClicked: center.openWindowsPage("display-advanced")
                        }
                        PageNote {
                            visible: popup.nativeLaunchFailed
                            text: center.tr("windowsLaunchFailed")
                            color: center.settings.errorColor
                        }
                    }

                    DetailPage {
                        active: popup.visible && popup.page === "devices"
                        sourceComponent: ColumnLayout {
                            spacing: center.settings.rowGap
                            Component.onCompleted: logitech.refresh()
                            PageNote {
                                text: center.tr("logitech")
                                Accessible.role: Accessible.Heading
                            }
                            LoadingLine {
                                Layout.fillWidth: true
                                visible: running
                                running: logitech.loading
                                color: center.settings.accentColor
                            }
                            PageNote {
                                visible: !logitech.loading && logitech.devices.count === 0
                                text: center.tr("noLogitech")
                            }
                            Repeater {
                                model: logitech.devices
                                delegate: Rectangle {
                                    id: peripheral
                                    required property string kind
                                    required property string name
                                    required property string connection
                                    required property bool online
                                    required property int percent
                                    required property string level
                                    required property bool charging
                                    required property bool full
                                    readonly property bool measured: percent >= 0 && percent <= 100
                                    readonly property string link: connection === "receiver" ? center.tr("receiver")
                                        : connection === "bluetooth" ? ColorSchemes.translate("common.bluetooth")
                                        : connection.toUpperCase()
                                    readonly property string charge: !online ? center.tr("offline")
                                        : measured ? ColorSchemes.translate("format.percent").arg(percent)
                                        : full ? center.tr("full") : level ? center.tr(level)
                                        : charging ? center.tr("chargingOnly") : ColorSchemes.translate("common.unavailable")
                                    Layout.fillWidth: true
                                    implicitHeight: Math.max(center.settings.rowHeight, info.implicitHeight + 20)
                                    radius: center.settings.rowRadius
                                    color: online ? center.tileIdleFill : center.subtleFill
                                    RowLayout {
                                        id: info
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        spacing: 8
                                        Glyph {
                                            text: peripheral.kind === "keyboard" ? "\ue312" : peripheral.kind === "mouse" ? "\ue323" : "\ue337"
                                            font.pixelSize: 21
                                            Accessible.ignored: true
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 2
                                            PanelText {
                                                Layout.fillWidth: true
                                                text: peripheral.name
                                                font: center.settings.popupTitleFont
                                                wrapMode: Text.Wrap
                                            }
                                            PageNote {
                                                text: peripheral.online && peripheral.charging && !peripheral.full
                                                    && (peripheral.measured || peripheral.level)
                                                    ? ColorSchemes.translate("format.dotSeparated").arg(peripheral.link).arg(center.tr("chargingOnly"))
                                                    : peripheral.link
                                            }
                                        }
                                        Glyph {
                                            visible: peripheral.online && peripheral.measured
                                            text: center.batteryIcon(peripheral.percent, peripheral.charging && !peripheral.full)
                                            color: peripheral.percent <= 20 ? center.theme.colors.warning : center.settings.accentColor
                                            Accessible.ignored: true
                                        }
                                        PanelText { text: peripheral.charge }
                                    }
                                }
                            }
                        }
                    }

                    DetailPage {
                        active: popup.visible && popup.page === "batteryHistory" && center.hasBattery
                        sourceComponent: ColumnLayout {
                            spacing: 8
                            BatteryHistory { id: history }
                            RowLayout {
                                Repeater {
                                model: [24, 168]
                                delegate: ToneButton {
                                    implicitHeight: 37
                                    restRadius: 12
                                        required property int modelData
                                        Layout.fillWidth: true
                                        text: modelData === 24 ? ColorSchemes.translate("format.hours").arg(24)
                                            : ColorSchemes.translate("hardware.historyDays").arg(7)
                                        selected: history.hours === modelData
                                        onClicked: history.hours = modelData
                                    }
                                }
                            }
                            LoadingLine {
                                Layout.fillWidth: true
                                visible: running
                                running: history.loading
                                color: center.settings.accentColor
                            }
                            PageNote {
                                visible: !history.loading && !chart.samples.length
                                text: history.error ? center.tr("historyError") : ColorSchemes.translate("hardware.historyEmpty")
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                visible: chart.samples.length > 0
                                implicitHeight: plot.implicitHeight + 24
                                radius: center.settings.rowRadius
                                color: center.settings.popupCardColor
                                ColumnLayout {
                                    id: plot
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 6
                                    RowLayout {
                                        ColumnLayout {
                                            Layout.fillHeight: true
                                            Repeater {
                                                model: [100, 50, 0]
                                                delegate: PanelText {
                                                    required property int modelData
                                                    Layout.fillHeight: true
                                                    Layout.alignment: Qt.AlignRight
                                                    verticalAlignment: modelData === 100 ? Text.AlignTop
                                                        : modelData === 0 ? Text.AlignBottom : Text.AlignVCenter
                                                    text: ColorSchemes.translate("format.percent").arg(modelData)
                                                    font: center.settings.popupSmallFont
                                                }
                                            }
                                        }
                                        Canvas {
                                            id: chart
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 116
                                            readonly property var samples: history.levels
                                            readonly property real endTime: Date.now()
                                            readonly property real startTime: endTime - history.hours * 3600000
                                            readonly property real currentLevel: center.battery?.data.percent ?? -1
                                            readonly property color plugged: center.theme.colors.success
                                            readonly property color unplugged: center.settings.accentColor
                                            readonly property color grid: Qt.alpha(center.settings.popupTextColor, 0.16)
                                            onSamplesChanged: requestPaint()
                                            onStartTimeChanged: requestPaint()
                                            onCurrentLevelChanged: requestPaint()
                                            onPluggedChanged: requestPaint()
                                            onUnpluggedChanged: requestPaint()
                                            onGridChanged: requestPaint()
                                            onPaint: {
                                                const ctx = getContext("2d")
                                                ctx.clearRect(0, 0, width, height)
                                                ctx.strokeStyle = grid
                                                ctx.lineWidth = 1
                                                for (const y of [6, height / 2, height - 6]) {
                                                    ctx.beginPath()
                                                    ctx.moveTo(0, y)
                                                    ctx.lineTo(width, y)
                                                    ctx.stroke()
                                                }
                                                const points = samples
                                                const scale = width / (endTime - startTime)
                                                const xAt = stamp => Math.max(1, Math.min(width - 1, (stamp - startTime) * scale))
                                                const yAt = percent => height - 6 - percent / 100 * (height - 12)
                                                ctx.lineWidth = 2.5
                                                ctx.lineCap = "round"
                                                for (let i = 0; i < points.length; ++i) {
                                                    const point = points[i]
                                                    const next = points[i + 1]
                                                    const x = xAt(point.stamp)
                                                    const y = yAt(point.percent)
                                                    ctx.strokeStyle = point.pluggedIn ? plugged : unplugged
                                                    ctx.beginPath()
                                                    ctx.moveTo(x, y)
                                                    if (point.state === "off")
                                                        ctx.arc(x, y, 1, 0, 2 * Math.PI)
                                                    else if (next)
                                                        ctx.lineTo(xAt(next.stamp), yAt(next.percent))
                                                    else
                                                        ctx.lineTo(width, yAt(currentLevel >= 0 ? currentLevel : point.percent))
                                                    ctx.stroke()
                                                }
                                            }
                                        }
                                    }
                                    RowLayout {
                                        PageNote {
                                            text: ColorSchemes.locale.toString(new Date(chart.startTime), "dd MMM HH:mm")
                                        }
                                        PanelText {
                                            text: ColorSchemes.translate("common.now")
                                            font: center.settings.popupSmallFont
                                        }
                                    }
                                    RowLayout {
                                        Repeater {
                                            model: [false, true]
                                            delegate: RowLayout {
                                                required property bool modelData
                                                Layout.fillWidth: true
                                                Rectangle {
                                                    implicitWidth: 10
                                                    implicitHeight: 10
                                                    radius: 5
                                                    color: parent.modelData ? chart.plugged : chart.unplugged
                                                }
                                                PanelText {
                                                    text: center.tr(parent.modelData ? "pluggedIn" : "onBattery")
                                                    font: center.settings.popupSmallFont
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    DetailPage {
                        active: popup.page === "energy"
                        sourceComponent: ColumnLayout {
                            spacing: 6

                            DetailRow {
                                visible: center.hasBattery
                                text: center.tr("batteryHistory")
                                glyph: "\ue4fc"
                                drillDown: true
                                onClicked: popup.openPage("batteryHistory", visualFocus)
                            }

                            DetailRow {
                                id: saver

                                // Older preview builds only support opening the Windows settings page.
                                readonly property var service: typeof EnergySaver !== "undefined" ? EnergySaver : null
                                readonly property bool active: service?.active ?? false
                                property bool unconfirmed: false
                                readonly property string status: !service ? center.windowsDetail
                                    : confirmation.running ? center.tr("checking")
                                    : ColorSchemes.translate(active ? "common.enabledFeminine" : "common.disabledFeminine")

                                visible: !!service || center.hasBattery
                                text: center.tr("energySaver")
                                glyph: "\uefde"
                                detail: center.hasBattery ? ColorSchemes.translate("format.dotSeparated")
                                    .arg(status).arg(center.tr("batteryLevel").arg(center.battery.data.percent)) : status
                                externalAction: !service
                                Accessible.role: service ? Accessible.CheckBox : Accessible.Button
                                Accessible.checkable: !!service
                                Accessible.checked: active
                                onActiveChanged: {
                                    confirmation.stop()
                                    unconfirmed = false
                                }
                                onClicked: {
                                    if (!service) {
                                        center.openWindowsPage("batterysaver")
                                        return
                                    }
                                    if (confirmation.running)
                                        return
                                    unconfirmed = false
                                    confirmation.start()
                                    service.setActive(!active)
                                }
                                Timer {
                                    id: confirmation
                                    interval: 1800
                                    onTriggered: saver.unconfirmed = true
                                }
                                selected: active
                                showSwitch: !!service
                            }
                            PageNote {
                                visible: saver.unconfirmed
                                text: center.tr("energySaverUnconfirmed")
                                color: center.settings.errorColor
                            }
                            PageNote {
                                visible: popup.nativeLaunchFailed
                                text: center.tr("windowsLaunchFailed")
                                color: center.settings.errorColor
                            }
                            PowerChoice {
                                heading: center.tr("powerPlan")
                                options: PowerPlans.plans
                                selectedId: center.activePlanId
                                placeholder: center.planPlaceholder
                                onSelected: id => PowerPlans.selectPlan(id)
                            }
                            PowerChoice {
                                heading: center.tr(center.hasBattery ? "powerModePluggedIn" : "powerMode")
                                options: center.modesReady ? center.localizedModes : []
                                selectedId: PowerModes.acModeId
                                placeholder: center.tr(center.powerBusy ? "loading" : "unavailableForThisPlan")
                                onSelected: id => PowerModes.setMode(id, "ac")
                            }
                            PowerChoice {
                                visible: center.hasBattery && center.modesReady
                                heading: center.tr("powerModeOnBattery")
                                options: center.localizedModes
                                selectedId: PowerModes.dcModeId
                                onSelected: id => PowerModes.setMode(id, "dc")
                            }
                            LoadingLine {
                                Layout.fillWidth: true
                                visible: running
                                running: center.powerBusy
                                color: center.settings.accentColor
                            }
                            PageNote {
                                readonly property string error: PowerPlans.error || PowerModes.error
                                text: error || center.tr("availablePowerModesDependOnThe")
                                color: error ? center.settings.errorColor : center.settings.popupSecondaryTextColor
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        visible: !scroll.editingCards
                        implicitHeight: 31
                        radius: height / 2
                        color: center.settings.popupCardColor
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: logitechButton.visible ? 0 : 10
                            spacing: 6
                            Glyph {
                                text: "\ue8b5"
                                color: center.settings.accentColor
                                Accessible.ignored: true
                            }
                            PanelText {
                                Layout.fillWidth: true
                                text: center.uptimeText(session.uptime)
                                elide: Text.ElideRight
                                font: center.settings.popupSmallFont
                                color: center.settings.popupSecondaryTextColor
                            }
                            Glyph {
                                visible: center.hasBattery
                                text: center.hasBattery ? center.batteryIcon(center.battery.data.percent, center.battery.data.charging) : ""
                                color: center.theme.colors.success
                                Accessible.ignored: true
                            }
                            PanelText {
                                visible: center.hasBattery
                                text: !center.hasBattery ? "" : center.battery.data.charging
                                    ? ColorSchemes.translate("controlCenter.charging").arg(center.battery.data.percent)
                                    : ColorSchemes.translate("format.percent").arg(center.battery.data.percent)
                                font: center.settings.popupSmallFont
                                color: center.settings.popupSecondaryTextColor
                            }
                            TonalAction {
                                id: logitechButton
                                visible: popup.mainPage && logitech.devices.count > 0
                                implicitHeight: 31
                                implicitWidth: 114
                                glyph: "\ue1b1"
                                text: center.tr("logitech")
                                restingFill: center.tonal(center.settings.popupCardColor, center.settings.accentColor, 0.18)
                                onClicked: popup.openPage("devices", visualFocus)
                            }
                        }
                    }
                }
            }

            // Only one selector can be open. Release its model with the panel content.
            Loader {
                id: menuHost
                active: contentLoader.active
                onActiveChanged: if (!active) sourceComponent = null
            }

            Component {
                id: choiceMenu
                PanelMenu {
                    id: selectorMenu
                    property PowerChoice owner: null
                    Instantiator {
                        model: selectorMenu.owner?.options ?? []
                        delegate: MenuOption {
                            required property var modelData
                            text: modelData.name
                            current: modelData.id === selectorMenu.owner?.selectedId
                            onTriggered: selectorMenu.owner?.selected(modelData.id)
                        }
                        onObjectAdded: (index, object) => selectorMenu.insertItem(index, object)
                        onObjectRemoved: (index, object) => selectorMenu.removeItem(object)
                    }
                }
            }

            Component {
                id: screenMenu
                PanelMenu {
                    id: selectorMenu
                    Instantiator {
                        model: popup.visible ? center.brightnessTargets : []
                        delegate: MenuOption {
                            required property var modelData
                            text: modelData?.name ?? ""
                            current: modelData === center.brightnessTarget
                            onTriggered: center.brightnessMonitor = modelData.monitor
                        }
                        onObjectAdded: (index, object) => selectorMenu.insertItem(index, object)
                        onObjectRemoved: (index, object) => selectorMenu.removeItem(object)
                    }
                }
            }

            component AudioMenu: PanelMenu {
                id: selectorMenu
                required property var service
                required property AudioWheelLevel wheel
                readonly property var endpoints: selectorMenu.service?.devices ?? []
                Instantiator {
                    model: selectorMenu.endpoints.length
                    delegate: MenuOption {
                        required property int index
                        readonly property var endpoint: selectorMenu.endpoints[index]
                        text: endpoint?.name ?? ""
                        current: endpoint?.current ?? false
                        onTriggered: {
                            if (endpoint && !endpoint.current) {
                                selectorMenu.wheel.reset()
                                selectorMenu.service?.setDevice(endpoint.id)
                            }
                        }
                    }
                    onObjectAdded: (index, object) => selectorMenu.insertItem(index, object)
                    onObjectRemoved: (index, object) => selectorMenu.removeItem(object)
                }
                MenuOption {
                    text: ColorSchemes.translate("common.soundSettings")
                    trailingGlyph: "\ue89e"
                    onTriggered: center.openUrl("ms-settings:sound")
                }
            }

            Component {
                id: speakerMenu
                AudioMenu { service: center.speakers; wheel: speakerWheel }
            }

            Component {
                id: microphoneMenu
                AudioMenu { service: center.microphone; wheel: micWheel }
            }

            Component {
                id: settingsMenu
                PanelMenu {
                    separators: 1
                    width: Math.min(222, surface.width - 16)

                    MenuOption { text: ColorSchemes.translate("controlCenter.windowsUpdate"); onTriggered: center.openUrl("ms-settings:windowsupdate") }
                    MenuOption { text: ColorSchemes.translate("controlCenter.networkInternet"); onTriggered: center.openUrl("ms-settings:network-status") }
                    MenuOption { text: ColorSchemes.translate("controlCenter.bluetoothDevices"); onTriggered: center.openUrl("ms-settings:bluetooth") }
                    MenuOption { text: ColorSchemes.translate("controlCenter.sound"); onTriggered: center.openUrl("ms-settings:sound") }
                    MenuOption { text: ColorSchemes.translate("common.notifications"); onTriggered: center.openUrl("ms-settings:notifications") }
                    MenuOption { text: ColorSchemes.translate("controlCenter.powerBattery"); onTriggered: center.openUrl("ms-settings:powersleep") }
                    MenuOption { text: ColorSchemes.translate("controlCenter.apps"); onTriggered: center.openUrl("ms-settings:appsfeatures") }
                    MenuOption { text: ColorSchemes.translate("controlCenter.accounts"); onTriggered: center.openUrl("ms-settings:yourinfo") }
                    MenuOption { text: ColorSchemes.translate("controlCenter.privacySecurity"); onTriggered: center.openUrl("ms-settings:privacy") }
                    MenuSeparator { implicitHeight: 8 }
                    MenuOption { text: ColorSchemes.translate("controlCenter.allSettings"); onTriggered: center.openUrl("ms-settings:") }
                }
            }
        }
    }
}
