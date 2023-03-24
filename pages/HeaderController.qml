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
    width: parent.width - 20
    property alias bgSettings: _bgSettings
    property alias settingsLabel: _settingsLabel
    property alias systemSettingsIconFocus: _systemSettingsIconFocus
    property int spc : settingsIcon.width /9

    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
    }
    FocusZone {
        id: _bgSettings
        Layout.preferredWidth: settingsIcon.width + 3
        Layout.preferredHeight: settingsIcon.height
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

        KeyNavigation.down: launcherLdr
        KeyNavigation.right: settingsLabel
        Keys.onPressed: function (event) {
            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                backgroundmanager.open()
            }
        }
    }
    Item {
        Layout.preferredWidth: spc
    }
    FocusZone {
        id: _settingsLabel
        Layout.preferredWidth: settingsIcon.width + 3
        Layout.preferredHeight: settingsIcon.height
        Layout.alignment: Qt.AlignVCenter
        opacity: widgetManager.layoutPopup.opened ? .2 : 1
        Text {
            font.family: Mdi.mdiFont.name
            textFormat: Text.RichText
            text: Mdi.widgets
            anchors.centerIn: parent
            font.pixelSize: 30
            color: _settingsLabel.focus ? "black" : "lightgrey"
            style: _settingsLabel.focus ? Text.Normal : Text.Outline
            styleColor: "black"
        }
        Text {
            id: settingsLabelLabel
            text: "Widgets"
            color: "white"
            style: Text.Outline
            styleColor: "black"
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
            Component.onCompleted: opacity = _settingsLabel.focus ? 1 : 0
        }
        onFocusChanged: settingsLabelLabel.opacity = focus ? 1 : 0
        KeyNavigation.left: bgSettings
        KeyNavigation.down: launcherLdr
        KeyNavigation.right: systemSettingsIconFocus
        Keys.onPressed: function (event) {
            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                widgetManager.layoutEditor.show()
            }
        }
    }
    Item {
        Layout.preferredWidth: spc
    }
    FocusZone {
        id: _systemSettingsIconFocus
        Layout.preferredWidth: settingsIcon.width + 3
        Layout.preferredHeight: settingsIcon.height
        Layout.alignment: Qt.AlignVCenter
        opacity: widgetManager.layoutPopup.opened ? .2 : 1
        Text {
            id: settingsIcon
            font.family: Mdi.mdiFont.name
            textFormat: Text.RichText
            text: Mdi.tune
            anchors.centerIn: parent
            font.pixelSize: 30
            color: _systemSettingsIconFocus.focus ? "black" : "lightgrey"
            style: _systemSettingsIconFocus.focus ? Text.Normal : Text.Outline
            styleColor: "black"
        }
        Text {
            id: systemSettingsLabel
            text: "Settings"
            color: "white"
            style: Text.Outline
            styleColor: "black"
            opacity: 0
            anchors.horizontalCenter: settingsIcon.horizontalCenter
            anchors.top: settingsIcon.bottom
            anchors.topMargin: 5

            Behavior on opacity {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.InOutQuad
                }
            }
            Component.onCompleted: opacity = _systemSettingsIconFocus.focus ? 1 : 0
        }
        onFocusChanged: systemSettingsLabel.opacity = focus ? 1 : 0

        KeyNavigation.left: settingsLabel
        KeyNavigation.down: launcherLdr
        Keys.onPressed: function (event) {
            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                settingsMenu.settingsDrawer.open()
            }
        }
    }
    Item {
        Layout.preferredWidth: spc/2
    }
}
