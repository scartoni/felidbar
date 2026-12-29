pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Button {
    id: control
    required property var settings

    property string glyph: ""
    property string hint: ""
    property bool selected: false
    property color tone: settings.accentColor
    property real restRadius: settings.actionRadius
    property int glyphSize: 16

    property color idleInk: settings.popupTextColor
    readonly property color ink: selected ? settings.textOnAccentColor : idleInk

    implicitWidth: Math.max(36, implicitContentWidth + leftPadding + rightPadding)
    implicitHeight: control.settings.actionHeight
    leftPadding: text ? 10 : 0
    rightPadding: leftPadding
    topPadding: 0
    bottomPadding: 0
    opacity: enabled ? 1 : 0.42
    Accessible.name: hint || text

    background: Rectangle {
        radius: control.down ? control.settings.actionPressedRadius : control.restRadius
        color: control.selected ? control.tone : control.hovered || control.down
            ? control.settings.controlHoverColor : control.settings.popupCardColor
        border.width: control.visualFocus ? 1 : 0
        border.color: control.ink
        Behavior on radius { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 140 } }
    }

    contentItem: Item {
        implicitWidth: buttonContent.implicitWidth
        implicitHeight: buttonContent.implicitHeight
        RowLayout {
            id: buttonContent

            anchors.centerIn: parent
            width: Math.min(implicitWidth, parent.width)
            spacing: 6
            Text {
                font.family: control.settings.popupIconFont.family
                font.weight: control.settings.popupIconFont.weight
                font.variableAxes: control.settings.popupIconFont.variableAxes
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                visible: control.glyph !== ""
                text: control.glyph
                color: control.ink
                font.pixelSize: control.glyphSize
                Accessible.ignored: true
            }
            Text {
                textFormat: Text.PlainText
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                visible: control.text !== ""
                text: control.text
                color: control.ink
                font: control.selected ? control.settings.popupTitleFont : control.settings.popupFont
                elide: Text.ElideRight
            }
        }
    }

    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
