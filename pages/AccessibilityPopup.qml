import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import momoslaunchermain

Popup {
    id: accessibilityPopup

    anchors.centerIn: parent
    closePolicy: Popup.NoAutoClose
    focus: false
    height: 300
    modal: true
    width: 400

    Overlay.modal: Rectangle {
        color: "#aa000000"
    }

    onOpened: openSettingsButton.forceActiveFocus()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 20
        spacing: 20

        Text {
            id: popupTxt

            // Accessibility (2026-10-10, P1): the instructions a screen reader should read out.
            Accessible.role: Accessible.StaticText
            Accessible.name: "Accessibility service required"
            Accessible.description: text

            Layout.fillWidth: true
            color: Material.primaryTextColor
            font.pixelSize: 18
            text: "To use this app, you need to enable the accessibility service. Please follow these steps:\n\n1. Open 'Settings'\n2. Go to 'Accessibility'\n3. Find and enable 'Your App Name'"
            wrapMode: Text.Wrap
        }
        MomosButton {
            id: openSettingsButton

            focus: true
            text: "Open Accessibility Settings"
            textSize: 20

            Keys.onPressed: function (event) {
                if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return) {
                    event.accepted = true;
                    accessibilityPopup.close();
                    __platform.launchAccessibilitySettings();
                }
                if (event.key === TeleCommande.back || event.key === Qt.Key_Escape) /*|| event.key === TeleCommande.right*/                                                                                                                                                                              {
                    event.accepted = true;
                    accessibilityPopup.close();
                    head.setDefault.forceActiveFocus();
                }
            }
        }
    }
}
