pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import "../../themes/ColorSchemes"

ItemDelegate {
    id: task

    required property Item controller
    required property QtObject metrics
    required property QtObject menu
    required property Component editor
    required property string uid
    required property int index
    required text
    required property string due
    required property int priority
    required property string group
    required property real created
    required property bool opened
    signal toggleRequested()

    readonly property bool done: group === "done"
    readonly property bool late: group === "overdue"
    readonly property bool editingInline: controller.editingUid === uid
    readonly property bool expanded: opened && expandable
    readonly property bool expandable: collapsedWidth > 0 && measurement.advanceWidth > collapsedWidth
    readonly property real collapsedWidth: availableWidth - taskName.x - (deadline ? dateBadge.width + 6 : 0)
    property bool sliding: false
    readonly property bool active: hovered || (controller.taskOptionsVisible && menu.uid === uid)
    readonly property bool hasPriority: !done && priority > 0
    readonly property string priorityLabel: !hasPriority ? ""
        : ColorSchemes.translate(priority === 2 ? "tasks.highPriority" : "tasks.lowPriority")
    readonly property string deadline: due ? controller.dueLabel(due) : ""
    readonly property color tone: late ? controller.settings.overdueColor : controller.settings.accentColor
    readonly property color ink: late ? controller.settings.overdueInk
        : group === "today" ? controller.settings.todayColor : controller.settings.popupSecondaryTextColor

    width: ListView.view?.width ?? 0
    implicitHeight: editingInline ? inlineLoader.implicitHeight + 16
        : expanded ? 44 + Math.ceil(taskName.implicitHeight) : 44
    height: implicitHeight
    leftInset: 0
    rightInset: task.ListView.view?.contentHeight > task.ListView.view?.height ? metrics.scrollGutter : 0
    topInset: 2
    bottomInset: 2
    leftPadding: 8
    rightPadding: rightInset + (editingInline ? 8 : 14)
    topPadding: 4
    bottomPadding: 4
    hoverEnabled: true
    focusPolicy: Qt.NoFocus
    Accessible.name: text
    Accessible.description: [deadline, priorityLabel].filter(Boolean).join(", ")
    onDoubleClicked: if (!editingInline) controller.openEditor(uid)

    // Measure without the chevron so it cannot cause its own truncation.
    TextMetrics {
        id: measurement
        font: taskName.font
        text: task.controller.singleLine(task.text)
    }

    Behavior on implicitHeight {
        enabled: task.sliding && !task.editingInline
        NumberAnimation {
            duration: 160
            easing.type: Easing.OutCubic
            onRunningChanged: {
                if (running)
                    return
                task.sliding = false
                const list = task.ListView.view
                if (task.expanded && list)
                    list.positionViewAtIndex(task.index, task.height > list.height ? ListView.Beginning : ListView.Contain)
            }
        }
    }

    ToolTip {
        id: info
        parent: task
        visible: task.hovered && !task.editingInline && !task.controller.taskOptionsVisible
        delay: 600
        x: task.leftPadding + 32
        y: -height - 2
        padding: 6
        horizontalPadding: 8
        text: (task.hasPriority ? task.priorityLabel + "\n" : "")
            + ColorSchemes.translate("tasks.created").arg(task.controller.createdLabel(task.created))
        contentItem: Text {
            text: info.text
            textFormat: Text.PlainText
            font: task.controller.settings.smallFont
            color: task.controller.settings.popupTextColor
        }
        background: Rectangle {
            radius: Math.min(8, task.controller.settings.popupRadius)
            color: task.controller.settings.popupColor
            border.color: task.controller.settings.menuBorderColor
        }
    }

    background: Rectangle {
        radius: Math.min(task.metrics.cardRadius, task.controller.settings.popupRadius)
        color: Qt.tint(task.controller.settings.popupColor,
            Qt.alpha(task.tone, (task.late ? 0.14 : 0.065) + (task.active || task.editingInline ? 0.07 : 0)))
        Behavior on color { ColorAnimation { duration: 120 } }
        Rectangle {
            visible: task.hasPriority && !task.editingInline
            anchors.right: parent.right
            anchors.rightMargin: 5
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: 14
            radius: 1.5
            color: task.priority === 2 ? task.controller.settings.highColor : task.controller.settings.lowColor
        }
    }

    TapHandler {
        acceptedButtons: Qt.RightButton
        enabled: !task.editingInline
        onTapped: task.controller.openMenu(task.uid, task, point.position.x + 4, point.position.y + 4, point.position.y - 4)
    }

    Loader {
        id: inlineLoader
        x: task.leftPadding
        y: 8
        width: task.availableWidth
        active: task.editingInline
        sourceComponent: task.editor
        onLoaded: Qt.callLater(() => {
            if (task.editingInline)
                task.ListView.view?.positionViewAtIndex(task.index, ListView.Contain)
        })
    }

    contentItem: Item {
        visible: !task.editingInline
        clip: task.sliding

        CheckBox {
            id: doneToggle
            width: 26
            height: 30
            y: 3
            checked: task.done
            Accessible.name: task.text
            Accessible.description: task.Accessible.description
            onToggled: TodoStore.setDone(task.uid, checked)
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Menu || (event.key === Qt.Key_F10 && event.modifiers === Qt.ShiftModifier)) {
                    event.accepted = true
                    task.controller.openMenu(task.uid, task, task.leftPadding, task.height, 0)
                }
            }
            indicator: Rectangle {
                anchors.centerIn: parent
                width: 18
                height: 18
                radius: 5
                color: task.done ? task.controller.settings.accentColor : "transparent"
                border.width: doneToggle.visualFocus ? 2 : 1.5
                border.color: doneToggle.visualFocus && task.done ? task.controller.settings.popupTextColor
                    : doneToggle.visualFocus || doneToggle.hovered || task.done ? task.controller.settings.accentColor
                    : task.late ? task.ink : Qt.alpha(task.controller.settings.popupSecondaryTextColor, 0.72)
                Text {
                    anchors.centerIn: parent
                    visible: task.done
                    text: "\ue5ca"
                    font.family: task.controller.theme.popup.iconFont.family
                    font.pixelSize: 15
                    color: task.controller.settings.textOnAccentColor
                }
            }
        }

        Text {
            id: taskName
            x: doneToggle.width + 6
            y: task.expanded ? 4 : 0
            width: Math.max(0, task.expanded ? task.availableWidth - x
                : task.collapsedWidth - (task.expandable ? disclosure.width + 6 : 0))
            height: task.expanded ? implicitHeight : 36
            verticalAlignment: Text.AlignVCenter
            text: task.expanded ? task.text : measurement.text
            textFormat: Text.PlainText
            wrapMode: task.expanded ? Text.Wrap : Text.NoWrap
            elide: task.expanded ? Text.ElideNone : Text.ElideRight
            color: task.done ? task.controller.settings.popupSecondaryTextColor : task.controller.settings.popupTextColor
            font.family: task.controller.settings.popupFont.family
            font.pixelSize: task.controller.settings.popupFont.pixelSize
            font.weight: task.late ? Font.DemiBold : Font.Normal
            font.strikeout: task.done
        }

        Rectangle {
            id: dateBadge
            visible: task.deadline !== ""
            x: task.expanded ? taskName.x : task.availableWidth - width
            y: task.expanded ? taskName.y + taskName.height + 4 : 6
            width: Math.min(task.controller.settings.dateWidth, Math.max(58, dateText.implicitWidth + 16))
            height: 23
            radius: 8
            color: Qt.alpha(task.late || task.group === "today" ? task.tone : task.ink, 0.15)
            Text {
                id: dateText
                anchors.fill: parent
                anchors.leftMargin: 4
                anchors.rightMargin: 4
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: task.deadline
                color: task.ink
                font: task.controller.settings.groupFont
                elide: Text.ElideRight
            }
        }

        ToolButton {
            id: disclosure
            visible: task.expandable
            width: 28
            height: 28
            x: (task.expanded || !task.deadline ? task.availableWidth : dateBadge.x - 6) - width
            y: task.expanded ? taskName.y + taskName.height + 2 : 4
            padding: 0
            Accessible.expanded: task.expanded
            Accessible.name: ColorSchemes.translate(task.expanded ? "notifications.collapse" : "notifications.expand").arg(task.text)
            onClicked: {
                task.sliding = true
                task.toggleRequested()
            }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            background: Rectangle {
                radius: 10
                color: Qt.alpha(task.tone, disclosure.down ? 0.22 : disclosure.hovered ? 0.13 : 0)
                border.width: disclosure.visualFocus ? 2 : 0
                border.color: task.tone
            }
            contentItem: Text {
                text: task.expanded ? "\ue5ce" : "\ue5cf"
                font.family: task.controller.theme.popup.iconFont.family
                font.pixelSize: 18
                color: task.ink
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                Accessible.ignored: true
            }
        }
    }
}
