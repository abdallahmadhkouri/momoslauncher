import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QtCore

import launcher
import services


import widgets.digitalClock
import widgets.simpleWeather
import widgets.prayerTimes
import widgets.launcher

RowLayout {
    //    width: parent.width - 20
    property alias setDefault: _setDefault
    property alias bgSettings: _bgSettings
    property alias widgets: _widgets
    property alias appSettings: _appSettings
    property int spc : 0//settingsIcon.width * 0.08
    property int labelsSize: 15

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
    }
    FocusZone {
        id: _setDefault
        Layout.preferredWidth: settingsIcon.width * 1.1 + 3
        Layout.preferredHeight: settingsIcon.height * 1.1
        Layout.alignment: Qt.AlignVCenter
        opacity: widgetManager.layoutPopup.opened ? .2 : 1
        visible : !dataModel.homeBinding
        onVisibleChanged: if(!visible) _appSettings.forceActiveFocus()
        Text {
            font.family: Mdi.mdiFont.name
            textFormat: Text.RichText
            text: Mdi.homeAlertOutline
            anchors.centerIn: parent
            font.pixelSize: 30
            color: _setDefault.focus ? "black" : "orange"
            style: _setDefault.focus ? Text.Normal : Text.Outline
            styleColor: "black"
        }
        Text {
            id: _setDefaultLabel
            text: "Set as default"
            color: "white"
            style: Text.Outline
            styleColor: "black"
            font.pixelSize: labelsSize
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.bottom
            anchors.topMargin: 5
            opacity: 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.InOutQuad
                }
            }
            Component.onCompleted: opacity = _setDefault.focus ? 1 : 0
        }
        onFocusChanged: _setDefaultLabel.opacity = focus ? 1 : 0

        KeyNavigation.down: launcherLdr
        KeyNavigation.right: bgSettings
        Keys.onPressed: function (event) {
            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                if (!__platform.isAccessEnabled())
                {
                    accessibilityPopup.open()
                    openSettingsButton.forceActiveFocus()
                }
                else
                {
                    settingsMenu.open()
                }
            }
        }
    }
    FocusZone {
        id: _bgSettings
        Layout.preferredWidth: settingsIcon.width * 1.1 + 3
        Layout.preferredHeight: settingsIcon.height * 1.1
        Layout.alignment: Qt.AlignVCenter
        opacity: widgetManager.layoutPopup.opened ? .2 : 1
        Text {
            font.family: Mdi.mdiFont.name
            textFormat: Text.RichText
            text: Mdi.image
            anchors.centerIn: parent
            font.pixelSize: 30
            color: _bgSettings.focus ? "black" : "lightgrey"
            style: _bgSettings.focus ? Text.Normal : Text.Outline
            styleColor: "black"
        }
        Text {
            id: bgSettingsLabel
            text: "Background"
            color: "white"
            style: Text.Outline
            styleColor: "black"
            font.pixelSize: labelsSize
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.bottom
            anchors.topMargin: 5
            opacity: 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.InOutQuad
                }
            }
            Component.onCompleted: opacity = _bgSettings.focus ? 1 : 0
        }
        onFocusChanged: bgSettingsLabel.opacity = focus ? 1 : 0

        KeyNavigation.left: _setDefault?? setDefaultLabel
        KeyNavigation.down: launcherLdr
        KeyNavigation.right: widgets
        Keys.onPressed: function (event) {
            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                backgroundmanager.open()
            }
        }
    }

    FocusZone {
        id: _widgets
        Layout.preferredWidth: settingsIcon.width * 1.1  + 3
        Layout.preferredHeight: settingsIcon.height * 1.1
        Layout.alignment: Qt.AlignVCenter
        opacity: widgetManager.layoutPopup.opened ? .2 : 1
        Text {
            font.family: Mdi.mdiFont.name
            textFormat: Text.RichText
            text: Mdi.widgetsOutline
            anchors.centerIn: parent
            font.pixelSize: 30
            color: _widgets.focus ? "black" : "lightgrey"
            style: _widgets.focus ? Text.Normal : Text.Outline
            styleColor: "black"
        }
        Text {
            id: widgetsLabel
            text: "Widgets"
            color: "white"
            style: Text.Outline
            styleColor: "black"
            font.pixelSize: labelsSize
            opacity: 0
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.bottom
            anchors.topMargin: 5

            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.InOutQuad
                }
            }
            Component.onCompleted: opacity = _widgets.focus ? 1 : 0
        }
        onFocusChanged: widgetsLabel.opacity = focus ? 1 : 0
        KeyNavigation.left: bgSettings
        KeyNavigation.down: launcherLdr
        KeyNavigation.right: appSettings
        Keys.onPressed: function (event) {
            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                widgetManager.layoutEditor.show()
            }
        }
    }
    //    Item {
    //        Layout.preferredWidth: spc
    //    }
    FocusZone {
        id: _appSettings
        Layout.preferredWidth: settingsIcon.width * 1.1 + 3
        Layout.preferredHeight: settingsIcon.height * 1.1 //+ 3
        Layout.alignment: Qt.AlignVCenter
        opacity: widgetManager.layoutPopup.opened ? .2 : 1
        Text {
            id: settingsIcon
            font.family: Mdi.mdiFont.name
            textFormat: Text.RichText
            text: Mdi.tune
            anchors.centerIn: parent
            font.pixelSize: 30
            color: _appSettings.focus ? "black" : "lightgrey"
            style: _appSettings.focus ? Text.Normal : Text.Outline
            styleColor: "black"
        }
        Text {
            id: systemSettingsLabel
            text: "Settings"
            color: "white"
            style: Text.Outline
            styleColor: "black"
            font.pixelSize: labelsSize
            opacity: 0
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.bottom
            anchors.topMargin: 5

            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.InOutQuad
                }
            }
            Component.onCompleted: opacity = _appSettings.focus ? 1 : 0
        }
        onFocusChanged: systemSettingsLabel.opacity = focus ? 1 : 0

        KeyNavigation.left: widgets
        KeyNavigation.down: launcherLdr
        Keys.onPressed: function (event) {
            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                settingsMenu.open()
            }
        }
    }
    Item {
        Layout.preferredWidth: spc/2
    }
}
