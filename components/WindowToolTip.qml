import QtQuick
import QtQuick.Controls
import Yasb.Bar
import Yasb.Common
import "../themes" as Themes
import "../themes/ColorSchemes"

PopupWindow {
    id: tip
    required property BarBase bar
    property BarInfoToolTip pending: null
    property BarInfoToolTip source: null
    readonly property int gap: 6
    property Item coordinateParent: source?.insidePopup ? (source.anchorItem?.Window.window?.contentItem ?? bar) : bar
    property int delay: 0
    property real horizontalPadding: source?.horizontalPadding ?? 0
    property real verticalPadding: source?.verticalPadding ?? 0
    property bool pendingOpen: false
    flags: Qt.ToolTip | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint |
        Qt.NoDropShadowWindowHint | Qt.WindowTransparentForInput
    property string text: source?.text ?? ""
    property font font: source?.font ?? bar.theme.popup.font

    function schedule(owner: BarInfoToolTip) {
        if (source === owner && visible && !exiting) {
            dismiss.stop()
            pending = null
            reveal.stop()
            return
        }
        pending = owner
        const glide = source && visible && !exiting && !source.insidePopup && !owner.insidePopup
        if (glide)
            dismiss.restart()
        else if (source)
            hideTooltip()
        reveal.interval = glide ? 42 : owner.delay
        reveal.restart()
    }

    function cancel(owner: BarInfoToolTip) {
        if (pending === owner) {
            reveal.stop()
            pending = null
        }
        if (source === owner) {
            if (owner.insidePopup || !ColorSchemes.options.barTooltips)
                hideTooltip()
            else
                dismiss.restart()
        }
    }

    property bool exiting: false
    onVisibleChanged: {
        if (!visible) {
            exiting = false
            pendingOpen = false
            source = null
        }
    }
    onSourceChanged: if (!source && visible) hideTooltip()
    function hideTooltip() {
        exiting = true
        dismiss.stop()
        motion.stop()
        fade.stop()
        if (visible)
            fadeOut.restart()
    }
    function close() { hideTooltip() }

    Timer { id: dismiss; interval: 90; onTriggered: tip.hideTooltip() }
    Timer {
        id: reveal
        onTriggered: {
            const owner = tip.pending
            tip.pending = null
            if (!owner?.requested || !owner.anchorItem?.Window.window?.visible)
                return
            dismiss.stop()
            motion.stop()
            const glide = tip.visible && !tip.exiting
            tip.source = owner
            owner.aboutToShow()
            if (glide) {
                tip.place(true)
            } else {
                tip.pendingOpen = true
                tip.showReady()
            }
        }
    }

    function showReady() {
        if (!pendingOpen || !body.item)
            return
        if (!place(false))
            return
        pendingOpen = false
        fadeOut.stop()
        opacity = 0
        show()
        if (source?.insidePopup && Window.window && Window.window !== coordinateParent?.Window.window)
            Window.window.raise()
        source?.opened()
        fade.restart()
    }

    function place(animate = false) {
        const anchor = source?.anchorItem
        if (!coordinateParent || !anchor || !body.item)
            return false
        const origin = coordinateParent.mapToGlobal(0, 0)
        const center = anchor.mapToGlobal(anchor.width / 2, anchor.height / 2)
        const screen = coordinateParent.Screen
        const w = body.width + 2 * horizontalPadding
        const h = Math.ceil(body.implicitHeight + 2 * verticalPadding)
        const left = screen.virtualX + 8
        const top = screen.virtualY + 8
        const bottom = top + screen.height - 16
        let px = Math.max(left, Math.min(center.x - w / 2, left + screen.width - 16 - w))
        let py = center.y - h / 2
        if (source.insidePopup) {
            const below = center.y + anchor.height / 2 + gap
            py = below + h <= bottom ? below : center.y - anchor.height / 2 - h - gap
        } else {
            py = origin.y + bar.height + gap
        }
        // Place at the new anchor before opening or animating the content.
        x = Math.round(px)
        y = Math.round(Math.max(top, Math.min(py, bottom - h)))
        if (animate) {
            resizeW.to = w
            resizeH.to = h
            motion.restart()
        } else {
            width = w
            height = h
        }
        return true
    }

    function settle() {
        if (visible && !exiting && !motion.running)
            place()
    }
    component Glide: NumberAnimation {
        duration: 150
        easing.type: Easing.OutCubic
    }
    ParallelAnimation {
        id: motion
        Glide { id: resizeW; target: tip; property: "width" }
        Glide { id: resizeH; target: tip; property: "height" }
        Glide { target: body; property: "opacity"; from: 0; to: 1; easing.type: Easing.InOutQuad }
        onFinished: tip.settle()
    }
    NumberAnimation { id: fade; target: tip; property: "opacity"; from: 0; to: 1; duration: 140; easing.type: Easing.OutCubic }
    NumberAnimation { id: fadeOut; target: tip; property: "opacity"; to: 0; duration: 90; easing.type: Easing.InCubic; onFinished: tip.hide() }
    Rectangle {
        anchors.fill: parent
        radius: Math.min(width / 2, height / 2, tip.source?.cornerRadius ?? 0)
        color: ColorSchemes.popupSurface(tip.source?.surfaceColor ?? tip.bar.theme.popup.background)
        border.width: (tip.bar.theme as Themes.FelidbarTheme)?.popupOutline ? 1 : 0
        border.color: ColorSchemes.popupSurface(tip.bar.theme.popup.border)
    }
    Item {
        id: contentRoot
        anchors.fill: parent
        clip: motion.running
        Loader {
            id: body
            sourceComponent: tip.source?.contentItem ?? null
            x: tip.horizontalPadding
            y: tip.verticalPadding
            // Lay out at the final width so wrapped text stays stable during motion.
            width: Math.max(0, Math.min(tip.source?.width || Math.ceil(implicitWidth + 2 * tip.horizontalPadding),
                tip.source?.maximumWidth ?? 320, tip.coordinateParent.Screen.width - 16) - 2 * tip.horizontalPadding)
            onWidthChanged: Qt.callLater(tip.settle)
            onImplicitHeightChanged: Qt.callLater(tip.settle)
            onLoaded: { opacity = 1; Qt.callLater(tip.showReady) }
        }
    }
}
