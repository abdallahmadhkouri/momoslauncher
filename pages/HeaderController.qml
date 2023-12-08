import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import QtCore
import momoslaunchermain
import services

RowLayout {
    property alias appSettings: _appSettings
    property alias bgSettings: _bgSettings
    property int labelsSize: 16
    property alias setDefault: _setDefault
    property alias widgets: _widgets

    spacing: 20

    FocusZone {
        id: _setDefault

        KeyNavigation.down: launcherLdr
        KeyNavigation.right: bgSettings
        Layout.preferredHeight: settingsIcon.height * 1.1
        Layout.preferredWidth: settingsIcon.width * 1.1 + 3
        opacity: widgetManager.layoutPopup.opened ? .2 : 1
        visible: !dataModel.homeBinding

        Keys.onPressed: function (event) {
            window.resetInactivity();
            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                if (!__platform.isAccessEnabled()) {
                    accessibilityPopup.open();
                    openSettingsButton.forceActiveFocus();
                    event.accepted = true;
                } else if (event.key === TeleCommande.back) {
                    event.accepted = true;
                } else {
                    settingsMenu.open();
                }
            }
        }
        onFocusChanged: _setDefaultLabel.opacity = focus ? 1 : 0

        // Text {
        //     anchors.centerIn: parent
        //     color: _setDefault.focus ? "black" : "orange"
        //     font.family: Mdi.mdiFont.name
        //     font.pixelSize: 30
        //     style: _setDefault.focus ? Text.Normal : Text.Outline
        //     styleColor: "black"
        //     text: Mdi.homeAlertOutline
        //     textFormat: Text.RichText
        // }
        Image {
            anchors.centerIn: parent
            asynchronous: true
            source: "../images/add_home_FILL0_wght500_GRAD0_opsz24.png"
        }
        Text {
            id: _setDefaultLabel

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.bottom
            anchors.topMargin: 5
            color: "white"
            font.pixelSize: labelsSize
            opacity: 0
            style: Text.Outline
            styleColor: "black"
            text: "Set as default"

            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.InOutQuad
                }
            }

            Component.onCompleted: opacity = _setDefault.focus ? 1 : 0
        }
    }
    FocusZone {
        id: _bgSettings

        KeyNavigation.down: launcherLdr
        KeyNavigation.left: _setDefault ?? setDefaultLabel
        KeyNavigation.right: widgets
        Layout.preferredHeight: settingsIcon.height * 1.1
        Layout.preferredWidth: settingsIcon.width * 1.1 + 3
        opacity: widgetManager.layoutPopup.opened ? .2 : 1

        Keys.onPressed: function (event) {
            window.resetInactivity();
            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                backgroundmanager.open();
                backgroundmanager.forceActiveFocus();
            } else if (event.key === TeleCommande.back) {
                event.accepted = true;
            }
        }
        onFocusChanged: bgSettingsLabel.opacity = focus ? 1 : 0

        // Text {
        //     anchors.centerIn: parent
        //     color: _bgSettings.focus ? "black" : "lightgrey"
        //     font.family: Mdi.mdiFont.name
        //     font.pixelSize: 30
        //     style: _bgSettings.focus ? Text.Normal : Text.Outline
        //     styleColor: "black"
        //     text: Mdi.image
        //     textFormat: Text.RichText
        // }
        Image {
            anchors.centerIn: parent
            asynchronous: true
            source: "../images/image_FILL0_wght500_GRAD0_opsz24.png"
        }
        Text {
            id: bgSettingsLabel

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.bottom
            anchors.topMargin: 5
            color: "white"
            font.pixelSize: 0
            opacity: 0
            style: Text.Outline
            styleColor: "black"
            text: "Background"

            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.InOutQuad
                }
            }

            Component.onCompleted: opacity = _bgSettings.focus ? 1 : 0
        }
    }
    FocusZone {
        id: _widgets

        KeyNavigation.down: launcherLdr
        KeyNavigation.left: bgSettings
        KeyNavigation.right: appSettings
        Layout.preferredHeight: settingsIcon.height * 1.1
        Layout.preferredWidth: settingsIcon.width * 1.1 + 3
        opacity: widgetManager.layoutPopup.opened ? .2 : 1

        Keys.onPressed: function (event) {
            window.resetInactivity();
            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                widgetManager.layoutEditor.show();
            } else if (event.key === TeleCommande.back) {
                event.accepted = true;
            }
        }
        onFocusChanged: widgetsLabel.opacity = focus ? 1 : 0

        // Text {
        //     anchors.centerIn: parent
        //     color: _widgets.focus ? "black" : "lightgrey"
        //     font.family: Mdi.mdiFont.name
        //     font.pixelSize: 30
        //     style: _widgets.focus ? Text.Normal : Text.Outline
        //     styleColor: "black"
        //     text: Mdi.widgetsOutline
        //     textFormat: Text.RichText
        // }
        Image {
            anchors.centerIn: parent
            asynchronous: true
            source: "../images/widgets_FILL0_wght500_GRAD0_opsz24.png"
        }
        Text {
            id: widgetsLabel

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.bottom
            anchors.topMargin: 5
            color: "white"
            font.pixelSize: labelsSize
            opacity: 0
            style: Text.Outline
            styleColor: "black"
            text: "Widgets"

            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.InOutQuad
                }
            }

            Component.onCompleted: opacity = _widgets.focus ? 1 : 0
        }
    }
    FocusZone {
        id: _appSettings

        KeyNavigation.down: launcherLdr
        KeyNavigation.left: widgets
        Layout.preferredHeight: settingsIcon.height * 1.1 //+ 3
        Layout.preferredWidth: settingsIcon.width * 1.1 + 3
        opacity: widgetManager.layoutPopup.opened ? .2 : 1

        Keys.onPressed: function (event) {
            window.resetInactivity();
            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space || event.key === Qt.Key_Return) {
                settingsMenu.open();
            } else if (event.key === TeleCommande.back) {
                event.accepted = true;
            }
        }
        onFocusChanged: {
            systemSettingsLabel.opacity = focus ? 1 : 0;
        }

        // Text {
        //     id: settingsIcon

        //     anchors.centerIn: parent
        //     color: _appSettings.focus ? "black" : "lightgrey"
        //     font.family: Mdi.mdiFont.name
        //     font.pixelSize: 30
        //     style: _appSettings.focus ? Text.Normal : Text.Outline
        //     styleColor: "black"
        //     text: Mdi.tune
        //     textFormat: Text.RichText
        // }
        Image {
            id: settingsIcon

            anchors.centerIn: parent
            asynchronous: true
            source: "../images/tune_FILL0_wght500_GRAD0_opsz24.png"
        }
        Text {
            id: systemSettingsLabel

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.bottom
            anchors.topMargin: 5
            color: "white"
            font.pixelSize: labelsSize
            opacity: 0
            style: Text.Outline
            styleColor: "black"
            text: "Settings"

            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.InOutQuad
                }
            }

            Component.onCompleted: opacity = _appSettings.focus ? 1 : 0
        }
    }
}
