import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import QtCore
import momoslaunchermain
import services

Item {
    id: row

    property alias appSettings: _appSettings
    property alias bgSettings: _bgSettings
    property int labelsSize: 16
    property int opacityAll: widgetManager.layoutPopup.opened ? .2 : 1
    property int pHeight: 32
    property int pWidth: 32
    property alias setDefault: _setDefault
    property alias widgets: _widgets

    Rectangle {
        anchors.fill: itms

        // anchors.rightMargin: 12
        color: "black"
        opacity: 0.15
        radius: 8
        z: -3
    }
    RowLayout {
        id: itms

        anchors.right: parent.right
        anchors.top: parent.top

        // opacity: widgetManager.layoutPopup.opened ? .2 : 1
        spacing: 11

        FocusZone {
            id: _setDefault

            KeyNavigation.down: launcherLdr
            KeyNavigation.right: bgSettings
            Layout.preferredHeight: pHeight
            Layout.preferredWidth: pWidth
            iconColor: focus ? "black" : "orange"
            iconTxt: "Set default"
            // iconUrl: "../images/home-alert-outline-custom.png"
            iconUrl: "../images/home-alert-custom.png"
            opacity: widgetManager.layoutPopup.opened ? .2 : 1
            visible: !dataModel.homeBinding

            Keys.onPressed: function (event) {
                window.resetInactivity();
                if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return) {
                    if (!__platform.isAccessEnabled()) {
                        accessibilityPopup.open();
                        event.accepted = true;
                    } else if (event.key === TeleCommande.back) {
                        event.accepted = true;
                    } else {
                        settingsMenu.open();
                    }
                }
            }
        }
        FocusZone {
            id: _bgSettings

            KeyNavigation.down: launcherLdr
            KeyNavigation.left: _setDefault ?? setDefaultLabel
            KeyNavigation.right: widgets
            Layout.preferredHeight: row.pHeight
            Layout.preferredWidth: row.pWidth
            iconColor: focus ? "black" : "white"
            iconTxt: "Background"
            // iconUrl: "../images/image_FILL0_wght500_GRAD0_opsz24.png"
            iconUrl: "../images/image-custom.png"
            opacity: widgetManager.layoutPopup.opened ? .2 : 1

            Keys.onPressed: function (event) {
                window.resetInactivity();
                if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return) {
                    backgroundmanager.open();
                    backgroundmanager.forceActiveFocus();
                } else if (event.key === TeleCommande.back) {
                    event.accepted = true;
                }
            }
        }
        FocusZone {
            id: _widgets

            KeyNavigation.down: launcherLdr
            KeyNavigation.left: bgSettings
            KeyNavigation.right: appSettings
            Layout.preferredHeight: row.pHeight
            Layout.preferredWidth: row.pWidth
            iconColor: focus ? "black" : "white"
            iconTxt: "Widgets"
            // iconUrl: "../images/widgets_FILL0_wght500_GRAD0_opsz24.png"
            iconUrl: "../images/widgets-custom.png"
            opacity: widgetManager.layoutPopup.opened ? .2 : 1

            Keys.onPressed: function (event) {
                window.resetInactivity();
                if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return) {
                    widgetManager.layoutEditor.show();
                } else if (event.key === TeleCommande.back) {
                    event.accepted = true;
                }
            }
        }
        FocusZone {
            id: _appSettings

            KeyNavigation.down: launcherLdr
            KeyNavigation.left: widgets
            Layout.preferredHeight: row.pHeight
            Layout.preferredWidth: row.pWidth
            iconColor: focus ? "black" : "white"
            iconTxt: "Settings"
            // iconUrl: "../images/tune_FILL0_wght500_GRAD0_opsz24.png"
            iconUrl: "../images/cog-custom.png"
            opacity: widgetManager.layoutPopup.opened ? .2 : 1

            Keys.onPressed: function (event) {
                window.resetInactivity();
                if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return) {
                    settingsMenu.open();
                } else if (event.key === TeleCommande.back) {
                    event.accepted = true;
                }
            }
        }
    }
}
