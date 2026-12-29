pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Bluetooth"
import "../../themes/ColorSchemes"

ColumnLayout {
    id: pairingPanel
    required property var settings
    required property BluetoothPairing pairing

    component PairingField: TextField {
        id: field

        Layout.fillWidth: true
        implicitHeight: 40
        leftPadding: 11
        rightPadding: 11
        maximumLength: 256
        font: pairingPanel.settings.popupFont
        color: pairingPanel.settings.popupTextColor
        placeholderTextColor: pairingPanel.settings.popupSecondaryTextColor
        selectByMouse: true
        Accessible.name: placeholderText
        background: Rectangle {
            radius: 10
            color: pairingPanel.settings.popupCardColor
            border.width: field.activeFocus ? 1 : 0
            border.color: pairingPanel.settings.accentColor
        }
    }

    spacing: pairingPanel.settings.controlGap
    readonly property string kind: pairing.prompt?.kind ?? ""
    readonly property bool answerNeeded: kind !== "" && !pairing.accepted
    readonly property bool enterPin: answerNeeded && kind === "ProvidePin"
    readonly property bool enterCredential: answerNeeded && kind === "ProvidePasswordCredential"

    function submit() {
        if (!confirmPairing.enabled)
            return
        pairing.respond(true, pairingPin.text, pairingUser.text, pairingPassword.text)
        clearFields()
    }

    function clearFields() {
        pairingPin.clear()
        pairingUser.clear()
        pairingPassword.clear()
    }

    function focusPrompt() {
        if (!visible)
            return
        if (enterPin)
            pairingPin.forceActiveFocus(Qt.OtherFocusReason)
        else if (enterCredential)
            pairingUser.forceActiveFocus(Qt.OtherFocusReason)
    }

    Component.onCompleted: Qt.callLater(focusPrompt)
    Connections {
        target: pairingPanel.pairing
        function onPromptChanged() {
            pairingPanel.clearFields()
            Qt.callLater(pairingPanel.focusPrompt)
        }
    }
    Text {
        textFormat: Text.PlainText
        color: pairingPanel.settings.popupTextColor
        Layout.fillWidth: true
        text: ColorSchemes.translate("bluetooth.pairingDevice").arg(pairingPanel.pairing.deviceName)
        wrapMode: Text.Wrap
        font: pairingPanel.settings.popupTitleFont
        Accessible.role: Accessible.Heading
    }
    CenterNote {
        settings: pairingPanel.settings
        text: {
            if (pairingPanel.kind === "DisplayPin")
                return ColorSchemes.translate(pairingPanel.pairing.accepted ? "bluetooth.pairingTypePinOnDevice" : "bluetooth.pairingDisplayPin")
            if (!pairingPanel.answerNeeded)
                return ColorSchemes.translate("bluetooth.pairingWaiting")
            const messages = { ProvidePin: "pairingEnterPin", ConfirmPinMatch: "pairingComparePin",
                ConfirmOnly: "pairingAuthorize", ProvidePasswordCredential: "pairingEnterCredentials" }
            return ColorSchemes.translate("bluetooth." + (messages[pairingPanel.kind] ?? "pairingWaiting"))
        }
    }
    Text {
        textFormat: Text.PlainText
        color: pairingPanel.settings.popupTextColor
        visible: text !== "" && (pairingPanel.kind === "DisplayPin" || pairingPanel.kind === "ConfirmPinMatch")
        text: pairingPanel.pairing.prompt?.pin ?? ""
        font: pairingPanel.settings.headingFont
        Accessible.name: ColorSchemes.translate("bluetooth.pairingPin") + ": " + text
    }
    PairingField {
        id: pairingPin
        visible: pairingPanel.enterPin
        placeholderText: ColorSchemes.translate("bluetooth.pairingPin")
        echoMode: TextInput.Password
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        onAccepted: pairingPanel.submit()
    }
    PairingField {
        id: pairingUser
        visible: pairingPanel.enterCredential
        placeholderText: ColorSchemes.translate("bluetooth.pairingUsername")
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        onAccepted: pairingPassword.forceActiveFocus(Qt.TabFocusReason)
    }
    PairingField {
        id: pairingPassword
        visible: pairingPanel.enterCredential
        placeholderText: ColorSchemes.translate("bluetooth.pairingPassword")
        echoMode: TextInput.Password
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
        onAccepted: pairingPanel.submit()
    }
    RowLayout {
        Layout.alignment: Qt.AlignRight
        CenterButton {
            settings: pairingPanel.settings
            text: ColorSchemes.translate("common.cancel")
            onClicked: pairingPanel.pairing.cancel()
        }
        CenterButton {
            settings: pairingPanel.settings
            id: confirmPairing
            visible: pairingPanel.answerNeeded
            enabled: visible && !pairingPanel.pairing.sending
                && (!pairingPanel.enterPin || pairingPin.length > 0)
                && (!pairingPanel.enterCredential || (pairingUser.length > 0 && pairingPassword.length > 0))
            selected: true
            text: ColorSchemes.translate(pairingPanel.kind === "DisplayPin" ? "bluetooth.pairingContinue" : "bluetooth.pairingConfirm")
            onClicked: pairingPanel.submit()
        }
    }
}
