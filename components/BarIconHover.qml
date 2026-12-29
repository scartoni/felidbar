import QtQuick
import Yasb.Themes

QtObject {
    required property Theme theme
    required property color baseColor
    required property bool hovered
    property color color: hovered ? Qt.tint(baseColor, Qt.alpha(theme.colors.text, 0.55)) : baseColor

    Behavior on color { ColorAnimation { duration: 110; easing.type: Easing.OutCubic } }
}
