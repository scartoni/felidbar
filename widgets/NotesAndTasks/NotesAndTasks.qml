pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb
import Yasb.Bar
import Yasb.Themes
import "../../components"
import "../../components/Records"
import "../../layouts" as Layouts
import "../../themes" as Themes
import "../../themes/ColorSchemes"

Item {
    id: root

    component Icons: QtObject {
        property string note
        property string back
    }

    component Settings: QtObject {
        required property Theme theme

        // Use an explicit notes file, or leave this empty to use the widget's DataFolder.
        property string file: ""
        // Text beside the icon when the count is shown; {count} uses a localized note label by default
        property string label: "{count}"
        property bool hideEmptyLabel: true
        property bool tooltip: true
        // Keys that open the popup, such as "alt+shift+n"; "" for none
        property string hotkey: ""
        // Keys that open the popup on a new note; "" for none
        property string newNoteHotkey: ""
        property string taskHotkey: ""
        property string dateFormat: "d MMM, HH:mm"
        property string dateLocale: ColorSchemes.localeName
        // Lines of a note shown under its first line in the list
        property int previewLines: 2
        property color textColor: theme.colors.accent
        // Labels on the bar take the bar's font; parts set here replace the bar's
        property font font
        property font iconFont
        iconFont.family: theme.bar.iconFont.family
        iconFont.weight: theme.bar.iconFont.weight
        iconFont.variableAxes: theme.bar.iconFont.variableAxes
        property int iconSize: 22
        readonly property Icons icons: Icons {
            note: "\ue745"
            back: "\ue5c4"
        }
        property int popupWidth: panelStyle.panelWidth
        property int editorHeight: 180
        property color popupColor: theme.popup.background
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupHoverColor: theme.colors.hover
        property color popupCriticalColor: theme.colors.critical
        property color popupSuccessColor: theme.colors.success
        property color accentColor: theme.colors.accent
        property color textOnAccentColor: theme.colors.textOnAccent
        property color tonalColor: Qt.tint(popupColor, Qt.alpha(accentColor, 0.20))
        property color cardColor: Qt.tint(popupColor, Qt.alpha(accentColor, 0.10))
        property color pinnedAccent: theme.colors.accent
        property real cardRadius: panelStyle.cardRadius
        property real popupRadius: panelStyle.panelRadius
        property real popupGap: theme.popup.gap
        // Where the popup opens, in pixels from the screen's top and right edges; -1 for next to the widget
        property int popupTop: -1
        property int popupRight: -1
        property int popupOpenDuration: theme.popup.openDuration
        property int popupCloseDuration: theme.popup.closeDuration
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 14
        property font noteTitleFont
        noteTitleFont.family: theme.popup.font.family
        noteTitleFont.pixelSize: 15
        noteTitleFont.weight: 600
        property font smallFont
        smallFont.family: theme.popup.font.family
        smallFont.pixelSize: 12
        property int menuWidth: 190
        property color menuColor: popupColor
        property color menuOutlineColor: theme.colors.cardBorder
        property real menuRadius: 16
        property font menuFont: theme.menu.font
        property int menuOpenDuration: theme.menu.openDuration
    }

    component IconButton: Item {
        id: button

        property string glyph
        property string name
        property color glyphColor
        property color hoverColor
        property color idleColor: "transparent"
        property font glyphFont
        property int glyphSize: 14
        signal activated()

        implicitWidth: 30
        implicitHeight: 30
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: name
        Accessible.onPressAction: activated()
        Keys.onReturnPressed: activated()
        Keys.onSpacePressed: activated()

        Rectangle {
            anchors.fill: parent
            radius: buttonArea.pressed ? 11 : height / 2
            color: buttonArea.containsMouse || button.activeFocus ? button.hoverColor : button.idleColor
            Behavior on radius { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        }

        Text {
            anchors.centerIn: parent
            text: button.glyph
            textFormat: Text.PlainText
            color: button.glyphColor
            font.family: button.glyphFont.family
            font.weight: button.glyphFont.weight
            font.variableAxes: button.glyphFont.variableAxes
            font.pixelSize: button.glyphSize
        }

        MouseArea {
            id: buttonArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.activated()
        }
    }

    component FelidButton: RecordButton {
        paletteSource: root.settings
        iconFamily: root.theme.popup.iconFont.family
    }

    component PageButton: Button {
        id: page
        required property int total
        required property string glyph
        required property bool selected
        readonly property color ink: selected ? root.settings.textOnAccentColor : root.settings.popupSecondaryTextColor
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumWidth: 0
        leftPadding: 12
        rightPadding: 8
        topPadding: 0
        bottomPadding: 0
        Accessible.role: Accessible.PageTab
        Accessible.selected: selected
        Accessible.name: text + " " + total
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        contentItem: RowLayout {
            spacing: 7
            Text {
                text: page.glyph
                font.family: root.theme.popup.iconFont.family
                font.pixelSize: 18
                color: page.ink
            }
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: page.text
                font.family: root.settings.popupFont.family
                font.pixelSize: 14
                font.weight: Font.DemiBold
                color: page.ink
                elide: Text.ElideRight
            }
            Rectangle {
                implicitWidth: Math.max(21, badge.implicitWidth + 10)
                implicitHeight: 20
                radius: 10
                color: Qt.alpha(page.ink, 0.13)
                Text {
                    id: badge
                    anchors.centerIn: parent
                    text: page.total
                    color: page.ink
                    font: root.settings.smallFont
                }
            }
        }
        background: Rectangle {
            radius: page.down ? 11 : height / 2
            color: page.selected ? root.settings.accentColor : page.hovered ? root.settings.tonalColor : "transparent"
            border.width: page.visualFocus ? 2 : 0
            border.color: page.ink
            Behavior on radius { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
        }
    }

    component ViewTab: Button {
        id: tab
        required property bool useList
        readonly property bool selected: root.listMode === useList
        Layout.fillWidth: true
        Layout.fillHeight: true
        leftPadding: 0
        rightPadding: 0
        topPadding: 0
        bottomPadding: 0
        Accessible.name: ColorSchemes.translate(useList ? "common.list" : "common.grid")
        Accessible.selected: selected
        InternalToolTip {
            theme: root.theme
            requested: tab.hovered || tab.visualFocus
            delay: 500
            text: tab.Accessible.name
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        onClicked: {
            root.closeNoteMenus()
            if (!selected)
                NotesStore.setListMode(useList)
        }
        contentItem: Text {
            text: tab.useList ? "\ue8ef" : "\ue9b0"
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            font.family: root.theme.popup.iconFont.family
            font.pixelSize: 17
            color: tab.selected ? root.settings.popupTextColor : root.settings.popupSecondaryTextColor
        }
        background: Rectangle {
            radius: height / 2
            color: tab.selected ? root.settings.tonalColor : tab.hovered ? root.settings.popupHoverColor : "transparent"
            border.width: tab.visualFocus ? 1 : 0
            border.color: root.settings.popupTextColor
        }
    }

    component WidgetMenu: RecordMenu {
        settings: root.settings
        outlineColor: root.settings.menuOutlineColor
    }

    component FelidMenuItem: RecordMenu.Entry {
        settings: root.settings
    }

    component NoteColorChoice: FelidMenuItem {
        id: choice

        required property string colorKey
        showsSelection: true
        selected: noteMenu.colorKey === colorKey
        onTriggered: {
            const uid = noteMenu.uid
            colorMenu.dismiss()
            NotesStore.setColor(uid, colorKey)
        }

        contentItem: RowLayout {
            spacing: 8

            Rectangle {
                implicitWidth: 14
                implicitHeight: 14
                radius: height / 2
                color: choice.colorKey === "" ? root.settings.cardColor : root.noteColor(choice.colorKey)
            }

            Text {
                Layout.fillWidth: true
                text: choice.text
                textFormat: Text.PlainText
                font: choice.font
                color: root.settings.popupTextColor
                elide: Text.ElideRight
            }
        }
    }

    component FelidMenuDivider: RecordMenu.Divider {
        accentColor: root.settings.accentColor
    }

    component TextMenuHandlers: SelectionMenuHandler {
        onMenuRequested: p => {
            const field = input ?? edit
            if (!root.editing || !field.visible)
                return
            if (edit?.readOnly) {
                readTextMenu.field = edit
                root.openTextMenu(readTextMenu, field, p)
            } else {
                textMenu.input = input
                textMenu.edit = edit
                root.openTextMenu(textMenu, field, p)
            }
        }
    }

    component ReadingText: TextEdit {
        id: readingArea

        readOnly: true
        selectByMouse: true
        persistentSelection: readTextMenu.field === readingArea
        selectionColor: root.settings.accentColor
        selectedTextColor: root.settings.textOnAccentColor
        textFormat: TextEdit.PlainText
        wrapMode: TextEdit.Wrap
        renderType: TextEdit.NativeRendering
        color: root.settings.popupTextColor
        font: root.settings.popupFont

        TextMenuHandlers { edit: readingArea }
    }

    required property BarBase bar
    readonly property Theme theme: bar.theme
    readonly property Themes.FelidbarTheme popupAppearance: theme as Themes.FelidbarTheme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    property bool tasksSelected: false
    readonly property int count: NotesStore.count
    readonly property string taskSummary: tasks.overdueCount > 0
        ? ColorSchemes.translate("tasks.openOverdue").arg(tasks.openCount).arg(tasks.overdueCount)
        : ColorSchemes.translate("tasks.tasksOpen").arg(tasks.openCount)

    function selectPage(showTasks: bool) {
        if (tasksSelected !== showTasks) {
            closeNoteMenus()
            textMenu.close()
            readTextMenu.close()
            pendingDeleteUid = ""
            tasks.closeTaskMenus()
            tasks.dismissDelete()
            if (!showTasks)
                tasks.commitEdit()
            tasksSelected = showTasks
            if (popup.visible)
                (showTasks ? tasksTab : notesTab).forceActiveFocus(Qt.OtherFocusReason)
        }
        if (!showTasks)
            contentLoader.active = true
    }

    function openPage(showTasks: bool) {
        const same = tasksSelected === showTasks
        selectPage(showTasks)
        if (!popup.visible || same)
            togglePopup()
    }

    readonly property bool configuredCount: bar.widgetText.Notes
    property bool showCount: configuredCount
    onConfiguredCountChanged: showCount = configuredCount
    readonly property bool listMode: NotesStore.listMode
    onListModeChanged: popup.view?.listView.positionViewAtBeginning()
    // The note open in this bar's editor, or "" while the list shows
    property string editingUid: ""
    readonly property bool editing: editingUid !== ""
    readonly property bool editingForm: editing && !reading
    property bool creatingNote: false
    property bool reading: false
    property string readingText: ""
    readonly property int readingBreak: readingText.indexOf("\n")
    // The open note's last change, read again from the store whenever the notes change.
    property real editingUpdated: 0
    property string editingColor: ""
    property bool editingPinned: false
    readonly property color paperTone: noteColor(editingColor).a > 0 ? noteColor(editingColor) : settings.accentColor
    readonly property color paperInk: popupAppearance?.adjustContrast(paperTone,
        Qt.tint(settings.popupColor, Qt.alpha(paperTone, 0.21)), settings.popupTextColor) ?? settings.popupTextColor
    property string pendingDeleteUid: ""
    NotesAndTasksPanelMetrics { id: panelStyle; panelHeight: 520 + popup.composerExtra }

    TextEdit {
        id: copyBuffer
        visible: false
        textFormat: TextEdit.PlainText
    }

    function refreshEditing() {
        const n = editing ? NotesStore.note(editingUid) : null
        if (editing && !n) {
            // Removed on another bar
            closeEditor()
            return
        }
        if (reading)
            readingText = n?.text ?? ""
        editingUpdated = n?.updated ?? 0
        editingColor = n?.colorKey ?? ""
        editingPinned = n?.pinned ?? false
    }

    function noteLines(text: string): list<string> {
        return text.split("\n").map(line => line.trim()).filter(line => line !== "")
    }

    function copyNote(uid: string) {
        const note = NotesStore.note(uid)
        if (!note)
            return
        copyBuffer.text = note.text
        copyBuffer.selectAll()
        copyBuffer.copy()
    }

    function formatDate(ms: real): string {
        return Qt.locale(settings.dateLocale).toString(new Date(ms), settings.dateFormat)
    }

    property date boardDate: new Date()
    function cardDate(ms: real): string {
        if (settings.dateFormat !== "d MMM, HH:mm")
            return formatDate(ms)
        const date = new Date(ms)
        const locale = Qt.locale(settings.dateLocale)
        const yesterday = new Date(boardDate.getFullYear(), boardDate.getMonth(), boardDate.getDate() - 1)
        const day = date.toDateString()
        if (day === boardDate.toDateString() || day === yesterday.toDateString())
            return ColorSchemes.translate(day === boardDate.toDateString() ? "common.today" : "notes.yesterday")
                + ", " + locale.toString(date, "HH:mm")
        return locale.toString(date, "d MMM")
    }

    function noteColor(key: string): color {
        switch (key) {
        case "lavender": return settings.accentColor
        case "pink": return settings.popupCriticalColor
        case "green": return settings.popupSuccessColor
        case "yellow": return theme.colors.warning
        default: return "transparent"
        }
    }

    function openReader(uid: string) {
        activatePopup()
        closeEditor()
        reading = true
        editingUid = uid
        refreshEditing()
    }

    function openEditor(uid: string) {
        const n = NotesStore.note(uid)
        if (!n)
            return
        activatePopup()
        closeEditor()
        loadingEditor = true
        const separator = n.text.indexOf("\n")
        const titleEditor = popup.view.titleField
        const editor = popup.view.bodyField
        titleEditor.text = separator < 0 ? n.text : n.text.slice(0, separator)
        editor.text = separator < 0 ? "" : n.text.slice(separator + 1)
        editor.cursorPosition = editor.length
        loadingEditor = false
        editingUid = uid
        refreshEditing()
        Qt.callLater(focusTitle)
    }

    function activatePopup() {
        selectPage(false)
        pendingDeleteUid = ""
        popup.hoverPreview?.dismissForClick(popup)
        if (!popup.visible) {
            placePopup()
            popup.open()
        }
    }

    function focusTitle() {
        if (popup.visible && !tasksSelected && editingForm)
            popup.view.titleField.forceActiveFocus()
    }

    // Keep the existing title/body layout, but update the shared note as the user types.
    property bool loadingEditor: false

    function updateNote() {
        if (loadingEditor || !editingForm || !popup.view)
            return
        const body = popup.view.bodyField.text
        NotesStore.update(editingUid, popup.view.titleField.text + (body.length ? "\n" + body : ""))
    }

    function closeEditor() {
        if (!editing)
            return
        textMenu.close()
        readTextMenu.close()
        const uid = editingUid
        const edited = editingForm
        pendingDeleteUid = ""
        editingColor = ""
        editingPinned = false
        editingUid = ""
        creatingNote = false
        reading = false
        readingText = ""
        popup.view?.titleField.clear()
        popup.view?.bodyField.clear()
        if (edited && NotesStore.note(uid)?.text.trim() === "")
            NotesStore.remove(uid)
    }

    function newNote() {
        closeEditor()
        openEditor(NotesStore.add(""))
        creatingNote = true
    }

    function saveEditor() {
        closeEditor()
        NotesStore.save()
    }

    function removeNote(uid: string) {
        if (uid === editingUid)
            closeEditor()
        NotesStore.remove(uid)
    }

    function confirmRemove(uid: string) {
        if (NotesStore.note(uid))
            pendingDeleteUid = uid
    }

    function openNoteMenu(uid: string, anchor: Item, x: real, y: real) {
        const toggled = (noteMenu.visible || colorMenu.visible) && noteMenu.uid === uid
        closeNoteMenus()
        if (toggled)
            return
        const note = NotesStore.note(uid)
        if (!note)
            return
        noteMenu.uid = uid
        noteMenu.pinned = note.pinned
        noteMenu.colorKey = noteColor(note.colorKey).a > 0 ? note.colorKey : ""
        noteMenu.openInPanel(surface, anchor, x, y + 4, y - 4)
    }

    function closeNoteMenus() {
        colorMenu.close()
        noteMenu.close()
    }

    function openTextMenu(menu: WidgetMenu, field: Item, at: point) {
        field.forceActiveFocus()
        const p = field.mapToItem(surface, at.x, at.y)
        menu.openInPanel(surface, surface, p.x + 4, p.y + 8, p.y - 6)
    }

    function placePopup() {
        panelStyle.place(popup, root)
    }

    function togglePopup() {
        if (!tasksSelected)
            contentLoader.active = true
        panelStyle.toggle(popup, root)
    }

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: ColorSchemes.translate("notes.accessibleSummary").arg(count) + " · " + taskSummary
    Accessible.expanded: popup.visible
    Accessible.onPressAction: togglePopup()
    Keys.onReturnPressed: togglePopup()
    Keys.onEnterPressed: togglePopup()
    Keys.onSpacePressed: togglePopup()

    // Every copy of the widget names the same file, so the store reads it once
    Component.onCompleted: NotesStore.use(settings.file)
    Connections {
        target: root.settings
        function onFileChanged() { NotesStore.use(root.settings.file) }
    }

    // The popup is a separate window, so hide it when the widget is destroyed
    Component.onDestruction: {
        closeEditor()
        popup.hide()
    }

    Hotkey {
        keys: root.settings.hotkey
        onActivated: root.openPage(false)
    }

    Hotkey {
        keys: root.settings.taskHotkey
        onActivated: root.openPage(true)
    }

    Hotkey {
        keys: root.settings.newNoteHotkey
        onActivated: root.newNote()
    }

    // The open note changed, moved or was removed, here or on another bar
    Connections {
        target: NotesStore.notes
        enabled: root.editing
        function onDataChanged() { root.refreshEditing() }
        function onRowsMoved() { root.refreshEditing() }
        function onRowsRemoved() { root.refreshEditing() }
    }

    // Hides the popup with the bar, and keeps it next to the widget when the bar moves or the popup grows
    Connections {
        target: root.Window.window
        function onVisibleChanged() {
            if (!root.Window.window?.visible)
                popup.hide()
        }
        function onXChanged() { if (popup.visible) root.placePopup() }
        function onYChanged() { if (popup.visible) root.placePopup() }
    }

    Row {
        id: row

        height: parent.height
        spacing: 6

        Text {
            id: noteIcon

            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 2
            text: root.settings.icons.note
            textFormat: Text.PlainText
            color: noteHover.color
            font.family: root.settings.iconFont.family
            font.weight: root.settings.iconFont.weight
            font.variableAxes: root.settings.iconFont.variableAxes
            font.pixelSize: root.settings.iconSize

            BarIconHover {
                id: noteHover
                theme: root.theme
                baseColor: root.settings.textColor
                hovered: area.containsMouse
            }
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.showCount && text !== "" && !(root.settings.hideEmptyLabel && root.count === 0)
            text: root.settings.label === "{count}"
                ? (root.count === 1 ? ColorSchemes.translate("notes.value1Note") : ColorSchemes.translate("notes.count").arg(root.count))
                : root.settings.label.replace("{count}", root.count)
            textFormat: Text.PlainText
            color: noteHover.color
            font: root.settings.font
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton)
                root.togglePopup()
            else
                root.showCount = !root.showCount
        }
    }

    BarInfoToolTip {
        bar: root.bar
        anchorItem: noteIcon
        hoverRequested: root.settings.tooltip && area.containsMouse && !area.pressed && !popup.visible
        tonalDetail: true
        badgeTone: tasks.overdueCount ? root.theme.colors.warning : root.settings.pinnedAccent
        text: root.count === 1 ? ColorSchemes.translate("notes.value1Note") : ColorSchemes.translate("notes.count").arg(root.count)
        detail: root.taskSummary
    }

    HoverHandler { id: triggerHover }

    MovableBackdropPopup {
        id: popup
        readonly property NotesView view: contentLoader.item as NotesView
        dragHandle: grip
        property int composerExtra: root.tasksSelected && tasks.expanded ? 44 : 0
        Behavior on composerExtra {
            enabled: popup.visible
            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
        }
        property Layouts.PopupHoverPreview hoverPreview
        Component.onCompleted: Qt.callLater(() => {
            const watchingBar = root.bar as Layouts.PopupWatchingBar
            hoverPreview = watchingBar?.watchPopup(popup, () => root.togglePopup(),
                () => triggerHover.hovered, () => panelHover.hovered, null) ?? null
        })

        property real reveal: 0

        title: ColorSchemes.translate("records.title")
        width: panelStyle.fitWidth(root.Screen.width, root.settings.popupWidth)
        height: panelStyle.fitHeight(popup.monitorHeight, root.bar.height, root.settings.popupGap)
        anchor: root
        font: root.settings.popupFont
        theme: root.theme
        backdropItem: surface
        enter: NumberAnimation { target: popup; property: "reveal"; to: 1; duration: root.settings.popupOpenDuration; easing.type: Easing.OutCubic }
        exit: NumberAnimation { target: popup; property: "reveal"; to: 0; duration: root.settings.popupCloseDuration; easing.type: Easing.InCubic }
        onHeightChanged: { if (visible) root.placePopup() }
        onVisibleChanged: {
            if (visible) {
                root.boardDate = new Date()
            } else {
                tasks.resetPanel()
                root.closeEditor()
                reveal = 0
                root.pendingDeleteUid = ""
                root.closeNoteMenus()
                textMenu.close()
                readTextMenu.close()
            }
        }

        PanelSurface {
            id: surface
            HoverHandler { id: panelHover }

            anchors.fill: parent
            radius: root.popupAppearance?.popupCornerRadius ?? root.settings.popupRadius
            border.width: root.popupAppearance?.popupOutline ? 1 : 0
            border.color: root.theme.popup.border
            color: ColorSchemes.popupSurface(root.settings.popupColor)
            progress: popup.reveal

            // Keep the drag target behind the tabs, controls and scrollable content.
            Item {
                id: grip
                anchors.fill: parent
            }

            RowLayout {
                id: header
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: panelStyle.margin
                height: 40
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    color: root.settings.cardColor
                    radius: height / 2
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 3
                        uniformCellSizes: true
                        spacing: 2
                        PageButton {
                            id: notesTab
                            text: ColorSchemes.translate("notes.title")
                            glyph: "\ue873"
                            total: root.count
                            selected: !root.tasksSelected
                            onClicked: root.selectPage(false)
                        }
                        PageButton {
                            id: tasksTab
                            text: ColorSchemes.translate("tasks.title")
                            glyph: "\ue6b1"
                            total: tasks.openCount
                            selected: root.tasksSelected
                            onClicked: root.selectPage(true)
                        }
                    }
                }
                PopupPinButton { panelWindow: popup }
            }

            TasksPage {
                id: tasks
                anchors.fill: contentLoader
                theme: root.theme
                visible: root.tasksSelected
                panelVisible: popup.visible
                composerExtra: popup.composerExtra
            }

            PanelContentLoader {
                id: contentLoader
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: header.bottom
                anchors.bottom: parent.bottom
                anchors.margins: panelStyle.margin
                anchors.topMargin: panelStyle.gap
                visible: !root.tasksSelected
                panelVisible: popup.visible && !root.tasksSelected
                retain: root.editing
                sourceComponent: NotesView {}
            }

            component NotesView: ColumnLayout {
                readonly property alias listView: notesList
                readonly property alias titleField: titleEditor
                readonly property alias bodyField: editor
                spacing: panelStyle.gap

                RowLayout {
                    Layout.fillWidth: true
                    visible: root.editing
                    Layout.preferredHeight: 32
                    spacing: panelStyle.gap

                    IconButton {
                        visible: root.editing
                        glyph: root.settings.icons.back
                        name: ColorSchemes.translate("notes.backToNotes")
                        glyphColor: root.settings.accentColor
                        idleColor: root.settings.cardColor
                        hoverColor: root.settings.popupHoverColor
                        glyphFont: root.theme.popup.iconFont
                        onActivated: root.closeEditor()
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.creatingNote ? ColorSchemes.translate("notes.newNote")
                            : root.reading ? ColorSchemes.translate("notes.preview") : ColorSchemes.translate("notes.editNote")
                        color: root.settings.popupTextColor
                        font: root.settings.noteTitleFont
                        elide: Text.ElideRight
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: !root.editing
                    Layout.preferredHeight: 32
                    Text {
                        Layout.fillWidth: true
                        Layout.leftMargin: 3
                        text: root.count === 0 ? "" : notesList.firstVisiblePinned ? ColorSchemes.translate("common.pinnedGroup") : ColorSchemes.translate("common.recent")
                        color: root.settings.popupTextColor
                        font.family: root.settings.smallFont.family
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    Rectangle {
                        implicitWidth: 78
                        implicitHeight: 32
                        radius: height / 2
                        color: root.settings.cardColor
                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 3
                            uniformCellSizes: true
                            spacing: 2
                            ViewTab { useList: true }
                            ViewTab { useList: false }
                        }
                    }
                }

                RecordStatus {
                    store: NotesStore
                    color: root.settings.popupCriticalColor
                    font: root.settings.smallFont
                }

                // The notes board
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    implicitHeight: emptyMessage.implicitHeight + 42
                    radius: root.settings.cardRadius
                    color: root.settings.cardColor
                    visible: !root.editing && root.count === 0

                    RecordEmpty {
                        id: emptyMessage
                        paletteSource: root.settings
                        anchors.centerIn: parent
                        width: parent.width - 32
                        text: ColorSchemes.translate("notes.aSpaceForYourIdeasCreate")
                    }
                }

                ListView {
                    id: notesList

                    // Start a fresh row at the section boundary, even for an odd pinned count.
                    readonly property int columns: root.listMode ? 1 : 2
                    readonly property int pins: NotesStore.pinnedCount
                    readonly property int pinnedRows: Math.ceil(pins / columns)
                    readonly property bool firstVisiblePinned: pins > 0
                        && (pins === root.count || contentY - originY < pinnedRows * (root.listMode ? panelStyle.listRowHeight : 104))
                    // A pin move changes the item at an index without changing the row count.
                    property int orderRevision: 0
                    Connections {
                        target: NotesStore.notes
                        function onRowsMoved() { notesList.orderRevision++ }
                    }
                    function recordAt(index: int, revision: int): var {
                        return index < root.count ? NotesStore.notes.get(index) : null
                    }
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                    visible: !root.editing && root.count > 0
                    clip: true
                    interactive: contentHeight > height
                    boundsBehavior: Flickable.StopAtBounds
                    model: pinnedRows + Math.ceil((root.count - pins) / columns)
                    onMovementStarted: root.closeNoteMenus()
                    delegate: Column {
                        id: boardRow
                        required property int index
                        readonly property bool pinned: index < notesList.pinnedRows
                        readonly property int first: pinned ? index * notesList.columns
                            : notesList.pins + (index - notesList.pinnedRows) * notesList.columns
                        width: ListView.view.width

                        RowLayout {
                            visible: boardRow.index > 0 && boardRow.index === notesList.pinnedRows
                            x: 3
                            width: parent.width - 6
                            height: 22
                            spacing: 7

                            Rectangle {
                                implicitWidth: 5
                                implicitHeight: 5
                                radius: 2.5
                                color: sectionTitle.color
                            }
                            Text {
                                id: sectionTitle
                                text: ColorSchemes.translate(boardRow.pinned ? "common.pinnedGroup" : "common.recent")
                                color: root.settings.popupSecondaryTextColor
                                font.family: root.settings.smallFont.family
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 1
                                color: Qt.alpha(root.settings.popupSecondaryTextColor, 0.22)
                            }
                        }
                        Row {
                            spacing: panelStyle.gap
                            Repeater {
                                model: {
                                    const start = boardRow.first
                                    const end = Math.min(root.count, boardRow.pinned ? notesList.pins : root.count)
                                    if (start < 0 || start >= end)
                                        return []
                                    return notesList.columns === 2 && start + 1 < end ? [start, start + 1] : [start]
                                }
                                delegate: noteDelegate
                            }
                        }
                    }
                }

                Component {
                    id: noteDelegate
                    Item {
                        id: entry

                        required property int modelData
                        readonly property var record: notesList.recordAt(modelData, notesList.orderRevision)
                        readonly property string uid: record?.uid ?? ""
                        readonly property bool pinned: record?.pinned ?? false
                        readonly property list<string> lines: root.noteLines(record?.text ?? "")
                        readonly property string titleText: lines[0] ?? ColorSchemes.translate("notes.emptyNote")
                        readonly property string rest: lines.slice(1).join("\n")
                        readonly property color customColor: root.noteColor(record?.colorKey ?? "")
                        readonly property bool gridCard: !root.listMode
                        readonly property bool hasColor: customColor.a > 0
                        readonly property bool hasPreview: rest !== "" && root.settings.previewLines > 0
                        width: !gridCard || (pinned && notesList.pins === 1) ? notesList.width : Math.floor((notesList.width - panelStyle.gap) / 2)
                        height: gridCard ? 104 : panelStyle.listRowHeight

                        Rectangle {
                            id: card

                            anchors.fill: parent
                            anchors.topMargin: entry.gridCard ? 3 : 2
                            anchors.bottomMargin: anchors.topMargin
                            radius: root.settings.cardRadius
                            color: Qt.tint(root.settings.popupColor,
                                Qt.alpha(entry.hasColor ? entry.customColor : root.settings.accentColor,
                                    (entry.hasColor || entry.pinned ? 0.14 : 0.065) + (cardHover.hovered ? 0.07 : 0)))
                            Behavior on color { ColorAnimation { duration: 130 } }

                            HoverHandler {
                                id: cardHover

                                cursorShape: Qt.PointingHandCursor
                            }

                            MouseArea {
                                id: noteArea
                                anchors.fill: parent
                                activeFocusOnTab: true
                                Accessible.role: Accessible.Button
                                Accessible.name: entry.pinned ? ColorSchemes.translate("notes.pinnedNote").arg(entry.titleText) : entry.titleText
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onClicked: mouse => {
                                    if (mouse.button === Qt.RightButton)
                                        root.openNoteMenu(entry.uid, card, mouse.x, mouse.y)
                                    else
                                        root.openReader(entry.uid)
                                }
                                onPressAndHold: mouse => root.openNoteMenu(entry.uid, card, mouse.x, mouse.y)
                                Keys.onPressed: event => {
                                    if (event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && event.modifiers === Qt.ShiftModifier)) {
                                        event.accepted = true
                                        root.openNoteMenu(entry.uid, card, panelStyle.cardPadding, height / 2)
                                    }
                                }
                                Accessible.onPressAction: root.openReader(entry.uid)
                                Keys.onReturnPressed: root.openReader(entry.uid)
                                Keys.onSpacePressed: root.openReader(entry.uid)
                            }
                            border.width: noteArea.activeFocus ? 2 : 0
                            border.color: root.settings.accentColor

                            RowLayout {
                                id: titleRow
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: panelStyle.cardPadding
                                anchors.topMargin: entry.gridCard ? 9 : entry.hasPreview ? 4 : (card.height - height) / 2
                                anchors.rightMargin: !entry.gridCard && !entry.hasPreview ? stamp.width + 18 : panelStyle.cardPadding
                                spacing: 6
                                Rectangle {
                                    visible: entry.pinned
                                    implicitWidth: 20
                                    implicitHeight: 20
                                    radius: 7
                                    color: Qt.alpha(root.settings.pinnedAccent, 0.14)
                                    Text {
                                        anchors.centerIn: parent
                                        text: "\uf10d"
                                        font.family: root.theme.popup.iconFont.family
                                        font.pixelSize: 15
                                        color: root.settings.pinnedAccent
                                    }
                                }
                                Text {
                                    Layout.fillWidth: true
                                    Layout.minimumWidth: 0
                                    text: entry.titleText
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    color: root.settings.popupTextColor
                                    font: root.settings.noteTitleFont
                                }

                            }

                            Text {
                                visible: entry.hasPreview
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: titleRow.bottom
                                anchors.margins: panelStyle.cardPadding
                                anchors.topMargin: entry.gridCard ? 5 : 1
                                anchors.rightMargin: entry.gridCard ? panelStyle.cardPadding : stamp.width + 18
                                text: entry.rest.replace(/\s+/g, " ")
                                textFormat: Text.PlainText
                                wrapMode: entry.gridCard ? Text.Wrap : Text.NoWrap
                                elide: Text.ElideRight
                                maximumLineCount: entry.gridCard ? Math.min(2, root.settings.previewLines) : 1
                                color: root.settings.popupSecondaryTextColor
                                font: entry.gridCard ? root.settings.popupFont : root.settings.smallFont
                            }

                            Text {
                                id: stamp
                                anchors.left: entry.gridCard ? parent.left : undefined
                                anchors.right: entry.gridCard ? undefined : parent.right
                                anchors.bottom: parent.bottom
                                anchors.margins: panelStyle.cardPadding
                                anchors.bottomMargin: entry.gridCard ? 7 : entry.hasPreview ? 6 : (card.height - height) / 2
                                text: root.cardDate(entry.record?.updated ?? 0)
                                color: root.settings.popupSecondaryTextColor
                                font: root.settings.smallFont
                            }
                        }
                    }
                }

                Rectangle {
                    visible: !root.editing
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Qt.alpha(root.settings.popupSecondaryTextColor, 0.18)
                }

                RowLayout {
                    visible: !root.editing && !root.pendingDeleteUid
                    Layout.fillWidth: true
                    Layout.preferredHeight: panelStyle.controlHeight
                    Text {
                        Layout.fillWidth: true
                        Layout.leftMargin: 3
                        text: ColorSchemes.translate("notes.pinnedCount").arg(NotesStore.pinnedCount)
                        color: root.settings.popupSecondaryTextColor
                        font: root.settings.popupFont
                    }
                    FelidButton {
                        text: ColorSchemes.translate("notes.newNote")
                        leadingGlyph: "\ue145"
                        filled: true
                        Layout.preferredHeight: panelStyle.controlHeight
                        onClicked: root.newNote()
                    }
                }

                ScrollView {
                    id: readerScroll

                    visible: root.editing && root.reading
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                    clip: true
                    contentWidth: availableWidth
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    ScrollBar.vertical: ThemedScrollBar { ink: root.settings.popupSecondaryTextColor }

                    onVisibleChanged: {
                        const flickable = contentItem as Flickable
                        if (visible && flickable)
                            flickable.contentY = flickable.originY
                    }

                    background: Rectangle {
                        radius: Math.min(20, root.settings.popupRadius)
                        color: Qt.tint(root.settings.popupColor, Qt.alpha(root.paperTone, 0.065))
                    }

                    Column {
                        id: readerColumn

                        width: readerScroll.availableWidth
                        padding: 16
                        rightPadding: padding + panelStyle.scrollGutter
                        spacing: 14

                        RowLayout {
                            width: readerColumn.width - readerColumn.leftPadding - readerColumn.rightPadding
                            spacing: 9
                            Rectangle {
                                Layout.alignment: Qt.AlignTop
                                implicitWidth: 30
                                implicitHeight: 30
                                radius: 10
                                color: Qt.alpha(root.paperTone, 0.15)
                                Text {
                                    anchors.centerIn: parent
                                    text: root.editingPinned ? "\uf10d" : "\ue873"
                                    font.family: root.theme.popup.iconFont.family
                                    font.pixelSize: 18
                                    color: root.paperInk
                                    Accessible.name: root.editingPinned ? ColorSchemes.translate("common.pinned") : ""
                                }
                            }
                            ReadingText {
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                text: root.readingBreak < 0 ? root.readingText : root.readingText.slice(0, root.readingBreak)
                                font.family: root.settings.noteTitleFont.family
                                font.pixelSize: 19
                                font.weight: Font.DemiBold
                            }
                        }

                        Rectangle {
                            width: readerColumn.width - readerColumn.leftPadding - readerColumn.rightPadding
                            visible: root.readingBreak >= 0
                            height: 1
                            color: Qt.alpha(root.paperTone, 0.24)
                        }
                        ReadingText {
                            width: readerColumn.width - readerColumn.leftPadding - readerColumn.rightPadding
                            visible: text !== ""
                            text: root.readingBreak < 0 ? "" : root.readingText.slice(root.readingBreak + 1)
                        }
                    }
                }

                TextField {
                    id: titleEditor

                    Layout.fillWidth: true
                    Layout.preferredHeight: 56
                    visible: root.editingForm
                    placeholderText: ColorSchemes.translate("notes.giveYourNoteATitle")
                    color: root.settings.popupTextColor
                    placeholderTextColor: root.settings.popupSecondaryTextColor
                    font.family: root.settings.noteTitleFont.family
                    font.pixelSize: 18
                    font.weight: Font.DemiBold
                    renderType: TextInput.NativeRendering
                    leftPadding: 46
                    rightPadding: 16
                    topPadding: 0
                    bottomPadding: 0
                    verticalAlignment: TextInput.AlignVCenter
                    onTextChanged: root.updateNote()
                    onAccepted: editor.forceActiveFocus()
                    selectByMouse: true
                    persistentSelection: textMenu.input === titleEditor
                    selectionColor: root.settings.accentColor
                    selectedTextColor: root.settings.textOnAccentColor
                    Accessible.name: ColorSchemes.translate("notes.noteTitle")
                    ContextMenu.menu: null

                    TextMenuHandlers { input: titleEditor }

                    background: Rectangle {
                        radius: Math.min(20, root.settings.popupRadius)
                        bottomLeftRadius: 6
                        bottomRightRadius: 6
                        color: Qt.tint(root.settings.popupColor, Qt.alpha(root.paperTone, titleEditor.activeFocus ? 0.18 : 0.105))
                        Behavior on color { ColorAnimation { duration: 140 } }
                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 15
                            anchors.verticalCenter: parent.verticalCenter
                            text: "\ue3c9"
                            font.family: root.theme.popup.iconFont.family
                            font.pixelSize: 20
                            color: root.paperInk
                        }
                    }
                }

                ScrollView {
                    id: editorScroll

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 0
                    Layout.preferredHeight: root.settings.editorHeight
                    Layout.topMargin: -3
                    visible: root.editingForm
                    clip: true
                    contentWidth: availableWidth
                    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                    ScrollBar.vertical: ThemedScrollBar { ink: root.settings.popupSecondaryTextColor }
                    background: Rectangle {
                        radius: Math.min(20, root.settings.popupRadius)
                        topLeftRadius: 6
                        topRightRadius: 6
                        color: Qt.tint(root.settings.popupColor, Qt.alpha(root.paperTone, editor.activeFocus ? 0.105 : 0.065))
                        Behavior on color { ColorAnimation { duration: 140 } }
                    }

                    RecordEditor {
                        id: editor
                        onTextChanged: root.updateNote()
                        paletteSource: root.settings

                        ContextMenu.menu: null
                        TextMenuHandlers { edit: editor }

                        leftPadding: 16
                        rightPadding: leftPadding + panelStyle.scrollGutter
                        topPadding: 12
                        bottomPadding: 12
                        width: editorScroll.availableWidth
                        height: Math.max(editorScroll.availableHeight, contentHeight + topPadding + bottomPadding)
                        verticalAlignment: Text.AlignTop
                        selectByMouse: true
                        persistentSelection: textMenu.edit === editor
                        placeholderText: ColorSchemes.translate("notes.writeYourNote")
                        placeholderTextColor: root.settings.popupSecondaryTextColor
                        background: Item {}
                        Accessible.name: ColorSchemes.translate("notes.noteContent")
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 5
                    Layout.preferredHeight: 26
                    visible: root.editing && !root.pendingDeleteUid
                    spacing: 5
                    Text {
                        text: root.creatingNote ? "\ue745" : "\ue8b5"
                        font.family: root.theme.popup.iconFont.family
                        font.pixelSize: 15
                        color: root.paperInk
                    }
                    Text {
                        Layout.fillWidth: true
                        readonly property int totalCharacters: root.reading ? root.readingText.length
                            : titleEditor.length + (editor.length > 0 ? editor.length + 1 : 0)
                        text: root.creatingNote ? ColorSchemes.translate("notes.draftCharacters").arg(totalCharacters)
                            : ColorSchemes.translate("notes.editedCharacters").arg(root.formatDate(root.editingUpdated)).arg(totalCharacters)
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: root.settings.popupSecondaryTextColor
                        font: root.settings.smallFont
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    visible: root.pendingDeleteUid !== ""
                    implicitHeight: confirmation.implicitHeight + 18
                    radius: root.settings.cardRadius
                    color: Qt.alpha(root.settings.popupCriticalColor, 0.12)
                    Text {
                        id: confirmation
                        anchors.centerIn: parent
                        width: parent.width - 24
                        text: visible ? ColorSchemes.translate("common.deleteConfirmation").arg(root.noteLines(NotesStore.note(root.pendingDeleteUid)?.text ?? "")[0]
                            ?? ColorSchemes.translate("notes.emptyNote")) : ""
                        textFormat: Text.PlainText
                        color: root.settings.popupTextColor
                        font: root.settings.popupFont
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                }

                RowLayout {
                    id: actions
                    readonly property bool deleting: root.pendingDeleteUid !== ""
                    readonly property bool viewing: root.reading && !deleting
                    visible: root.editing || deleting
                    Layout.fillWidth: true
                    uniformCellSizes: true
                    spacing: 8
                    FelidButton {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        text: ColorSchemes.translate(actions.viewing ? "common.delete" : actions.deleting ? "common.cancel" : "notes.backToNotes")
                        leadingGlyph: actions.viewing ? "\ue872" : actions.deleting ? "\ue5cd" : root.settings.icons.back
                        filled: actions.viewing
                        fillColor: Qt.tint(root.settings.popupColor, Qt.alpha(root.settings.popupCriticalColor, 0.13))
                        inkColor: root.popupAppearance?.adjustContrast(root.settings.popupCriticalColor,
                            fillColor, root.settings.popupTextColor) ?? root.settings.popupTextColor
                        onClicked: {
                            if (actions.deleting)
                                root.pendingDeleteUid = ""
                            else if (root.reading)
                                root.confirmRemove(root.editingUid)
                            else
                                root.closeEditor()
                        }
                    }
                    FelidButton {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 40
                        filled: true
                        fillColor: actions.deleting ? root.settings.popupCriticalColor : root.settings.accentColor
                        inkColor: actions.deleting ? (root.popupAppearance?.contrastingText(fillColor) ?? root.settings.textOnAccentColor)
                            : root.settings.textOnAccentColor
                        text: ColorSchemes.translate(actions.deleting ? "common.delete" : actions.viewing ? "common.edit" : "common.save")
                        leadingGlyph: actions.deleting ? "\ue872" : actions.viewing ? "\ue3c9" : "\ue5ca"
                        enabled: actions.deleting || actions.viewing || titleEditor.text.trim() !== "" || editor.text.trim() !== ""
                        onClicked: {
                            if (actions.deleting) {
                                const uid = root.pendingDeleteUid
                                root.pendingDeleteUid = ""
                                root.removeNote(uid)
                            } else if (root.reading)
                                root.openEditor(root.editingUid)
                            else
                                root.saveEditor()
                        }
                    }
                }
            }

            WidgetMenu {
                id: textMenu
                calendarSurface: true

                property TextInput input
                property TextEdit edit
                readonly property bool hasSelection: (input?.selectedText.length ?? edit?.selectedText.length ?? 0) > 0

                onClosed: {
                    input = null
                    edit = null
                }

                FelidMenuItem {
                    text: ColorSchemes.translate("common.undo")
                    enabled: textMenu.input?.canUndo ?? textMenu.edit?.canUndo ?? false
                    onTriggered: textMenu.input ? textMenu.input.undo() : textMenu.edit?.undo()
                }
                FelidMenuItem {
                    text: ColorSchemes.translate("common.redo")
                    enabled: textMenu.input?.canRedo ?? textMenu.edit?.canRedo ?? false
                    onTriggered: textMenu.input ? textMenu.input.redo() : textMenu.edit?.redo()
                }
                FelidMenuDivider {}
                FelidMenuItem {
                    text: ColorSchemes.translate("common.cut")
                    enabled: textMenu.hasSelection
                    onTriggered: textMenu.input ? textMenu.input.cut() : textMenu.edit?.cut()
                }
                FelidMenuItem {
                    text: ColorSchemes.translate("common.copy")
                    enabled: textMenu.hasSelection
                    onTriggered: textMenu.input ? textMenu.input.copy() : textMenu.edit?.copy()
                }
                FelidMenuItem {
                    text: ColorSchemes.translate("common.paste")
                    enabled: textMenu.input?.canPaste ?? textMenu.edit?.canPaste ?? false
                    onTriggered: textMenu.input ? textMenu.input.paste() : textMenu.edit?.paste()
                }
                FelidMenuDivider {}
                FelidMenuItem {
                    text: ColorSchemes.translate("common.selectAll")
                    enabled: (textMenu.input?.length ?? textMenu.edit?.length ?? 0) > 0
                    onTriggered: textMenu.input ? textMenu.input.selectAll() : textMenu.edit?.selectAll()
                }
            }

            WidgetMenu {
                id: readTextMenu
                calendarSurface: true

                property TextEdit field

                onClosed: field = null

                FelidMenuItem {
                    text: ColorSchemes.translate("common.copy")
                    enabled: (readTextMenu.field?.selectedText.length ?? 0) > 0
                    onTriggered: readTextMenu.field?.copy()
                }
                FelidMenuItem {
                    text: ColorSchemes.translate("common.selectAll")
                    enabled: (readTextMenu.field?.length ?? 0) > 0
                    onTriggered: readTextMenu.field?.selectAll()
                }
            }

            WidgetMenu {
                id: noteMenu
                calendarSurface: true

                property string uid: ""
                property bool pinned: false
                property string colorKey: ""

                closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
                cascade: false
                delegate: FelidMenuItem {}

                FelidMenuItem {
                    text: ColorSchemes.translate("common.edit")
                    onTriggered: {
                        const uid = noteMenu.uid
                        noteMenu.close()
                        root.openEditor(uid)
                    }
                }
                FelidMenuItem {
                    text: ColorSchemes.translate("common.copy")
                    onTriggered: {
                        const uid = noteMenu.uid
                        noteMenu.close()
                        root.copyNote(uid)
                    }
                }
                FelidMenuItem {
                    text: noteMenu.pinned ? ColorSchemes.translate("common.unpin") : ColorSchemes.translate("common.pinToTop")
                    onTriggered: {
                        const uid = noteMenu.uid
                        noteMenu.close()
                        NotesStore.togglePin(uid)
                    }
                }
                WidgetMenu {
                    id: colorMenu
                    calendarSurface: true

                    title: ColorSchemes.translate("notes.noteColor")
                    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

                    ItemDelegate {
                        id: colorBack

                        text: colorMenu.title
                        implicitHeight: 34
                        leftPadding: 12
                        rightPadding: 12
                        Accessible.name: ColorSchemes.translate("notes.backToTheNoteMenu")
                        onClicked: {
                            noteMenu.open()
                            colorMenu.close()
                        }

                        contentItem: RowLayout {
                            spacing: 5
                            Text {
                                text: "\ue5cb"
                                color: root.settings.accentColor
                                font.family: root.theme.popup.iconFont.family
                                font.pixelSize: 14
                            }
                            Text {
                                Layout.fillWidth: true
                                text: colorBack.text
                                textFormat: Text.PlainText
                                color: root.settings.accentColor
                                font: root.settings.smallFont
                            }
                        }

                        background: Rectangle {
                            radius: 10
                            color: colorBack.hovered || colorBack.visualFocus
                                ? root.settings.tonalColor : root.settings.cardColor
                        }
                    }

                    NoteColorChoice { text: ColorSchemes.translate("notes.noColor"); colorKey: "" }
                    NoteColorChoice { text: ColorSchemes.translate("notes.lavender"); colorKey: "lavender" }
                    NoteColorChoice { text: ColorSchemes.translate("notes.pink"); colorKey: "pink" }
                    NoteColorChoice { text: ColorSchemes.translate("notes.green"); colorKey: "green" }
                    NoteColorChoice { text: ColorSchemes.translate("notes.yellow"); colorKey: "yellow" }
                }
                FelidMenuDivider {}
                FelidMenuItem {
                    labelColor: root.settings.popupCriticalColor
                    text: ColorSchemes.translate("common.delete")
                    onTriggered: {
                        const uid = noteMenu.uid
                        noteMenu.close()
                        root.confirmRemove(uid)
                    }
                }
            }

        }
    }
}
