pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../../components"
import "../../themes/ColorSchemes"

ColumnLayout {
    id: cardEditor
    required property var settings
    required property var cards
    readonly property alias viewport: list
    required property color activeColor
    property bool tileLimitRejected: false
    function reveal(control: Item) {
        const top = control.mapToItem(list.contentItem, 0, 0).y
        if (top < list.contentY)
            list.contentY = top
        else if (top + control.height > list.contentY + list.height)
            list.contentY = Math.max(0, top + control.height - list.height)
    }

    function tr(key: string): string {
        return ColorSchemes.translate("controlCenter." + key)
    }

    spacing: cardEditor.settings.controlGap

    readonly property int cardHeight: 38
    readonly property int stride: cardHeight + 3
    readonly property int sectionHeight: 26
    readonly property int panelStart: CardPreferences.cards.length - CardPreferences.panels.length
    property int sourceIndex: -1
    property int targetIndex: -1
    property real pressY: 0
    property real pointerY: 0
    property real startScrollY: 0
    onVisibleChanged: {
        if (!visible) {
            sourceIndex = -1
            list.contentY = 0
        }
    }

    function updateDrag() {
        if (sourceIndex < 0)
            return
        const delta = pointerY - pressY + viewport.contentY - startScrollY
        const step = Math.round(delta / stride)
        const end = Math.max(0, Math.min(cardEdits.count - 1, sourceIndex + step))
        let target = end
        while (target !== sourceIndex && !CardPreferences.canMove(sourceIndex, target - sourceIndex))
            target -= Math.sign(target - sourceIndex)
        targetIndex = target
    }

    function moveCard(index: int, step: int) {
        if (!CardPreferences.canMove(index, step))
            return
        const id = CardPreferences.cards[index].id
        CardPreferences.move(id, step)
        Qt.callLater(() => {
            if (cardEditor?.visible) {
                const row = CardPreferences.cards.findIndex(card => card.id === id)
                cardEdits.itemAt(row)?.reorderButton.forceActiveFocus()
            }
        })
    }

    DragAutoScroll {
        target: cardEditor.viewport
        dragging: cardEditor.sourceIndex >= 0
        pointerY: cardEditor.pointerY
        onScrolled: cardEditor.updateDrag()
    }
    CenterNote {
        settings: cardEditor.settings
        text: cardEditor.tr("customizeHint")
    }
    Flickable {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 0
        clip: true
        contentWidth: width
        contentHeight: cardEdits.count * cardEditor.stride + 2 * cardEditor.sectionHeight - 3
        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ThemedScrollBar {
            ink: cardEditor.settings.popupSecondaryTextColor
        }
        SectionTitle {
            id: tileLimitNote
            text: cardEditor.tileLimitRejected ? cardEditor.tr("tileLimitReached")
                : cardEditor.tr("tileCount").arg(CardPreferences.enabledTileCount).arg(CardPreferences.tileLimit)
            color: cardEditor.tileLimitRejected ? cardEditor.settings.errorColor : cardEditor.settings.accentColor
        }
        SectionTitle {
            y: cardEditor.sectionHeight + cardEditor.panelStart * cardEditor.stride
            text: cardEditor.tr("cardPanels")
        }
        Repeater {
            id: cardEdits
            model: CardPreferences.cards
            delegate: EditorRow {}
        }
    }
    component SectionTitle: Text {
        x: 6
        height: cardEditor.sectionHeight
        verticalAlignment: Text.AlignVCenter
        font: cardEditor.settings.popupTitleFont
        color: cardEditor.settings.accentColor
        Accessible.role: Accessible.Heading
    }
    component EditorRow: Rectangle {
            id: editRow
            required property var modelData
            required property int index
            readonly property string cardTitle: cardEditor.cards[modelData.id].title
            readonly property bool shown: modelData.shown
            property alias visibilityButton: visibilityToggle
            property alias reorderButton: reorder
            width: list.width - 9
            y: index * cardEditor.stride + cardEditor.sectionHeight * (index < cardEditor.panelStart ? 1 : 2)
            implicitHeight: cardEditor.cardHeight
            z: cardEditor.sourceIndex === index ? 1 : 0
            radius: cardEditor.settings.editorRadius
            topLeftRadius: index === 0 || index === cardEditor.panelStart ? 15 : radius
            topRightRadius: topLeftRadius
            bottomLeftRadius: index === cardEditor.panelStart - 1 || index === cardEdits.count - 1 ? 15 : radius
            bottomRightRadius: bottomLeftRadius
            color: shown ? cardEditor.activeColor : cardEditor.settings.popupCardColor
            transform: Translate {
                y: {
                    const source = cardEditor.sourceIndex
                    const target = cardEditor.targetIndex
                    if (source < 0)
                        return 0
                    if (source === editRow.index)
                        return (target - source) * cardEditor.stride
                    if (source < editRow.index && editRow.index <= target)
                        return -cardEditor.stride
                    if (target <= editRow.index && editRow.index < source)
                        return cardEditor.stride
                    return 0
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 6
                anchors.rightMargin: 10
                spacing: 4
                CenterButton {
                    id: reorder
                    implicitWidth: 32
                    implicitHeight: 32
                    settings: cardEditor.settings
                    glyph: "\ue945"
                    glyphSize: 20
                    hint: cardEditor.tr("reorderCard").arg(editRow.cardTitle)
                    Accessible.description: cardEditor.tr("reorderCardKeys")
                    selected: cardEditor.sourceIndex === editRow.index
                    enabled: CardPreferences.canMove(editRow.index, -1) || CardPreferences.canMove(editRow.index, 1)
                    onActiveFocusChanged: {
                        if (activeFocus && cardEditor.sourceIndex < 0)
                            cardEditor.reveal(reorder)
                    }
                    Keys.onUpPressed: cardEditor.moveCard(editRow.index, -1)
                    Keys.onDownPressed: cardEditor.moveCard(editRow.index, 1)

                    MouseArea {
                        anchors.fill: parent
                        preventStealing: true
                        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        onPressed: mouse => {
                            cardEditor.viewport.cancelFlick()
                            cardEditor.pressY = mapToItem(cardEditor.viewport, mouse.x, mouse.y).y
                            cardEditor.pointerY = cardEditor.pressY
                            cardEditor.startScrollY = cardEditor.viewport.contentY
                        }
                        onPositionChanged: mouse => {
                            if (!pressed)
                                return
                            cardEditor.pointerY = mapToItem(cardEditor.viewport, mouse.x, mouse.y).y
                            if (cardEditor.sourceIndex < 0) {
                                if (Math.abs(cardEditor.pointerY - cardEditor.pressY) < Qt.styleHints.startDragDistance)
                                    return
                                cardEditor.sourceIndex = editRow.index
                            }
                            cardEditor.updateDrag()
                        }
                        onReleased: {
                            const source = cardEditor.sourceIndex
                            const step = cardEditor.targetIndex - source
                            cardEditor.sourceIndex = -1
                            if (source >= 0)
                                cardEditor.moveCard(source, step)
                        }
                        onCanceled: cardEditor.sourceIndex = -1
                    }
                }
                Text {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.leftMargin: 4
                    textFormat: Text.PlainText
                    color: cardEditor.settings.popupTextColor
                    text: editRow.cardTitle
                    font: cardEditor.settings.popupTitleFont
                    elide: Text.ElideRight
                }
                PanelSwitch {
                    id: visibilityToggle
                    theme: cardEditor.settings.theme
                    checked: editRow.shown
                    Accessible.name: cardEditor.tr("showCard").arg(editRow.cardTitle)
                    onActiveFocusChanged: { if (activeFocus) cardEditor.reveal(visibilityToggle) }
                    onToggled: {
                        const row = editRow.index
                        cardEditor.tileLimitRejected = !CardPreferences.setShown(editRow.modelData.id, checked)
                        if (cardEditor.tileLimitRejected || CardPreferences.saveFailed) {
                            checked = Qt.binding(() => editRow.shown)
                            if (cardEditor.tileLimitRejected)
                                cardEditor.reveal(tileLimitNote)
                            return
                        }
                        Qt.callLater(() => {
                            const target = cardEdits?.itemAt(row)
                            target?.visibilityButton.forceActiveFocus()
                        })
                    }
                }
            }
    }
    CenterNote {
        settings: cardEditor.settings
        visible: CardPreferences.saveFailed
        text: cardEditor.tr("saveCardsFailed")
        color: settings.errorColor
    }
    CenterButton {
        id: restoreCards
        settings: cardEditor.settings
        Layout.fillWidth: true
        glyph: "\ue166"
        text: cardEditor.tr("restoreCards")
        onClicked: {
            cardEditor.tileLimitRejected = false
            CardPreferences.restore()
        }
    }
}
