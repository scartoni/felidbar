pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Yasb.Common
import "../themes/ColorSchemes"

Button {
    id: pinButton

    required property BackdropPopup panelWindow
    readonly property color accent: panelWindow.theme.colors.accent
    property real buttonRadius: height / 2
    property int focusWidth: 1

    implicitWidth: 36
    implicitHeight: 36
    leftPadding: 0
    rightPadding: 0
    topPadding: 0
    bottomPadding: 0
    Accessible.name: panelWindow.pinned ? ColorSchemes.translate("popup.unpinPanel") : ColorSchemes.translate("popup.pinPanel")
    Accessible.checkable: true
    Accessible.checked: panelWindow.pinned
    onClicked: panelWindow.pinned = !panelWindow.pinned

    HoverHandler { cursorShape: Qt.PointingHandCursor }

    background: Rectangle {
        radius: pinButton.buttonRadius
        color: pinButton.panelWindow.pinned ? pinButton.accent
            : ColorSchemes.headerActionFill(pinButton.panelWindow.theme, pinButton.hovered || pinButton.down)
        border.width: pinButton.visualFocus ? pinButton.focusWidth : 0
        border.color: pinButton.panelWindow.pinned ? pinButton.panelWindow.theme.colors.textOnAccent : pinButton.accent
    }

    contentItem: Text {
        text: "\uf10d"
        rotation: 35
        color: pinButton.panelWindow.pinned ? pinButton.panelWindow.theme.colors.textOnAccent : pinButton.accent
        font.family: pinButton.panelWindow.theme.popup.iconFont.family
        font.pixelSize: 23
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    Connections {
        target: pinButton.panelWindow

        function onVisibleChanged() {
            if (!pinButton.panelWindow.visible)
                pinButton.panelWindow.pinned = false
        }
    }
}
