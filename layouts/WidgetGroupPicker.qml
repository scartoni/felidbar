pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Yasb.Themes
import "../components" as Shared

ComboBox {
    id: picker

    required property Theme theme
    required property real panelHeight
    readonly property int optionHeight: 30

    component Glyph: Text {
        font.family: picker.theme.popup.iconFont.family
        font.pixelSize: 16
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        Accessible.ignored: true
    }

    Layout.preferredWidth: 34
    implicitHeight: 34
    leftPadding: 0
    rightPadding: 0
    topPadding: 0
    bottomPadding: 0
    hoverEnabled: true

    background: Rectangle {
        radius: 12
        color: picker.down ? picker.theme.colors.controlPressed
            : picker.hovered ? picker.theme.colors.controlHover : picker.theme.colors.background
        border.width: picker.visualFocus ? 2 : 1
        border.color: picker.visualFocus || picker.popup.visible ? picker.theme.colors.accent
            : picker.theme.colors.cardBorder
    }

    Shared.InternalToolTip {
        theme: picker.theme
        requested: (picker.hovered || picker.visualFocus) && !picker.popup.visible
        delay: 400
        text: picker.Accessible.name
    }
    indicator: null
    contentItem: Glyph {
        text: "\ue5d4"
        font.pixelSize: 20
        color: picker.popup.visible ? picker.theme.colors.accent : picker.theme.colors.textSecondary
    }

    delegate: ItemDelegate {
        id: option

        required property int index
        readonly property bool selected: index === picker.currentIndex
        width: ListView.view.width
        implicitHeight: picker.optionHeight
        leftPadding: 8
        rightPadding: 7
        topPadding: 0
        bottomPadding: 0
        text: picker.textAt(index)
        font: picker.font
        highlighted: index === picker.highlightedIndex
        hoverEnabled: true
        Accessible.name: text

        background: Rectangle {
            radius: 8
            color: option.selected ? picker.theme.colors.accent
                : option.down ? picker.theme.colors.controlPressed
                : option.highlighted || option.hovered ? picker.theme.colors.controlHover : picker.theme.colors.card
            border.width: option.selected && (option.highlighted || option.hovered) ? 1 : 0
            border.color: picker.theme.colors.textOnAccent
        }

        contentItem: RowLayout {
            spacing: 3
            Text {
                Layout.fillWidth: true
                text: option.text
                elide: Text.ElideRight
                font: option.font
                color: option.selected ? picker.theme.colors.textOnAccent : picker.theme.colors.text
            }
            Glyph {
                visible: option.selected
                text: "\ue86c"
                color: picker.theme.colors.textOnAccent
            }
        }
    }

    // A popup window per visited row can exhaust Qt's precise timers while Settings stays open.
    popup: popupFactory.createObject(picker)
    Component {
        id: popupFactory
        GroupPopup {}
    }
    component GroupPopup: Popup {
        id: groupPopup

        parent: picker
        function discardWindow() {
            if (visible || picker.popup !== groupPopup)
                return
            picker.popup = popupFactory.createObject(picker)
            groupPopup.destroy()
        }
        onClosed: Qt.callLater(discardWindow)
        popupType: Popup.Window
        width: 144
        x: picker.width - width
        leftPadding: 4
        rightPadding: 4
        topPadding: 4
        bottomPadding: 4
        implicitHeight: contentItem.implicitHeight + topPadding + bottomPadding
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        onAboutToShow: {
            const bottom = picker.mapToItem(null, 0, picker.height).y
            y = bottom + implicitHeight + 4 > picker.panelHeight ? -implicitHeight - 4 : picker.height + 4
        }

        background: Rectangle {
            radius: 12
            color: picker.theme.colors.card
            border.width: 1
            border.color: picker.theme.colors.cardBorder
        }

        contentItem: ListView {
            implicitHeight: picker.count * picker.optionHeight + Math.max(0, picker.count - 1) * spacing
            spacing: 2
            model: groupPopup.visible ? picker.delegateModel : null
            currentIndex: picker.highlightedIndex
            interactive: false
            clip: true
        }
    }
}
