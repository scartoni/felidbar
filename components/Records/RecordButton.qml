import QtQuick
import QtQuick.Controls

Button {
    id: action
    required property QtObject paletteSource
    required property string iconFamily
    property color hoverColor: action.paletteSource.popupHoverColor
    property bool textOnly: false
    property bool filled: false
    property string leadingGlyph: ""
    property color fillColor: action.paletteSource.accentColor
    property color inkColor: action.paletteSource.textOnAccentColor
    readonly property color labelColor: !enabled ? action.paletteSource.popupTertiaryTextColor
        : filled ? inkColor : textOnly ? action.paletteSource.accentColor : action.paletteSource.popupTextColor

    implicitHeight: 42
    leftPadding: 16
    rightPadding: 16
    topPadding: 8
    bottomPadding: topPadding
    font: action.paletteSource.popupFont

    contentItem: Item {
        implicitWidth: actionLabel.implicitWidth
        implicitHeight: actionLabel.implicitHeight
        Row {
            id: actionLabel
            anchors.centerIn: parent
            spacing: 4
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: action.leadingGlyph !== ""
                text: action.leadingGlyph
                font.family: action.iconFamily
                font.pixelSize: 16
                color: action.labelColor
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: action.text
                textFormat: Text.PlainText
                font: action.font
                color: action.labelColor
            }
        }
    }

    background: Rectangle {
        radius: action.down ? 12 : height / 2
        color: !action.enabled ? action.paletteSource.cardColor
            : action.filled ? Qt.tint(action.fillColor, Qt.alpha(action.inkColor, action.hovered ? 0.12 : 0))
            : action.textOnly ? (action.hovered ? action.paletteSource.cardColor : "transparent")
            : action.hovered ? action.hoverColor : action.paletteSource.tonalColor
        border.width: action.visualFocus ? 2 : 0
        border.color: action.filled ? action.inkColor
            : Qt.alpha(action.paletteSource.accentColor, action.visualFocus || action.hovered ? 1 : 0.45)
        Behavior on radius { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }
}
