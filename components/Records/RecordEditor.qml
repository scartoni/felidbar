import QtQuick
import QtQuick.Controls

TextArea {
    required property QtObject paletteSource
    font: paletteSource.popupFont
    color: paletteSource.popupTextColor
    selectionColor: paletteSource.accentColor
    selectedTextColor: paletteSource.textOnAccentColor
    textFormat: TextEdit.PlainText
    wrapMode: TextEdit.Wrap
}
