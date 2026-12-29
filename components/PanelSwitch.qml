import QtQuick
import QtQuick.Controls.Basic as Basic
import Yasb.Themes

Basic.Switch {
    id: toggle

    required property Theme theme
    property bool trailing: false
    property bool accentSurface: false
    implicitWidth: implicitIndicatorWidth + leftPadding + rightPadding
    implicitHeight: 34
    leftPadding: 0
    rightPadding: 0
    topPadding: 0
    bottomPadding: 0
    opacity: enabled ? 1 : 0.55
    hoverEnabled: true
    HoverHandler { enabled: toggle.enabled; cursorShape: Qt.PointingHandCursor }
    indicator: Rectangle {
        id: track
        implicitWidth: 46
        implicitHeight: 24
        x: toggle.trailing ? toggle.width - toggle.rightPadding - width : toggle.leftPadding
        y: (toggle.height - height) / 2
        radius: height / 2
        color: toggle.checked ? toggle.theme.colors.accent : toggle.theme.colors.background
        border.width: toggle.checked && !toggle.accentSurface ? 0 : 1
        border.color: toggle.accentSurface ? toggle.theme.colors.textOnAccent : toggle.theme.colors.textSecondary
        Behavior on color { ColorAnimation { duration: 150 } }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -3
            radius: height / 2
            color: "transparent"
            border.width: 2
            border.color: toggle.accentSurface ? toggle.theme.colors.textOnAccent : toggle.theme.colors.accent
            visible: toggle.visualFocus
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: Math.round(track.radius + toggle.visualPosition * (track.width - track.height) - width / 2)
            width: toggle.down ? 20 : (toggle.checked ? 17 : 13) + (toggle.hovered && toggle.enabled ? 2 : 0)
            height: width
            radius: width / 2
            color: toggle.checked ? toggle.theme.colors.textOnAccent : toggle.theme.colors.textSecondary
            Behavior on color { ColorAnimation { duration: 150 } }
            Behavior on x {
                enabled: !toggle.down
                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
            }
            Behavior on width { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            Text {
                anchors.centerIn: parent
                text: "\ue5ca"
                font.family: toggle.theme.popup.iconFont.family
                font.pixelSize: 14
                color: toggle.theme.colors.accent
                opacity: toggle.checked ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 120 } }
                Accessible.ignored: true
            }
        }
    }
    contentItem: Item {}
}
