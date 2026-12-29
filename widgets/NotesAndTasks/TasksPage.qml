pragma ComponentBehavior: Bound

// The store stays connected while the shared panel unloads its task list.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb.Themes
import "../../components"
import "../../components/Records"
import "../../themes/ColorSchemes"

Item {
    id: root

    component Icons: QtObject {
        property string todo
        property string previous
        property string next
    }

    component Settings: QtObject {
        required property Theme theme

        // Use an explicit tasks file, or leave this empty to use the widget's DataFolder.
        property string file: ""
        // A toast once a day for tasks due today or tomorrow
        property bool reminders: true
        // How a due date other than yesterday, today or tomorrow is shown
        property string dateFormat: "d MMM"
        property string createdDateFormat: "d MMM, HH:mm"
        property string dateLocale: ColorSchemes.localeName
        property color overdueColor: theme.colors.warning
        readonly property Icons icons: Icons {
            todo: "\ue6b1"
            previous: "\ue5cb"
            next: "\ue5cc"
        }
        property color popupColor: theme.popup.background
        property color popupTextColor: theme.colors.text
        property color popupSecondaryTextColor: theme.colors.textSecondary
        property color popupTertiaryTextColor: theme.colors.textTertiary
        property color popupHoverColor: theme.colors.hover
        property color cardColor: Qt.tint(popupColor, Qt.alpha(accentColor, 0.10))
        property color taskCardColor: theme.colors.controlHover
        property color tonalColor: Qt.tint(popupColor, Qt.alpha(accentColor, 0.20))
        property color accentColor: theme.colors.accent
        // The Open and Completed buttons: the one that is on, and the other under the pointer
        property color viewHoverColor: Qt.tint(tonalColor, Qt.alpha(accentColor, 0.06))
        property color todayColor: theme.colors.accent
        property color textOnAccentColor: theme.colors.textOnAccent
        property color highColor: theme.colors.critical
        property color lowColor: theme.colors.warning
        readonly property bool lightSurface: 0.21 * popupColor.r + 0.72 * popupColor.g + 0.07 * popupColor.b > 0.5
        readonly property color overdueInk: lightSurface ? Qt.tint(overdueColor, Qt.alpha(popupTextColor, 0.70)) : overdueColor
        property int dateWidth: 100
        property real popupRadius: panelStyle.panelRadius
        property font popupFont
        popupFont.family: theme.popup.font.family
        popupFont.pixelSize: 14
        property font groupFont
        groupFont.family: theme.popup.font.family
        groupFont.pixelSize: 13
        groupFont.weight: 600
        property font smallFont
        smallFont.family: theme.popup.font.family
        smallFont.pixelSize: 12
        property int menuWidth: 190
        property color menuColor: popupColor
        property color menuBorderColor: theme.colors.cardBorder
        property color menuTextColor: theme.colors.text
        property real menuRadius: 16
        property font menuFont: theme.menu.font
        property int menuOpenDuration: theme.menu.openDuration
    }

    component FelidButton: RecordButton {
        paletteSource: root.settings
        iconFamily: root.theme.popup.iconFont.family
        topPadding: 7
        hoverColor: root.settings.viewHoverColor
        filled: checked
    }

    // A menu in the widget's look; it's drawn in the popup, so it can't show where it was last
    component WidgetMenu: RecordMenu {
        settings: root.settings
        outlineColor: root.settings.menuBorderColor
        palette.active.text: root.settings.menuTextColor
        palette.inactive.text: root.settings.menuTextColor
    }

    component TaskChip: Button {
        id: chip
        required property string glyph
        required property color tone
        required property RecordMenu options
        readonly property color ink: root.settings.lightSurface
            ? Qt.tint(tone, Qt.alpha(root.settings.popupTextColor, 0.56)) : tone
        Layout.fillWidth: true
        Layout.maximumWidth: 138
        Layout.minimumWidth: 0
        Layout.preferredHeight: 32
        horizontalPadding: 8
        verticalPadding: 0
        onClicked: options.openInPanel(surface, chip, 0, height + 4, -4)
        background: Rectangle {
            radius: height / 2
            color: Qt.alpha(chip.tone, chip.hovered || chip.options.visible ? 0.23 : 0.13)
            border.width: chip.visualFocus ? 1 : 0
            border.color: chip.ink
        }
        contentItem: RowLayout {
            spacing: 4
            Text {
                text: chip.glyph
                font.family: root.theme.popup.iconFont.family
                font.pixelSize: 17
                color: chip.ink
            }
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
                text: chip.text
                font: root.settings.groupFont
                color: chip.ink
            }
            Text {
                text: "\ue5cf"
                font.family: root.theme.popup.iconFont.family
                font.pixelSize: 16
                color: chip.ink
            }
        }
    }

    component CancelButton: FelidButton {
        text: ColorSchemes.translate("common.cancel")
    }

    component TaskTab: Button {
        id: segment

        property int count: -1
        required property string leadingGlyph
        readonly property color ink: checked ? root.settings.popupTextColor : root.settings.popupSecondaryTextColor
        Accessible.name: count < 0 ? text : text + " " + count
        Layout.fillWidth: true
        Layout.minimumWidth: 0
        Layout.preferredHeight: panelStyle.tabHeight
        leftPadding: 9
        rightPadding: 8
        topPadding: 0
        bottomPadding: 0
        checkable: true
        autoExclusive: true

        contentItem: RowLayout {
            spacing: 5
            Text {
                text: segment.leadingGlyph
                font.family: root.theme.popup.iconFont.family
                font.pixelSize: 16
                color: segment.ink
            }
            Text {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                elide: Text.ElideRight
                text: segment.text
                font: root.settings.groupFont
                color: segment.ink
            }
            Rectangle {
                visible: segment.count >= 0
                implicitHeight: 20
                implicitWidth: Math.max(22, countText.implicitWidth + 10)
                radius: height / 2
                color: Qt.alpha(segment.ink, segment.checked ? 0.14 : 0.09)
                Text {
                    id: countText
                    anchors.centerIn: parent
                    text: segment.count
                    color: segment.ink
                    font: root.settings.groupFont
                }
            }
        }

        background: Rectangle {
            radius: segment.down ? 10 : height / 2
            color: segment.checked || segment.hovered ? root.settings.tonalColor : "transparent"
            border.width: segment.visualFocus ? 1 : 0
            border.color: root.settings.accentColor
            Behavior on radius { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 140 } }
        }
    }

    component FelidMenuItem: RecordMenu.Entry {
        settings: root.settings
    }

    component FelidMenuDivider: RecordMenu.Divider {
        accentColor: root.settings.accentColor
    }

    component TaskSubmenu: WidgetMenu {
        id: submenu

        calendarSurface: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

        ItemDelegate {
            id: backAction

            text: submenu.title
            implicitHeight: 34
            leftPadding: 12
            rightPadding: 12
            Accessible.name: ColorSchemes.translate("tasks.backFrom").arg(text)
            onClicked: {
                taskMenu.open()
                submenu.close()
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
                    text: backAction.text
                    textFormat: Text.PlainText
                    color: root.settings.accentColor
                    font: root.settings.groupFont
                }
            }

            background: Rectangle {
                radius: 10
                color: backAction.hovered || backAction.visualFocus
                    ? root.settings.tonalColor : root.settings.cardColor
            }
        }
    }

    required property Theme theme
    readonly property Settings settings: Settings {
        theme: root.theme
    }

    readonly property int openCount: TodoStore.openCount
    readonly property int overdueCount: TodoStore.overdueCount
    required property bool panelVisible
    readonly property TasksView view: contentLoader.item as TasksView
    readonly property bool expanded: !!view?.quickField.expanded
    required property int composerExtra

    function resetPanel() {
        closeTaskMenus()
        expandedUids = []
        commitEdit()
        if (!hasInput)
            view?.quickField.resetInput()
        pickingNew = false
        pickingUid = ""
        dismissDelete()
    }

    // Track tasks rather than delegates: scrolling and grouping can recreate the rows.
    property list<string> expandedUids: []
    function toggleExpanded(uid: string) {
        expandedUids = expandedUids.includes(uid) ? expandedUids.filter(id => id !== uid) : expandedUids.concat(uid)
    }

    property string editingUid: ""
    property string editDraft: ""
    onEditingUidChanged: if (editingUid === "") editDraft = ""
    property bool pickingNew: false
    readonly property bool boardVisible: !pickingNew && pickingUid === ""
    readonly property bool taskOptionsVisible: !!(taskMenu?.visible || dueMenu?.visible || priorityMenu?.visible
        || newDueMenu?.visible || newPriorityMenu?.visible)
    property string pendingDeleteUid: ""
    property string pendingDeleteText: ""
    property bool pendingClearDone: false
    // The task whose date the calendar sets, or "" while the tasks show
    property string pickingUid: ""
    property string pickingDue: ""
    property string pickingText: ""
    property int pickerMonth: 0
    property int pickerYear: 0

    TextEdit {
        id: copyBuffer
        visible: false
        textFormat: TextEdit.PlainText
    }
    NotesAndTasksPanelMetrics { id: panelStyle }

    function dueLabel(due: string): string {
        if (due === TodoStore.today)
            return ColorSchemes.translate("common.today")
        if (due === TodoStore.tomorrow)
            return ColorSchemes.translate("tasks.tomorrow")
        if (due === TodoStore.yesterday)
            return ColorSchemes.translate("tasks.yesterday")
        return Qt.locale(settings.dateLocale).toString(TodoStore.toDate(due), settings.dateFormat)
    }

    function createdLabel(ms: real): string {
        return Qt.locale(settings.dateLocale).toString(new Date(ms), settings.createdDateFormat)
    }

    function singleLine(text: string): string {
        return text.replace(/\s+/g, " ")
    }

    function copyTask(uid: string) {
        const task = TodoStore.task(uid)
        if (!task)
            return
        copyBuffer.text = task.text
        copyBuffer.selectAll()
        copyBuffer.copy()
    }

    function groupTitle(group: string): string {
        return group === "overdue" ? ColorSchemes.translate("tasks.overdue") : group === "today" ? ColorSchemes.translate("common.today")
            : group === "upcoming" ? ColorSchemes.translate("tasks.upcoming") : ColorSchemes.translate("tasks.noDueDate")
    }

    // A new task is only submitted explicitly. An existing task commits when its editor closes.
    readonly property bool hasInput: !!(view?.quickField.text || view?.quickField.due || view?.quickField.priority)
    property Item activeEditor: null

    function cancelEdit() {
        editingUid = ""
        activeEditor = null
    }

    function commitEdit() {
        if (!editingUid)
            return
        const uid = editingUid
        const value = singleLine(editDraft).trim()
        cancelEdit()
        if (value && TodoStore.task(uid))
            TodoStore.setText(uid, value)
    }

    function confirmDelete(uid: string) {
        const task = TodoStore.task(uid)
        if (task === null)
            return
        pendingDeleteText = task.text
        pendingDeleteUid = uid
    }

    function dismissDelete() {
        pendingDeleteUid = ""
        pendingDeleteText = ""
        pendingClearDone = false
    }

    function deleteConfirmed() {
        const uid = pendingDeleteUid
        const clearDone = pendingClearDone
        if (clearDone || uid === editingUid)
            editingUid = ""
        dismissDelete()
        if (clearDone)
            TodoStore.clearDone()
        else if (uid !== "")
            TodoStore.remove(uid)
    }

    // Opens the task's menu at x, y in anchor, or above aboveY when it doesn't fit below; again for the same task closes it
    function openMenu(uid: string, anchor: Item, x: real, y: real, aboveY: real) {
        const toggled = taskOptionsVisible && taskMenu.uid === uid
        closeTaskMenus()
        if (toggled)
            return
        commitEdit()
        const t = TodoStore.task(uid)
        if (t === null)
            return
        taskMenu.uid = uid
        dueToday.checked = t.due === TodoStore.today
        dueTomorrow.checked = t.due === TodoStore.tomorrow
        duePick.checked = t.due !== "" && !dueToday.checked && !dueTomorrow.checked
        dueNone.checked = t.due === ""
        priorityHigh.checked = t.priority === 2
        priorityLow.checked = t.priority === 1
        priorityNone.checked = t.priority === 0
        taskMenu.openInPanel(surface, anchor, x, y, aboveY)
    }

    function closeTaskMenus() {
        newDueMenu?.close()
        newPriorityMenu?.close()
        dueMenu?.close()
        priorityMenu?.close()
        taskMenu?.close()
    }

    // Shows the calendar for a task, on the month of its date or this month
    function openPicker(uid: string) {
        const t = uid ? TodoStore.task(uid) : root.view.quickField
        if (t === null)
            return
        dismissDelete()
        commitEdit()
        pickingDue = t.due
        pickingText = singleLine(t.text) || ColorSchemes.translate("tasks.addATask")
        const shown = TodoStore.toDate(pickingDue !== "" ? pickingDue : TodoStore.today)
        pickerMonth = shown.getMonth()
        pickerYear = shown.getFullYear()
        pickingNew = !uid
        pickingUid = uid
    }

    function pickDate(year: int, month: int, day: int) {
        const due = TodoStore.dateKey(new Date(year, month, day))
        if (pickingNew)
            root.view.quickField.due = due
        else
            TodoStore.setDue(pickingUid, due)
        finishPicker()
    }

    function finishPicker() {
        pickingUid = ""
        if (pickingNew) {
            pickingNew = false
            root.view.quickField.forceActiveFocus()
        }
    }

    function shiftPickerMonth(step: int) {
        const d = new Date(pickerYear, pickerMonth + step, 1)
        pickerMonth = d.getMonth()
        pickerYear = d.getFullYear()
    }

    function openEditor(uid: string) {
        const task = TodoStore.task(uid)
        if (task === null || editingUid === uid)
            return
        closeTaskMenus()
        dismissDelete()
        commitEdit()
        editDraft = task.text
        editingUid = uid
    }

    Component.onCompleted: {
        TodoStore.reminders = settings.reminders
        TodoStore.use(settings.file)
    }

    Connections {
        target: root.settings
        function onFileChanged() { TodoStore.use(root.settings.file) }
        function onRemindersChanged() { TodoStore.reminders = root.settings.reminders }
    }

    component InlineTaskEditor: ColumnLayout {
        id: form
        Component.onCompleted: root.activeEditor = form
        spacing: panelStyle.gap

        ScrollView {
            Layout.fillWidth: true
            Layout.preferredHeight: 66
            contentWidth: availableWidth
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical: ThemedScrollBar { ink: root.settings.popupSecondaryTextColor }

            RecordEditor {
                id: editField
                paletteSource: root.settings

                text: root.editDraft
                onTextChanged: {
                    if (root.editingUid !== "" && text !== root.editDraft)
                        root.editDraft = text
                }
                leftPadding: 10
                rightPadding: 10
                topPadding: 7
                bottomPadding: 7
                Accessible.name: ColorSchemes.translate("tasks.editTaskText")

                background: Rectangle {
                    radius: panelStyle.cardRadius
                    color: root.settings.taskCardColor
                    border.width: editField.activeFocus ? 1 : 0
                    border.color: root.settings.accentColor
                }

                Component.onCompleted: Qt.callLater(() => {
                    if (visible) {
                        forceActiveFocus()
                        selectAll()
                    }
                })
                Keys.onShortcutOverride: event => event.accepted = event.key === Qt.Key_Escape
                Keys.onReturnPressed: root.commitEdit()
                Keys.onEnterPressed: root.commitEdit()
                Keys.onEscapePressed: root.cancelEdit()
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignRight
            spacing: panelStyle.gap

            CancelButton {
                Layout.preferredHeight: panelStyle.tabHeight
                onClicked: root.cancelEdit()
            }
            FelidButton {
                Layout.preferredHeight: panelStyle.tabHeight
                filled: true
                text: ColorSchemes.translate("common.save")
                enabled: root.editDraft.trim() !== ""
                onClicked: root.commitEdit()
            }
        }
    }

    // Both views share the task actions and the context menu.
    Component {
        id: taskRow
        TaskRow {
            controller: root
            opened: root.expandedUids.includes(uid)
            onToggleRequested: root.toggleExpanded(uid)
            metrics: panelStyle
            menu: taskMenu
            editor: inlineEditor
        }
    }

    Component {
        id: inlineEditor
        InlineTaskEditor {}
    }

    component CompletedHeader: Control {
        visible: TodoStore.doneCount > 0
        height: visible ? implicitHeight : 0
        leftPadding: 16
        rightPadding: 8
        topPadding: 4
        bottomPadding: 4

        contentItem: RowLayout {
            Text {
                Layout.fillWidth: true
                text: ColorSchemes.translate("tasks.completedCount").arg(TodoStore.doneCount)
                textFormat: Text.PlainText
                color: root.settings.popupSecondaryTextColor
                font: root.settings.groupFont
            }

            FelidButton {
                text: ColorSchemes.translate("common.clearAll")
                font: root.settings.smallFont
                onClicked: {
                    root.dismissDelete()
                    root.pendingClearDone = true
                }
            }
        }
    }

    component TaskList: ListView {
        property string emptyText

        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 0
        clip: true
        interactive: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        delegate: taskRow
        // A menu belongs to the row it opened from, which may scroll away
        onMovementStarted: root.closeTaskMenus()
        ScrollBar.vertical: ThemedScrollBar { ink: root.settings.popupSecondaryTextColor }

        RecordEmpty {
            paletteSource: root.settings
            width: parent.width
            topPadding: 30
            bottomPadding: 25
            visible: parent.count === 0
            text: parent.emptyText
        }
    }

    Item {
        id: surface
        anchors.fill: parent

        // Pass the press through to its original target, including the inline cancel button.
        MouseArea {
            anchors.fill: parent
            z: 10
            enabled: root.editingUid !== ""
            onPressed: mouse => {
                const form = root.activeEditor
                if (!form || !form.contains(form.mapFromItem(surface, mouse.x, mouse.y)))
                    root.commitEdit()
                mouse.accepted = false
            }
        }
        Item {
            anchors.fill: parent
            z: 1
            visible: root.boardVisible && !!root.view?.quickField.expanded
                && !root.view.quickField.text.trim() && !root.taskOptionsVisible
            PointHandler {
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onActiveChanged: {
                    if (!active)
                        return
                    const field = root.view.quickField
                    const form = field.parent
                    if (!form.contains(form.mapFromItem(surface, point.position)))
                        Qt.callLater(field.resetInput)
                }
            }
        }

        PanelContentLoader {
            id: contentLoader
            anchors.fill: parent
            panelVisible: root.panelVisible && root.visible
            retain: root.hasInput || (root.panelVisible && (root.expanded || root.editingUid !== "" || !root.boardVisible))
            onPanelVisibleChanged: if (panelVisible) active = true
            Component.onCompleted: if (panelVisible) active = true
            sourceComponent: TasksView {}
        }

        component TasksView: ColumnLayout {
            readonly property alias quickField: quickTask
            spacing: panelStyle.gap

            RecordStatus {
                store: TodoStore
                color: root.settings.highColor
                font: root.settings.smallFont
            }

            // The calendar for a task's date, in place of the tasks while it shows
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: !root.boardVisible
                spacing: 6

                Text {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    text: ColorSchemes.translate("tasks.dueDateFor").arg(root.pickingText)
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.settings.popupSecondaryTextColor
                    font: root.settings.smallFont
                }

                RowLayout {
                    Layout.fillWidth: true

                    ToolButton {
                        text: root.settings.icons.previous
                        font.family: root.theme.popup.iconFont.family
                        font.pixelSize: 12
                        Accessible.name: ColorSchemes.translate("common.previousMonth")
                        onClicked: root.shiftPickerMonth(-1)
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: grid.title
                        textFormat: Text.PlainText
                        color: root.settings.popupTextColor
                        font: root.settings.groupFont
                    }

                    ToolButton {
                        text: root.settings.icons.next
                        font.family: root.theme.popup.iconFont.family
                        font.pixelSize: 12
                        Accessible.name: ColorSchemes.translate("common.nextMonth")
                        onClicked: root.shiftPickerMonth(1)
                    }
                }

                DayOfWeekRow {
                    Layout.fillWidth: true
                    locale: grid.locale

                    delegate: Text {
                        required property var model

                        horizontalAlignment: Text.AlignHCenter
                        text: model.shortName
                        textFormat: Text.PlainText
                        color: root.settings.popupTertiaryTextColor
                        font: root.settings.smallFont
                    }
                }

                MonthGrid {
                    id: grid

                    Layout.fillWidth: true
                    month: root.pickerMonth
                    year: root.pickerYear
                    locale: ColorSchemes.locale

                    delegate: Item {
                        id: day

                        required property var model
                        readonly property bool selected:
                            TodoStore.dateKey(new Date(model.year, model.month, model.day)) === root.pickingDue
                        readonly property bool inMonth: model.month === grid.month

                        implicitWidth: 36
                        implicitHeight: 32
                        Accessible.role: Accessible.Button
                        Accessible.name: grid.locale.toString(model.date, Locale.LongFormat)
                        Accessible.onPressAction: root.pickDate(model.year, model.month, model.day)

                        Rectangle {
                            anchors.centerIn: parent
                            width: 30
                            height: 30
                            radius: 15
                            color: day.selected ? root.settings.todayColor
                                : dayArea.containsMouse ? root.settings.popupHoverColor : "transparent"
                            border.width: day.model.today && !day.selected ? 1 : 0
                            border.color: root.settings.todayColor
                        }

                        Text {
                            anchors.centerIn: parent
                            text: day.model.day
                            textFormat: Text.PlainText
                            color: day.selected ? root.settings.textOnAccentColor
                                : day.inMonth ? root.settings.popupTextColor : root.settings.popupTertiaryTextColor
                            font: root.settings.popupFont
                        }

                        MouseArea {
                            id: dayArea

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.pickDate(day.model.year, day.model.month, day.model.day)
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true

                    Item {
                        Layout.fillWidth: true
                    }

                    CancelButton {
                        onClicked: root.finishPicker()
                    }
                }
            }

            // Open and Completed: one of the two buttons is always on
            Rectangle {
                id: tabs

                readonly property int currentIndex: openTab.checked ? 0 : 1
                onCurrentIndexChanged: {
                    root.closeTaskMenus()
                    root.dismissDelete()
                    root.commitEdit()
                }

                visible: root.boardVisible
                Layout.fillWidth: true
                Layout.preferredHeight: panelStyle.tabHeight + 6
                color: "transparent"

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 3
                    uniformCellSizes: true
                    spacing: 2

                    TaskTab {
                        id: openTab
                        leadingGlyph: root.settings.icons.todo
                        text: ColorSchemes.translate("tasks.openTab")
                        checked: true
                    }

                    TaskTab {
                        leadingGlyph: "\ue5ca"
                        text: ColorSchemes.translate("tasks.completedTab")
                        count: TodoStore.doneCount
                    }
                }
            }

            // Open tasks under a heading for each group
            TaskList {
                id: openList
                visible: root.boardVisible && tabs.currentIndex === 0
                model: TodoStore.openTasks
                emptyText: ColorSchemes.translate("tasks.youreAllCaughtUpAddA")
                section.property: "group"
                section.delegate: Item {
                    id: sectionHeading

                    required property string section
                    readonly property color tone: section === "overdue" ? root.settings.overdueInk
                        : section === "today" ? root.settings.todayColor : root.settings.popupSecondaryTextColor

                    width: ListView.view.width
                    implicitHeight: 22

                    RowLayout {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 3
                        anchors.rightMargin: 3
                        anchors.bottomMargin: 5
                        spacing: 7

                        Rectangle {
                            implicitWidth: 5
                            implicitHeight: 5
                            radius: 2.5
                            color: sectionHeading.tone
                        }
                        Text {
                            text: root.groupTitle(sectionHeading.section)
                            textFormat: Text.PlainText
                            color: sectionHeading.tone
                            font: root.settings.groupFont
                        }
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 1
                            color: Qt.alpha(sectionHeading.tone, 0.22)
                        }
                    }
                }
            }

            TaskList {
                visible: root.boardVisible && tabs.currentIndex === 1
                model: TodoStore.doneTasks
                emptyText: ColorSchemes.translate("tasks.completedTasksWillAppearHere")
                header: CompletedHeader {
                    width: ListView.view.width
                    rightPadding: 16
                }
            }

            RowLayout {

                visible: root.boardVisible && root.pendingDeleteUid !== ""
                Layout.fillWidth: true
                spacing: 6

                Text {
                    Layout.fillWidth: true
                    text: ColorSchemes.translate("common.deleteConfirmation").arg(root.singleLine(root.pendingDeleteText))
                    textFormat: Text.PlainText
                    color: root.settings.highColor
                    font: root.settings.popupFont
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }
                FelidButton {
                    text: ColorSchemes.translate("common.cancel")
                    onClicked: root.dismissDelete()
                }
                FelidButton {
                    text: ColorSchemes.translate("common.delete")
                    filled: true
                    fillColor: root.settings.highColor
                    onClicked: root.deleteConfirmed()
                }
            }
            Rectangle {
                visible: root.boardVisible
                Layout.fillWidth: true
                implicitHeight: 1
                color: Qt.alpha(root.settings.popupSecondaryTextColor, 0.18)
            }

            Rectangle {
                id: composer
                Layout.fillWidth: true
                implicitHeight: panelStyle.controlHeight + 2 + root.composerExtra
                visible: root.boardVisible
                radius: 19
                color: quickTask.expanded ? root.settings.tonalColor : root.settings.cardColor

                TextField {
                    id: quickTask
                    property bool expanded: false
                    property string due: ""
                    property int priority: 0
                    onActiveFocusChanged: if (activeFocus) expanded = true
                    onPressed: expanded = true
                    function resetInput() {
                        text = ""
                        due = ""
                        priority = 0
                        focus = false
                        expanded = false
                    }

                    function submit() {
                        const title = root.singleLine(text).trim()
                        if (!title) {
                            forceActiveFocus()
                            return
                        }
                        const uid = TodoStore.add(title, due, priority)
                        resetInput()
                        openTab.checked = true
                        Qt.callLater(() => {
                            for (let i = 0; i < openList.count; ++i) {
                                if (TodoStore.openTasks.get(i).uid === uid) {
                                    openList.positionViewAtIndex(i, ListView.Contain)
                                    break
                                }
                            }
                        })
                    }

                    width: parent.width
                    height: panelStyle.controlHeight + 2
                    leftPadding: 14
                    rightPadding: expanded ? 14 : addTaskButton.width + panelStyle.cardPadding
                    topPadding: 0
                    bottomPadding: 0
                    verticalAlignment: TextInput.AlignVCenter
                    placeholderText: ColorSchemes.translate("tasks.addATask")
                    placeholderTextColor: root.settings.popupSecondaryTextColor
                    color: root.settings.popupTextColor
                    selectionColor: root.settings.accentColor
                    selectedTextColor: root.settings.textOnAccentColor
                    font: root.settings.popupFont
                    Accessible.name: placeholderText
                    onAccepted: submit()

                    background: Item {}
                }

                RowLayout {
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.right: addTaskButton.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: addTaskButton.verticalCenter
                    spacing: 8
                    visible: quickTask.expanded && composer.height >= 72
                    TaskChip {
                        glyph: "\ue935"
                        options: newDueMenu
                        text: quickTask.due ? root.dueLabel(quickTask.due) : ColorSchemes.translate("tasks.dueDate")
                        tone: root.settings.accentColor
                        Accessible.name: ColorSchemes.translate("tasks.dueDate") + ": " + (quickTask.due || ColorSchemes.translate("tasks.noDueDate"))
                    }
                    TaskChip {
                        glyph: "\ue153"
                        options: newPriorityMenu
                        text: ColorSchemes.translate(quickTask.priority === 2 ? "tasks.highPriorityShort"
                            : quickTask.priority === 1 ? "tasks.lowPriorityShort" : "tasks.priority")
                        tone: quickTask.priority === 2 ? root.settings.highColor
                            : quickTask.priority === 1 ? root.settings.lowColor : root.settings.accentColor
                        Accessible.name: ColorSchemes.translate(quickTask.priority === 2 ? "tasks.highPriority"
                            : quickTask.priority === 1 ? "tasks.lowPriority" : "tasks.noPriority")
                    }
                }

                FelidButton {
                    id: addTaskButton
                    anchors.right: parent.right
                    anchors.rightMargin: quickTask.expanded ? 10 : 4
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: quickTask.expanded ? 9 : 4
                    width: height
                    height: quickTask.expanded ? 34 : 30
                    leftPadding: 0
                    rightPadding: 0
                    filled: true
                    leadingGlyph: "\ue145"
                    Accessible.name: ColorSchemes.translate("tasks.addTask")
                    onClicked: quickTask.submit()

                    background: Rectangle {
                        radius: addTaskButton.down ? 8 : 11
                        color: Qt.tint(root.settings.accentColor, Qt.alpha(root.settings.textOnAccentColor,
                            addTaskButton.hovered ? 0.12 : 0))
                        border.width: addTaskButton.visualFocus ? 2 : 0
                        border.color: root.settings.textOnAccentColor
                    }
                }
            }
        }

        WidgetMenu {
            id: newDueMenu
            calendarSurface: true
            function choose(date: string) {
                root.view.quickField.due = date
                root.view.quickField.forceActiveFocus()
            }
            FelidMenuItem {
                text: ColorSchemes.translate("common.today")
                showsSelection: true
                selected: root.view?.quickField.due === TodoStore.today
                onTriggered: newDueMenu.choose(TodoStore.today)
            }
            FelidMenuItem {
                text: ColorSchemes.translate("tasks.tomorrow")
                showsSelection: true
                selected: root.view?.quickField.due === TodoStore.tomorrow
                onTriggered: newDueMenu.choose(TodoStore.tomorrow)
            }
            FelidMenuItem {
                text: ColorSchemes.translate("tasks.chooseDate")
                showsSelection: true
                selected: !!root.view?.quickField.due && root.view.quickField.due !== TodoStore.today
                    && root.view.quickField.due !== TodoStore.tomorrow
                onTriggered: root.openPicker("")
            }
            FelidMenuItem {
                text: ColorSchemes.translate("tasks.noDueDate")
                showsSelection: true
                selected: !root.view?.quickField.due
                onTriggered: newDueMenu.choose("")
            }
        }

        WidgetMenu {
            id: newPriorityMenu
            calendarSurface: true
            function choose(value: int) {
                root.view.quickField.priority = value
                root.view.quickField.forceActiveFocus()
            }
            FelidMenuItem {
                text: ColorSchemes.translate("tasks.highPriority")
                labelColor: root.settings.highColor
                showsSelection: true
                selected: root.view?.quickField.priority === 2
                onTriggered: newPriorityMenu.choose(2)
            }
            FelidMenuItem {
                text: ColorSchemes.translate("tasks.lowPriority")
                labelColor: root.settings.lowColor
                showsSelection: true
                selected: root.view?.quickField.priority === 1
                onTriggered: newPriorityMenu.choose(1)
            }
            FelidMenuItem {
                text: ColorSchemes.translate("tasks.noPriority")
                showsSelection: true
                selected: root.view?.quickField.priority === 0
                onTriggered: newPriorityMenu.choose(0)
            }
        }

        WidgetMenu {
            id: taskMenu
            calendarSurface: true

            property string uid

            cascade: false
            delegate: FelidMenuItem {}
            // A press on the button that opened it is left to the button, which closes it again
            closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent

            FelidMenuItem {
                text: ColorSchemes.translate("common.edit")
                onTriggered: root.openEditor(taskMenu.uid)
            }
            FelidMenuItem {
                text: ColorSchemes.translate("common.copy")
                onTriggered: {
                    const uid = taskMenu.uid
                    taskMenu.close()
                    root.copyTask(uid)
                }
            }
            FelidMenuDivider {}

            TaskSubmenu {
                id: dueMenu

                title: ColorSchemes.translate("tasks.dueDate")

                function applyDate(due: string) {
                    const uid = taskMenu.uid
                    dismiss()
                    TodoStore.setDue(uid, due)
                }

                FelidMenuItem {
                    id: dueToday

                    text: ColorSchemes.translate("common.today")
                    checkable: true
                    onTriggered: dueMenu.applyDate(TodoStore.today)
                }
                FelidMenuItem {
                    id: dueTomorrow

                    text: ColorSchemes.translate("tasks.tomorrow")
                    checkable: true
                    onTriggered: dueMenu.applyDate(TodoStore.tomorrow)
                }
                FelidMenuItem {
                    id: duePick

                    text: ColorSchemes.translate("tasks.chooseDate")
                    checkable: true
                    onTriggered: {
                        const uid = taskMenu.uid
                        dueMenu.dismiss()
                        root.openPicker(uid)
                    }
                }
                FelidMenuItem {
                    id: dueNone

                    text: ColorSchemes.translate("tasks.noDueDate")
                    checkable: true
                    onTriggered: dueMenu.applyDate("")
                }
            }

            TaskSubmenu {
                id: priorityMenu

                title: ColorSchemes.translate("tasks.priority")

                function applyPriority(priority: int) {
                    const uid = taskMenu.uid
                    dismiss()
                    TodoStore.setPriority(uid, priority)
                }

                FelidMenuItem {
                    id: priorityHigh

                    text: ColorSchemes.translate("tasks.highPriority")
                    labelColor: root.settings.highColor
                    checkable: true
                    onTriggered: priorityMenu.applyPriority(2)
                }
                FelidMenuItem {
                    id: priorityLow

                    text: ColorSchemes.translate("tasks.lowPriority")
                    labelColor: root.settings.lowColor
                    checkable: true
                    onTriggered: priorityMenu.applyPriority(1)
                }
                FelidMenuItem {
                    id: priorityNone

                    text: ColorSchemes.translate("tasks.noPriority")
                    checkable: true
                    onTriggered: priorityMenu.applyPriority(0)
                }
            }

            FelidMenuDivider {}
            // The menu's parent is a button in the task's row, so it closes before the row goes
            FelidMenuItem {
                labelColor: root.settings.highColor
                text: ColorSchemes.translate("common.delete")
                onTriggered: {
                    const uid = taskMenu.uid
                    taskMenu.close()
                    root.confirmDelete(uid)
                }
            }

        }

        Rectangle {
            anchors.fill: parent
            visible: root.pendingClearDone
            z: 20
            radius: root.settings.popupRadius
            color: Qt.alpha(root.settings.popupColor, 0.88)

            MouseArea {
                anchors.fill: parent
            }

            Rectangle {
                anchors.centerIn: parent
                width: parent.width - 52
                height: confirmation.implicitHeight + 36
                radius: root.settings.popupRadius
                color: root.settings.tonalColor

                ColumnLayout {
                    id: confirmation
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 12

                    Text {
                        Layout.fillWidth: true
                        text: ColorSchemes.translate("tasks.deleteCompletedTasks")
                        textFormat: Text.PlainText
                        color: root.settings.popupTextColor
                        font.family: root.settings.popupFont.family
                        font.pixelSize: 24
                        font.weight: 600
                        wrapMode: Text.Wrap
                    }

                    Text {
                        Layout.fillWidth: true
                        text: ColorSchemes.translate("tasks.allCompletedTasksWillBeRemoved")
                        textFormat: Text.PlainText
                        wrapMode: Text.Wrap
                        color: root.settings.popupSecondaryTextColor
                        font: root.settings.popupFont
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        spacing: 10
                        uniformCellSizes: true

                        FelidButton {
                            Layout.fillWidth: true
                            text: ColorSchemes.translate("common.cancel")
                            textOnly: true
                            onClicked: root.dismissDelete()
                        }

                        FelidButton {
                            Layout.fillWidth: true
                            text: ColorSchemes.translate("common.delete")
                            filled: true
                            fillColor: root.settings.highColor
                            onClicked: root.deleteConfirmed()
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 12
                visible: root.boardVisible
                color: "transparent"
            }
        }
    }
}
