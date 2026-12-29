pragma ComponentBehavior: Bound

import QtQuick
import "../../themes" as Themes
import "../../layouts" as Layouts
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../components"
import "../../themes/ColorSchemes"
import "../../components/Preferences" as Preferences
import "../../layouts/scartoni.felidbar" as Addon

Item {
    id: notifications

    component Settings: QtObject {
        required property Theme theme

        property bool hideEmpty: !ColorSchemes.options.alwaysShowNotificationIcon
        property int previewWidth: 390
        property int previewTimeout: ColorSchemes.options.notificationPreviewTimeout
        property int popupWidth: 360
        property int popupHeight: 460
        // The bell on the bar, drawn in iconFont and the text colour, and the one while Do Not Disturb is on
        property string icon: "\ue7f5"
        property string doNotDisturbIcon: "\ue7f6"
        property int iconSize: theme.bar.iconFont.pixelSize
        property color textColor: theme.colors.text
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        // The count on the bar while there are notifications
        property color badgeColor: theme.colors.critical
        property color popupColor: theme.popup.background
        property real popupRadius: 28
        property real popupGap: theme.popup.gap
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 13
        property font popupSmallFont
        popupSmallFont.family: theme.popup.font.family
        popupSmallFont.pixelSize: 12
        property font popupTitleFont
        popupTitleFont.family: theme.popup.font.family
        popupTitleFont.pixelSize: 22
        popupTitleFont.weight: Font.DemiBold
        // Each app's name over its notifications; each notification's title, age and attribution
        property font appNameFont
        appNameFont.family: theme.popup.font.family
        appNameFont.pixelSize: 13
        appNameFont.weight: 600
        property font notificationTitleFont
        notificationTitleFont.family: theme.popup.font.family
        notificationTitleFont.pixelSize: 14
        notificationTitleFont.weight: 600
        property font timeFont
        timeFont.family: theme.popup.font.family
        timeFont.pixelSize: 11
        property font attributionFont
        attributionFont.family: theme.popup.font.family
        attributionFont.pixelSize: 11
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTextColor: theme.colors.text
        property color popupHoverColor: theme.colors.controlHover
        property color popupCardColor: theme.colors.card
        readonly property color groupSurface: Qt.tint(popupCardColor, Qt.alpha(theme.colors.accent, 0.075))
        readonly property color actionSurface: Qt.tint(popupCardColor, Qt.alpha(theme.colors.accent, 0.18))
        readonly property color accentInk: Qt.tint(popupTextColor, Qt.alpha(theme.colors.accent, 0.48))
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Settings settings: Settings {
        theme: notifications.theme
        textColor: theme.colors.accent
    }

    readonly property Preferences.PreferenceFile mutedAppsPreference: Preferences.PreferenceFile {
        path: Addon.Storage.file("Notifications/notification-muted-apps.json")
        accepts: saved => Array.isArray(saved) && saved.every(app => typeof app?.id === "string" && app.id !== ""
            && typeof app.name === "string")
    }
    readonly property var mutedApps: JSON.parse(mutedAppsPreference.text || "[]")
    readonly property var visibleItems: Array.from(center.notifications).filter(item =>
        !mutedApps.some(app => app.id === item.appId))

    function notificationImage(source: string): string {
        // Toast attachments can be deleted by the sender while the notification is still listed.
        return /^file:/i.test(source) && !FileStore.exists(source) ? "" : source
    }

    property real now: Date.now()
    readonly property var groups: {
        if (!popup.visible)
            return []
        const groups = []
        const byApp = new Map()
        for (const item of visibleItems) {
            const key = item.appId ? `id:${item.appId}` : `name:${item.appName}`
            let group = byApp.get(key)
            if (!group) {
                group = { key, appId: item.appId, appName: item.appName, icon: item.icon, items: [] }
                byApp.set(key, group)
                groups.push(group)
            }
            group.items.push(item)
        }
        return groups
    }

    function setAppMuted(id: string, name: string, muted: bool): bool {
        if (!id || !mutedAppsPreference.refresh())
            return false
        const next = mutedApps.filter(app => app.id !== id)
        if (muted)
            next.push({ id, name })
        return mutedAppsPreference.save(JSON.stringify(next, null, 2))
    }

    function age(time: real, reference: real): string {
        const seconds = Math.max(0, (reference - time) / 1000)
        if (seconds < 60) return ColorSchemes.translate("common.now")
        if (seconds < 3600) return ColorSchemes.translate("format.minutes").arg(Math.floor(seconds / 60))
        if (seconds < 86400) return ColorSchemes.translate("format.hours").arg(Math.floor(seconds / 3600))
        return ColorSchemes.translate("format.days").arg(Math.floor(seconds / 86400))
    }

    function placePopup() {
        if (!popup.manuallyPositioned)
            popup.placeOnMonitor(notifications, settings.popupGap, "center")
    }

    function togglePopup() {
        if (popup.visible)
            popup.close()
        else {
            now = Date.now()
            mutedAppsPreference.refresh()
            center.refresh()
            placePopup()
            popup.open()
        }
    }

    readonly property bool shown: !settings.hideEmpty || center.notifications.length > 0
    readonly property bool endBell: shown && parent && (bar as Layouts.TopBarServices)?.endBellLoader === parent
    readonly property bool highlighted: endBell && (notificationArea.containsMouse || popup.visible)
    readonly property color activeInk: (theme as Themes.FelidbarTheme)?.contrastingText(settings.textColor)
        ?? theme.colors.textOnAccent

    implicitWidth: !shown ? 0 : endBell ? Math.max(34, label.implicitWidth + 14) : label.implicitWidth
    implicitHeight: shown ? label.implicitHeight : 0
    visible: shown
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: ColorSchemes.translate("notifications.accessibleSummary").arg(visibleItems.length)
    Accessible.expanded: popup.visible
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onEnterPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    Component.onDestruction: {
        previews.hide()
        popup.hide()
    }

    NotificationCenter { id: center }

    NotificationPreviews {
        id: previews

        theme: notifications.theme
        anchorItem: notifications
        bell: bellIcon
        barWindow: notifications.Window.window
        entries: center.notifications
        mutedApps: notifications.mutedApps
        preferredWidth: notifications.settings.previewWidth
        timeout: notifications.settings.previewTimeout
        formatAge: time => notifications.age(time, Date.now())
        gap: notifications.settings.popupGap
        enabledOnBar: notifications.visible && !popup.visible
            && Qt.application.screens[0]?.name === notifications.bar.screenName
        onNotificationActivated: id => center.activate(id)
    }

    Connections {
        target: notifications.Window.window
        function onVisibleChanged() {
            if (!notifications.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible) notifications.placePopup() }
        function onYChanged() { if (popup.visible) notifications.placePopup() }
    }

    // Keep the popup anchored when its height changes
    Connections {
        target: popup
        function onHeightChanged() { if (popup.visible) notifications.placePopup() }
    }

    Timer {
        interval: 30000
        repeat: true
        running: popup.visible
        onTriggered: notifications.now = Date.now()
    }

    BarEndBackground {
        visible: notifications.endBell
        bar: notifications.bar
        tone: notifications.settings.textColor
        highlighted: notifications.highlighted
    }

    Grid {
        id: label
        columns: 2
        horizontalItemAlignment: Grid.AlignHCenter
        verticalItemAlignment: Grid.AlignVCenter
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Text {
            id: bellIcon

            text: center.doNotDisturb ? notifications.settings.doNotDisturbIcon : notifications.settings.icon
            color: notifications.highlighted ? notifications.activeInk : bellHover.color
            font.family: notifications.settings.iconFont.family
            font.weight: notifications.settings.iconFont.weight
            font.variableAxes: notifications.settings.iconFont.variableAxes
            font.pixelSize: notifications.settings.iconSize

            BarIconHover {
                id: bellHover
                theme: notifications.theme
                baseColor: notifications.settings.textColor
                hovered: notificationArea.containsMouse
            }
        }

        Rectangle {
            width: Math.max(height, badgeText.implicitWidth + 7)
            height: 15
            radius: height / 2
            visible: notifications.bar.widgetText.Notifications && notifications.visibleItems.length > 0
            color: Qt.alpha(notifications.highlighted ? notifications.activeInk : notifications.settings.badgeColor, 0.17)

            Text {
                id: badgeText
                anchors.centerIn: parent
                text: notifications.visibleItems.length > 99 ? "99+" : String(notifications.visibleItems.length)
                color: notifications.highlighted ? notifications.activeInk : badgeHover.color
                font.family: notifications.theme.bar.font.family
                font.pixelSize: 10
                font.weight: Font.DemiBold

                BarIconHover {
                    id: badgeHover
                    theme: notifications.theme
                    baseColor: notifications.settings.badgeColor
                    hovered: notificationArea.containsMouse
                }
            }
        }
    }

    MouseArea {
        id: notificationArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                notifications.togglePopup()
            else
                center.openNotificationCenter()
        }
    }

    BarInfoToolTip {
        bar: notifications.bar
        anchorItem: bellIcon
        hoverRequested: notificationArea.containsMouse && !notificationArea.pressed && !popup.visible
        badgeGlyph: bellIcon.text
        badgeTone: center.doNotDisturb ? notifications.theme.colors.warning : notifications.settings.badgeColor
        text: center.allowed ? ColorSchemes.translate("notifications.count").arg(notifications.visibleItems.length)
            : ColorSchemes.translate("notifications.notificationAccessIsOff")
        detail: `${ColorSchemes.translate("notifications.doNotDisturb")}: ${ColorSchemes.translate(
            !center.doNotDisturbAvailable ? "common.unavailable" : center.doNotDisturb ? "common.enabled" : "common.disabled")}`
    }

    component PopupText: Text {
        textFormat: Text.PlainText
        color: notifications.settings.popupTextColor
        font: notifications.settings.popupFont
    }

    // The layout owns the viewport. Decoding must never depend on Image.width.
    component Attachment: Item {
        id: viewport
        required property string url
        property bool hero: false
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredWidth: 0
        Layout.preferredHeight: hero ? 84 : 112
        visible: picture.status === Image.Ready
        clip: true

        Image {
            id: picture
            anchors.centerIn: parent
            source: popup.visible && viewport.url ? notifications.notificationImage(viewport.url) : ""
            sourceSize: Qt.size(640, 360)
            // Qt can decode to the larger ratio even for PreserveAspectFit. Fit the decoded bitmap here.
            fillMode: Image.Stretch
            readonly property real fitX: viewport.width / Math.max(1, implicitWidth)
            readonly property real fitY: viewport.height / Math.max(1, implicitHeight)
            readonly property real factor: viewport.hero
                ? Math.min(Math.max(fitX, fitY), 3 * Math.min(fitX, fitY)) : Math.min(fitX, fitY)
            width: implicitWidth * factor
            height: implicitHeight * factor
            asynchronous: true
            cache: false
        }
    }

    component ActionButton: Button {
        id: action

        property bool selected: false
        property bool destructive: false
        property bool dots: false
        property bool headerAction: false
        property string symbol: ""
        property int iconButtonSize: headerAction ? 29 : 30
        readonly property bool iconOnly: dots || symbol !== ""
        readonly property color ink: destructive ? notifications.theme.colors.critical
            : headerAction ? notifications.theme.colors.accent
            : selected ? notifications.settings.accentInk : notifications.settings.popupTextColor

        implicitWidth: iconOnly ? iconButtonSize : implicitContentWidth + leftPadding + rightPadding
        implicitHeight: iconOnly ? iconButtonSize : 36
        leftPadding: iconOnly ? 0 : 12
        rightPadding: iconOnly ? 0 : 12
        topPadding: 0
        bottomPadding: 0
        opacity: enabled ? 1 : 0.5

        contentItem: PopupText {
            text: action.dots ? "\ue5d3" : action.symbol || action.text
            color: action.ink
            font.family: action.dots || action.symbol
                ? notifications.theme.popup.iconFont.family : notifications.settings.popupFont.family
            font.pixelSize: action.headerAction ? 24 : action.dots ? 18 : action.symbol ? 17 : notifications.settings.popupFont.pixelSize
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
        }

        background: Rectangle {
            radius: action.down ? 9 : action.headerAction ? 12 : height / 2
            color: action.headerAction ? ColorSchemes.headerActionFill(notifications.theme, action.hovered || action.down)
                : action.down ? notifications.theme.colors.controlPressed
                : action.hovered ? notifications.settings.popupHoverColor
                : action.selected ? Qt.tint(notifications.settings.popupColor, Qt.alpha(notifications.theme.colors.accent, 0.14))
                : action.destructive ? Qt.tint(notifications.settings.popupCardColor, Qt.alpha(notifications.theme.colors.critical, 0.08))
                : action.dots ? "transparent" : notifications.settings.popupCardColor
            border.width: action.visualFocus ? 1 : 0
            border.color: action.ink
            Behavior on radius { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    component Confirmation: Rectangle {
        id: prompt

        required property string message
        required property string confirmText

        height: promptBody.implicitHeight + 18
        radius: 14
        color: Qt.tint(notifications.settings.popupCardColor, Qt.alpha(notifications.theme.colors.critical, 0.08))

        ColumnLayout {
            id: promptBody
            x: 10
            y: 9
            width: parent.width - 20
            spacing: 6

            PopupText {
                Layout.fillWidth: true
                text: prompt.message
                font: notifications.settings.popupSmallFont
                wrapMode: Text.Wrap
            }

            RowLayout {
                Layout.alignment: Qt.AlignRight
                spacing: 4

                ActionButton {
                    text: ColorSchemes.translate("common.cancel")
                    onClicked: popup.pending = null
                }
                ActionButton {
                    text: prompt.confirmText
                    destructive: true
                    onClicked: popup.confirmRemoval()
                }
            }
        }
    }

    HoverHandler { id: triggerHover }

    MovableBackdropPopup {
        id: popup
        dragHandle: null
        Component.onCompleted: Qt.callLater(() => (notifications.bar as Layouts.PopupWatchingBar)?.watchPopup(popup, () => notifications.togglePopup(),
            () => triggerHover.hovered, () => panelHover.hovered, null))

        property real reveal: 0
        property var pending: null
        property var expanded: []
        // One model row per visible notification, even for a single very large group.
        readonly property var rows: {
            const result = []
            for (const group of notifications.groups) {
                const open = expanded.includes(group.key)
                const count = open ? group.items.length : 1
                for (let i = 0; i < count; ++i)
                    result.push({ group, item: group.items[i], first: i === 0, last: i === count - 1, open })
            }
            return result
        }
        function toggleGroup(key: string) {
            pending = null
            const opening = !expanded.includes(key)
            expanded = opening ? expanded.concat([key]) : expanded.filter(k => k !== key)
            Qt.callLater(() => {
                const index = rows.findIndex(row => row.group.key === key)
                if (visible && index >= 0)
                    list.positionViewAtIndex(index, ListView.Beginning)
            })
        }
        property bool showMutedApps: false
        property string statusMessage: ""
        readonly property string preferenceMessage: notifications.mutedAppsPreference.failedState !== ""
            ? ColorSchemes.translate("notifications.couldNotSaveThePreference") : ""
        readonly property int itemCount: notifications.visibleItems.length
        readonly property real maxListHeight: Math.max(64, Math.min(notifications.settings.popupHeight,
            popup.monitorHeight - 40) - header.implicitHeight - nativeCenter.implicitHeight - 40)

        function showActions(entry: var, trigger: Item) {
            if (actions.visible) {
                actions.close()
                return
            }
            actions.entry = entry
            const point = trigger.mapToItem(surface, 0, 0)
            const x = Math.max(8, point.x + trigger.width - actions.width)
            const below = point.y + trigger.height + 4
            const footerTop = nativeCenter.mapToItem(surface, 0, 0).y
            const y = below + actions.implicitHeight <= footerTop - 4
                ? below : Math.max(8, point.y - actions.implicitHeight - 4)
            actions.popup(surface, x, y)
        }

        function requestRemoval(entry: var) {
            if (!entry)
                return
            pending = entry
            if (entry.scope !== "all")
                Qt.callLater(() => {
                    if (pending !== entry || !entry.prompt?.visible)
                        return
                    const top = entry.prompt.mapToItem(list, 0, 0).y
                    const bottom = top + entry.prompt.height
                    if (bottom > list.height)
                        list.contentY = Math.min(list.originY + list.contentHeight - list.height, list.contentY + bottom - list.height)
                })
        }

        function openSettings(page: string) {
            if (Qt.openUrlExternally(page))
                close()
            else
                statusMessage = ColorSchemes.translate("notifications.couldNotOpenWindowsSettings")
        }

        function setAppMuted(entry: var, muted: bool) {
            if (!entry?.appId)
                return
            if (!notifications.setAppMuted(entry.appId, entry.appName, muted)) {
                statusMessage = ColorSchemes.translate("notifications.couldNotSaveThePreference")
                return
            }
            pending = null
            statusMessage = ""
        }

        function confirmRemoval() {
            const entry = pending
            pending = null
            if (!entry)
                return
            if (entry.scope === "all")
                center.clearAll()
            else if (entry.scope === "app")
                center.clearApp(entry.id)
            else
                center.dismiss(entry.id)
        }

        function openNotification(id: double) {
            center.activate(id)
            close()
        }

        title: ColorSchemes.translate("common.notifications")
        width: Math.min(notifications.settings.popupWidth, notifications.Screen.width - 16)
        height: popupContent.implicitHeight + 24
        anchor: notifications
        font: notifications.settings.popupFont
        theme: notifications.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: notifications.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: notifications.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onVisibleChanged: {
            if (!visible) {
                reveal = 0
                actions.close()
                actions.entry = null
                expanded = []
                pending = null
                statusMessage = ""
                showMutedApps = false
            }
        }

        Connections {
            target: center
            function onNotificationsChanged() {
                actions.close()
                const entry = popup.pending
                if (!entry)
                    return
                if (entry.scope === "all" ? center.notifications.length === 0
                    : !Array.from(center.notifications).some(item => entry.scope === "app" ? item.appId === entry.id : item.id === entry.id))
                    popup.pending = null
            }
        }

        PanelSurface {
            id: surface

            anchors.fill: parent
            radius: (notifications.theme as Themes.FelidbarTheme)?.popupCornerRadius ?? notifications.settings.popupRadius
            border.width: (notifications.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
            border.color: notifications.theme.popup.border
            color: ColorSchemes.popupSurface(notifications.settings.popupColor)
            progress: popup.reveal
            HoverHandler { id: panelHover }

            Menu {
                id: actions

                property var entry: null

                popupType: Popup.Item
                width: Math.min(230, surface.width - 16)
                padding: 6
                topInset: 0
                leftInset: 0
                rightInset: 0
                bottomInset: 0
                focus: true
                closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

                background: Rectangle {
                    radius: 16
                    color: notifications.settings.popupCardColor
                    border.width: (notifications.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
                    border.color: notifications.theme.colors.cardBorder
                }

                component PopupMenuItem: MenuItem {
                    id: action
                    property bool destructive: false
                    property string symbol: ""
                    readonly property color ink: destructive ? notifications.theme.colors.critical : notifications.settings.popupTextColor
                    implicitHeight: 36
                    height: visible ? implicitHeight : 0
                    leftPadding: 10
                    rightPadding: 10
                    topPadding: 0
                    bottomPadding: 0
                    contentItem: RowLayout {
                        spacing: 10
                        Text {
                            text: action.symbol
                            color: action.ink
                            font.family: notifications.theme.popup.iconFont.family
                            font.pixelSize: 14
                        }
                        PopupText {
                            Layout.fillWidth: true
                            text: action.text
                            color: action.ink
                            elide: Text.ElideRight
                        }
                    }
                    background: Rectangle {
                        radius: 10
                        color: action.down ? notifications.theme.colors.controlPressed
                            : action.highlighted ? notifications.settings.popupHoverColor : "transparent"
                    }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                }

                PopupMenuItem {
                    visible: actions.entry?.scope === "item"
                    text: ColorSchemes.translate("notifications.open")
                    symbol: "\ue89e"
                    onTriggered: popup.openNotification(actions.entry.id)
                }

                PopupMenuItem {
                    visible: Boolean(actions.entry?.appId)
                    text: ColorSchemes.translate("notifications.muteAppInThisPanel")
                    symbol: "\ue7f6"
                    onTriggered: popup.setAppMuted(actions.entry, true)
                }

                PopupMenuItem {
                    visible: actions.entry?.scope === "app" || actions.entry?.scope === "all"
                    text: ColorSchemes.translate(actions.entry?.scope === "all" ? "notifications.notificationSettings" : "notifications.manageInWindows")
                    symbol: "\ue8b8"
                    onTriggered: popup.openSettings("ms-settings:notifications")
                }

                PopupMenuItem {
                    visible: actions.entry?.scope === "all"
                    text: popup.showMutedApps ? ColorSchemes.translate("notifications.hideMutedApps") : ColorSchemes.translate("notifications.mutedApps")
                    symbol: "\ue8ef"
                    onTriggered: {
                        popup.showMutedApps = !popup.showMutedApps
                        Qt.callLater(() => list.positionViewAtBeginning())
                    }
                }

                PopupMenuItem {
                    visible: actions.entry?.scope !== "all"
                    destructive: true
                    symbol: "\ue92e"
                    text: actions.entry?.scope === "item" ? ColorSchemes.translate("notifications.dismiss")
                        : actions.entry?.scope === "app" ? ColorSchemes.translate("notifications.clearForThisApp") : ColorSchemes.translate("common.clearAll")
                    onTriggered: popup.requestRemoval(actions.entry)
                }
            }

            ColumnLayout {
                id: popupContent

                x: 12
                y: 12
                width: parent.width - 24
                spacing: 8

                ColumnLayout {
                    id: header
                    Layout.fillWidth: true
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        spacing: 4

                        PopupText {
                            Layout.minimumWidth: 0
                            text: ColorSchemes.translate("common.notifications")
                            font: notifications.settings.popupTitleFont
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            Layout.leftMargin: 7
                            implicitWidth: Math.max(26, total.implicitWidth + 16)
                            implicitHeight: 23
                            radius: 11
                            color: Qt.tint(notifications.settings.popupColor, Qt.alpha(notifications.theme.colors.accent, 0.22))
                            PopupText {
                                id: total
                                anchors.centerIn: parent
                                text: String(popup.itemCount)
                                font.family: notifications.settings.popupSmallFont.family
                                font.pixelSize: notifications.settings.popupSmallFont.pixelSize
                                font.weight: Font.DemiBold
                                color: notifications.settings.accentInk
                            }
                        }
                        Item { Layout.fillWidth: true }
                        ActionButton {
                            visible: center.notifications.length > 0
                            headerAction: true
                            symbol: "\ue0b8" // Material Symbols Rounded: clear_all
                            Accessible.name: ColorSchemes.translate("common.clearAll")
                            onClicked: popup.requestRemoval({ scope: "all" })
                        }

                        ActionButton {
                            id: allActions
                            headerAction: true
                            dots: true
                            Accessible.name: ColorSchemes.translate("notifications.notificationOptions")
                            onClicked: popup.showActions({ scope: "all" }, allActions)
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        uniformCellSizes: true

                        PanelSwitch {
                            id: dnd
                            theme: notifications.theme
                            trailing: true
                            accentSurface: checked

                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            implicitHeight: 38
                            leftPadding: 10
                            rightPadding: 10
                            enabled: center.doNotDisturbAvailable
                            checked: center.doNotDisturb
                            Accessible.name: ColorSchemes.translate("notifications.doNotDisturb")
                            onToggled: {
                                center.setDoNotDisturb(checked)
                                checked = Qt.binding(() => center.doNotDisturb)
                            }

                            readonly property color ink: checked ? notifications.theme.colors.textOnAccent
                                : notifications.settings.popupTextColor

                            background: Rectangle {
                                radius: dnd.pressed ? 14 : height / 2
                                color: dnd.checked ? notifications.theme.colors.accent
                                    : dnd.pressed ? notifications.theme.colors.controlPressed
                                    : dnd.hovered ? notifications.settings.popupHoverColor : notifications.settings.popupCardColor
                            }

                            contentItem: PopupText {
                                rightPadding: dnd.implicitIndicatorWidth + 6
                                verticalAlignment: Text.AlignVCenter
                                text: ColorSchemes.translate("notifications.doNotDisturb")
                                font: notifications.settings.appNameFont
                                fontSizeMode: Text.HorizontalFit
                                minimumPixelSize: 11
                                elide: Text.ElideRight
                                color: dnd.ink
                            }
                        }

                        Button {
                            id: focusTile

                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            implicitHeight: 38
                            leftPadding: 10
                            rightPadding: 10
                            topPadding: 0
                            bottomPadding: 0
                            Accessible.name: ColorSchemes.translate("notifications.openWindowsFocus")
                            onClicked: popup.openSettings("ms-settings:quiethours")

                            background: Rectangle {
                                radius: focusTile.down ? 14 : height / 2
                                color: focusTile.down ? notifications.theme.colors.controlPressed
                                    : focusTile.hovered ? notifications.settings.popupHoverColor
                                    : Qt.tint(notifications.settings.popupCardColor, Qt.alpha(notifications.theme.colors.success, 0.08))
                                border.width: focusTile.visualFocus ? 1 : 0
                                border.color: notifications.theme.colors.success
                            }
                            contentItem: RowLayout {
                                spacing: 6
                                Rectangle {
                                    implicitWidth: 18
                                    implicitHeight: 18
                                    radius: 9
                                    color: Qt.tint(notifications.settings.popupColor, Qt.alpha(notifications.theme.colors.accent, 0.07))
                                    Text {
                                        anchors.centerIn: parent
                                        text: "\ue425"
                                        font.family: notifications.theme.popup.iconFont.family
                                        font.pixelSize: 16
                                        color: notifications.settings.accentInk
                                    }
                                }
                                PopupText {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    text: ColorSchemes.translate("notifications.focus")
                                    font: notifications.settings.appNameFont
                                    elide: Text.ElideRight
                                }
                                Text {
                                    text: "\ue89e"
                                    font.family: notifications.theme.popup.iconFont.family
                                    font.pixelSize: 15
                                    color: notifications.settings.popupSecondaryTextColor
                                }
                            }
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                        }
                    }

                    PopupText {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: popup.statusMessage || popup.preferenceMessage
                        wrapMode: Text.Wrap
                        color: notifications.theme.colors.critical
                        font: notifications.settings.popupSmallFont
                    }
                }

                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.preferredHeight: popup.maxListHeight
                    model: popup.rows
                    clip: true
                    spacing: 3
                    cacheBuffer: 120
                    currentIndex: -1
                    boundsBehavior: Flickable.StopAtBounds
                    flickDeceleration: 1800
                    onModelChanged: wheelMotion.stop()
                    onMovementStarted: wheelMotion.stop()
                    onContentYChanged: if (actions.visible) actions.close()
                    ScrollBar.vertical: ThemedScrollBar {
                        ink: notifications.settings.popupSecondaryTextColor
                        onPressedChanged: if (pressed) wheelMotion.stop()
                    }

                    NumberAnimation {
                        id: wheelMotion
                        target: list
                        property: "contentY"
                        duration: 155
                        easing.type: Easing.OutQuad
                    }

                    WheelHandler {
                        acceptedDevices: PointerDevice.Mouse
                        orientation: Qt.Vertical
                        onWheel: event => {
                            if (event.pixelDelta.y || !event.angleDelta.y) {
                                wheelMotion.stop()
                                event.accepted = false
                                return
                            }

                            const start = list.originY
                            const end = Math.max(start, start + list.contentHeight - list.height)
                            const delta = -event.angleDelta.y / 120 * Application.styleHints.wheelScrollLines * 18
                            const current = list.contentY
                            // Accumulate wheel ticks, but reverse immediately when the direction changes.
                            const base = wheelMotion.running && (wheelMotion.to - current) * delta > 0
                                ? wheelMotion.to : current
                            const next = Math.max(start, Math.min(end, base + delta))
                            if (next === base)
                                return
                            wheelMotion.stop()
                            list.cancelFlick()
                            wheelMotion.from = current
                            wheelMotion.to = next
                            wheelMotion.start()
                        }
                    }

                    header: Column {
                        onHeightChanged: if (popup.visible && height > 0) Qt.callLater(() => list.positionViewAtBeginning())
                        width: list.width - 6
                        spacing: 8

                        Confirmation {
                            width: parent.width
                            visible: popup.pending?.scope === "all"
                            message: ColorSchemes.translate("notifications.clearAllWindowsNotifications")
                            confirmText: ColorSchemes.translate("common.clearAll")
                        }

                        Rectangle {
                            width: parent.width
                            height: mutedContent.implicitHeight + 20
                            radius: 17
                            visible: popup.showMutedApps
                            color: notifications.settings.popupCardColor

                            ColumnLayout {
                                id: mutedContent
                                x: 10
                                y: 10
                                width: parent.width - 20
                                spacing: 6

                                PopupText {
                                    Layout.fillWidth: true
                                    text: ColorSchemes.translate("notifications.appsMutedInThisPanel")
                                    font: notifications.settings.notificationTitleFont
                                }

                                PopupText {
                                    Layout.fillWidth: true
                                    text: notifications.mutedApps.length === 0 ? ColorSchemes.translate("notifications.noMutedApps")
                                        : ColorSchemes.translate("notifications.notificationsAreStillAvailableInWindows")
                                    font: notifications.settings.popupSmallFont
                                    wrapMode: Text.Wrap
                                    color: notifications.settings.popupSecondaryTextColor
                                }

                                Repeater {
                                    model: popup.visible && popup.showMutedApps ? notifications.mutedApps : []
                                    delegate: RowLayout {
                                        id: mutedRow
                                        required property var modelData
                                        Layout.fillWidth: true
                                        spacing: 6

                                        PopupText {
                                            Layout.fillWidth: true
                                            text: mutedRow.modelData.name
                                            elide: Text.ElideRight
                                        }

                                        ActionButton {
                                            text: ColorSchemes.translate("notifications.unmute")
                                            Accessible.name: ColorSchemes.translate("notifications.unmuteInThisPanel").arg(mutedRow.modelData.name)
                                            onClicked: popup.setAppMuted({ appId: mutedRow.modelData.id,
                                                appName: mutedRow.modelData.name }, false)
                                        }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: emptyContent.implicitHeight + 24
                            visible: popup.itemCount === 0
                            radius: 20
                            color: notifications.settings.popupCardColor

                            Column {
                                id: emptyContent
                                x: 12
                                y: 12
                                width: parent.width - 24
                                spacing: 5

                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    text: "\ue7f5"
                                    color: notifications.theme.colors.accent
                                    font.family: notifications.theme.popup.iconFont.family
                                    font.pixelSize: 24
                                }

                                PopupText {
                                    width: parent.width
                                    text: !center.allowed ? ColorSchemes.translate("notifications.notificationAccessIsOff")
                                        : center.notifications.length > 0 ? ColorSchemes.translate("notifications.notificationsMuted") : ColorSchemes.translate("notifications.youreAllCaughtUp")
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.Wrap
                                    font: notifications.settings.notificationTitleFont
                                }

                                PopupText {
                                    width: parent.width
                                    text: center.allowed ? (center.notifications.length > 0
                                        ? ColorSchemes.translate("notifications.stillAvailableInWindowsNotificationCenter")
                                        : ColorSchemes.translate("notifications.noRecentNotifications"))
                                        : ColorSchemes.translate("notifications.checkThePermissionsInWindowsPrivacy")
                                    horizontalAlignment: Text.AlignHCenter
                                    wrapMode: Text.Wrap
                                    color: notifications.settings.popupSecondaryTextColor
                                    font: notifications.settings.popupSmallFont
                                }

                                ActionButton {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    visible: center.notifications.length > 0 && !popup.showMutedApps
                                    text: ColorSchemes.translate("notifications.viewMutedApps")
                                    onClicked: {
                                        popup.showMutedApps = true
                                        Qt.callLater(() => list.positionViewAtBeginning())
                                    }
                                }
                            }
                        }

                    }

                    delegate: Column {
                        id: group
                        required property var modelData
                        readonly property var appGroup: modelData.group
                        readonly property string appName: appGroup.appName || ColorSchemes.translate("notifications.unknownApp")
                        readonly property bool stacked: appGroup.items.length > 1 && !modelData.open
                        width: list.width
                        spacing: 2

                        Rectangle {
                            visible: group.modelData.first
                            width: parent.width
                            height: 35
                            radius: 5
                            topLeftRadius: 16
                            topRightRadius: 16
                            color: notifications.settings.groupSurface

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 9
                                anchors.rightMargin: 5
                                spacing: 6

                            Rectangle {
                                Layout.preferredWidth: 22
                                Layout.preferredHeight: 22
                                radius: 8
                                color: notifications.settings.actionSurface
                                Accessible.ignored: true

                                Image {
                                    id: appIcon
                                    anchors.centerIn: parent
                                    width: 18
                                    height: 18
                                    source: group.appGroup.icon
                                    sourceSize: Qt.size(24, 24)
                                    fillMode: Image.Stretch
                                }

                                Text {
                                    anchors.centerIn: parent
                                    visible: appIcon.status !== Image.Ready
                                    text: "\ue5c3"
                                    color: notifications.theme.colors.accent
                                    font.family: notifications.theme.popup.iconFont.family
                                    font.pixelSize: 15
                                }
                            }

                            PopupText {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                text: group.appName
                                elide: Text.ElideRight
                                font: notifications.settings.appNameFont
                            }

                            Button {
                                id: groupToggle
                                visible: group.appGroup.items.length > 1
                                implicitWidth: Math.max(51, implicitContentWidth + 14)
                                implicitHeight: 23
                                leftPadding: 8
                                rightPadding: 6
                                topPadding: 0
                                bottomPadding: 0
                                Accessible.expanded: group.modelData.open
                                Accessible.name: ColorSchemes.translate(group.stacked ? "notifications.expand" : "notifications.collapse").arg(group.appName)
                                Accessible.description: ColorSchemes.translate("notifications.count").arg(group.appGroup.items.length)
                                onClicked: popup.toggleGroup(group.appGroup.key)
                                HoverHandler { cursorShape: Qt.PointingHandCursor }
                                contentItem: RowLayout {
                                    spacing: 3
                                    PopupText {
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignHCenter
                                        text: String(group.appGroup.items.length)
                                        font.family: notifications.settings.popupSmallFont.family
                                        font.pixelSize: notifications.settings.popupSmallFont.pixelSize
                                        font.weight: Font.DemiBold
                                        Accessible.ignored: true
                                    }
                                    Text {
                                        text: group.stacked ? "\ue5cf" : "\ue5ce"
                                        font.family: notifications.theme.popup.iconFont.family
                                        font.pixelSize: 18
                                        color: notifications.settings.popupTextColor
                                        Accessible.ignored: true
                                    }
                                }
                                background: Rectangle {
                                    radius: height / 2
                                    color: Qt.tint(notifications.settings.popupCardColor, Qt.alpha(notifications.theme.colors.accent,
                                        groupToggle.down ? 0.34 : groupToggle.hovered ? 0.28 : group.stacked ? 0.19 : 0.24))
                                    border.width: groupToggle.visualFocus ? 1 : 0
                                    border.color: notifications.theme.colors.accent
                                }
                            }

                            ActionButton {
                                id: groupActions
                                dots: true
                                iconButtonSize: 28
                                visible: group.appGroup.appId !== ""
                                Accessible.name: ColorSchemes.translate("common.actionsFor").arg(group.appName)
                                onClicked: popup.showActions({ scope: "app", id: group.appGroup.appId,
                                    appId: group.appGroup.appId, appName: group.appName,
                                    prompt: groupConfirmation }, groupActions)
                            }
                            }
                        }

                        Confirmation {
                            id: groupConfirmation
                            width: parent.width
                            visible: group.modelData.first && popup.pending?.scope === "app" && popup.pending.id === group.appGroup.appId
                            message: ColorSchemes.translate("notifications.clearAllNotificationsFrom").arg(group.appName)
                            confirmText: ColorSchemes.translate("common.clear")
                        }

                        Column {
                            id: card
                            readonly property var modelData: group.modelData.item
                            readonly property string heading: modelData.title || group.appName
                            width: group.width
                            spacing: 4

                            Rectangle {
                                id: cardSurface
                                readonly property bool showActions: cardHover.hovered || activeFocus || itemActions.activeFocus
                                    || (actions.visible && actions.entry?.scope === "item" && actions.entry.id === card.modelData.id)
                                width: parent.width
                                height: cardBody.implicitHeight + 18
                                topLeftRadius: 5
                                topRightRadius: topLeftRadius
                                bottomLeftRadius: group.modelData.last ? 16 : 5
                                bottomRightRadius: bottomLeftRadius
                                activeFocusOnTab: true
                                color: cardPress.pressed ? notifications.theme.colors.controlPressed
                                    : showActions ? notifications.settings.popupHoverColor
                                    : Qt.tint(notifications.settings.popupColor, Qt.alpha(notifications.settings.popupCardColor, 0.8))
                                border.width: activeFocus ? 1 : 0
                                border.color: notifications.theme.colors.accent
                                Accessible.role: Accessible.Button
                                Accessible.name: `${card.heading}. ${card.modelData.body}`
                                Accessible.onPressAction: popup.openNotification(card.modelData.id)
                                Keys.onReturnPressed: popup.openNotification(card.modelData.id)
                                Keys.onSpacePressed: popup.openNotification(card.modelData.id)
                                Keys.onMenuPressed: itemActions.click()

                                HoverHandler { id: cardHover }
                                MouseArea {
                                    id: cardPress
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onPressAndHold: itemActions.click()
                                    onClicked: popup.openNotification(card.modelData.id)
                                }

                                ColumnLayout {
                                    id: cardBody
                                    x: 13
                                    y: 7
                                    width: parent.width - 2 * x
                                    spacing: 4

                                    Attachment {
                                        url: card.modelData.hero
                                        hero: true
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Item {
                                            Layout.preferredWidth: 30
                                            Layout.preferredHeight: 30
                                            Layout.topMargin: 2
                                            Layout.alignment: Qt.AlignTop
                                            visible: logo.status === Image.Ready
                                            Accessible.ignored: true

                                            Image {
                                                id: logo
                                                anchors.fill: parent
                                                visible: !card.modelData.logoCircle
                                                source: notifications.notificationImage(card.modelData.logo)
                                                sourceSize: Qt.size(72, 72)
                                                fillMode: Image.Stretch
                                                asynchronous: true
                                            }
                                            MultiEffect {
                                                anchors.fill: parent
                                                visible: card.modelData.logoCircle
                                                source: logo
                                                maskEnabled: true
                                                maskSource: circle
                                            }
                                            Rectangle {
                                                id: circle
                                                anchors.fill: parent
                                                radius: width / 2
                                                visible: false
                                                layer.enabled: true
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.minimumWidth: 0
                                            spacing: 2

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 5

                                                PopupText {
                                                    Layout.fillWidth: true
                                                    Layout.minimumWidth: 0
                                                    Layout.alignment: Qt.AlignTop
                                                    Layout.topMargin: 4
                                                    text: card.heading
                                                    wrapMode: Text.Wrap
                                                    font: notifications.settings.notificationTitleFont
                                                }

                                                PopupText {
                                                    Layout.alignment: Qt.AlignTop
                                                    Layout.topMargin: 5
                                                    // Reserve the action slot so hovering cannot rewrap the title or move the list.
                                                    transform: Translate { x: cardSurface.showActions ? 0 : itemActions.width + 5 }
                                                    text: notifications.age(card.modelData.time, notifications.now)
                                                    color: notifications.settings.popupSecondaryTextColor
                                                    font: notifications.settings.timeFont
                                                }

                                                ActionButton {
                                                    id: itemActions
                                                    Layout.alignment: Qt.AlignTop
                                                    dots: true
                                                    iconButtonSize: 26
                                                    opacity: cardSurface.showActions ? 1 : 0
                                                    Accessible.name: ColorSchemes.translate("notifications.actionsForNotification").arg(card.heading)
                                                    onClicked: popup.showActions({ scope: "item", id: card.modelData.id,
                                                        appId: group.appGroup.appId, appName: group.appName,
                                                        prompt: itemConfirmation }, itemActions)
                                                }
                                            }

                                            PopupText {
                                                Layout.fillWidth: true
                                                Layout.minimumWidth: 0
                                                visible: text !== ""
                                                text: card.modelData.body
                                                color: Qt.tint(notifications.settings.popupSecondaryTextColor,
                                                    Qt.alpha(notifications.settings.popupTextColor, 0.4))
                                                font: notifications.settings.popupSmallFont
                                                wrapMode: Text.Wrap
                                            }

                                            PopupText {
                                                Layout.fillWidth: true
                                                Layout.minimumWidth: 0
                                                visible: text !== ""
                                                text: card.modelData.attribution
                                                color: notifications.settings.popupSecondaryTextColor
                                                font: notifications.settings.attributionFont
                                                wrapMode: Text.Wrap
                                            }
                                        }
                                    }

                                    Attachment { url: card.modelData.image }
                                }
                            }

                            Confirmation {
                                id: itemConfirmation
                                width: parent.width
                                visible: popup.pending?.scope === "item" && popup.pending.id === card.modelData.id
                                message: ColorSchemes.translate("notifications.dismissConfirmation").arg(card.heading)
                                confirmText: ColorSchemes.translate("notifications.dismiss")
                            }
                        }

                        Item {
                            width: parent.width
                            height: 5
                            visible: group.modelData.last
                        }
                    }
                }

                ActionButton {
                    id: nativeCenter
                    selected: true
                    Layout.fillWidth: true
                    implicitHeight: 25
                    text: ColorSchemes.translate("notifications.windowsNotificationCenter")
                    Rectangle {
                        width: parent.width
                        y: -7
                        height: 1
                        color: notifications.theme.colors.cardBorder
                    }
                    contentItem: RowLayout {
                        spacing: 6

                        Text {
                            text: "\ue7f5"
                            font.family: notifications.theme.popup.iconFont.family
                            font.pixelSize: 17
                            color: nativeCenter.ink
                            Accessible.ignored: true
                        }
                        PopupText {
                            Layout.fillWidth: true
                            Layout.minimumWidth: 0
                            text: nativeCenter.text
                            color: nativeCenter.ink
                            elide: Text.ElideRight
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        Text {
                            text: "\ue89e"
                            font.family: notifications.theme.popup.iconFont.family
                            font.pixelSize: 15
                            color: nativeCenter.ink
                            Accessible.ignored: true
                        }
                    }
                    onClicked: {
                        center.openNotificationCenter()
                        popup.close()
                    }
                }
            }
        }
    }
}
