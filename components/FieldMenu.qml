import QtQuick
import QtQuick.Controls
import "../themes/ColorSchemes"

Menu {
    id: menu

    required property QtObject settings
    required property color outlineColor
    required property bool outlined
    readonly property var editor: (parent as TextField) ?? (parent as TextArea)
    readonly property bool editable: !(editor?.readOnly ?? true)
    readonly property bool selected: (editor?.selectedText.length ?? 0) > 0

    component Input: TextField {
        id: field
        required property Menu editMenu
        ContextMenu.menu: null

        TapHandler {
            acceptedButtons: Qt.RightButton
            onPressedChanged: {
                if (pressed === (Application.styleHints.contextMenuTrigger === Qt.ContextMenuTrigger.Press))
                    field.editMenu.popup(field)
            }
        }
    }

    component Entry: MenuItem {
        required property string operation
        readonly property var editor: menu?.editor

        text: ColorSchemes.translate("common." + operation)
        enabled: {
            if (!editor)
                return false
            switch (operation) {
            case "undo": return editor.canUndo
            case "redo": return editor.canRedo
            case "cut":
            case "delete": return menu.editable && menu.selected
            case "copy": return menu.selected
            case "paste": return menu.editable && editor.canPaste
            case "selectAll": return true
            default: return false
            }
        }
        onTriggered: {
            if (!editor)
                return
            switch (operation) {
            case "undo": editor.undo(); break
            case "redo": editor.redo(); break
            case "cut": editor.cut(); break
            case "copy": editor.copy(); break
            case "paste": editor.paste(); break
            case "delete": editor.remove(editor.selectionStart, editor.selectionEnd); break
            case "selectAll": editor.selectAll(); break
            }
        }
    }

    // Windows can reopen a reused menu behind its parent popup.
    popupType: Popup.Window
    onAboutToShow: contentItem.Window.window?.raise()
    enter: Transition {
        NumberAnimation {
            property: "opacity"
            from: 0
            to: 1
            duration: menu.settings.menuOpenDuration
            easing.type: Easing.OutCubic
        }
    }
    topInset: 0
    leftInset: 0
    rightInset: 0
    bottomInset: 0
    font: settings.menuFont
    palette.active.text: settings.menuTextColor
    palette.inactive.text: settings.menuTextColor

    background: Rectangle {
        implicitWidth: menu.settings.menuWidth
        radius: menu.settings.menuRadius
        color: menu.settings.menuColor
        border.width: menu.outlined ? 1 : 0
        border.color: menu.outlineColor
    }
}
