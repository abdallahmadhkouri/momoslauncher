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
            text: Mdi.imageFrame//"M"// String.fromCharCode("0x2756")
            anchors.centerIn: parent
            font.pixelSize: 30
            color: "white"
            style: Text.Outline
            styleColor: "black"
        }
        KeyNavigation.down: launcherLdr
        KeyNavigation.right: settingsLabel
        Keys.onPressed: function (event) {
            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                backgroundmanager.open()
            }
        }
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
            text: Mdi.widgetsOutline//String.fromCharCode("0x270F")
            anchors.centerIn: parent
            font.pixelSize: 30
            color: "white"
            style: Text.Outline
            styleColor: "black"
        }
        KeyNavigation.left: bgSettings
        KeyNavigation.down: launcherLdr
        KeyNavigation.right: systemSettingsIconFocus
        Keys.onPressed: function (event) {
            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                widgetManager.layoutEditor.show()
            }
        }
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
            text: Mdi.tune//String.fromCodePoint("0x2699")
            anchors.centerIn: parent
            font.pixelSize: 30
            color: "white"
        }
        KeyNavigation.left: settingsLabel
        KeyNavigation.down: launcherLdr
        Keys.onPressed: function (event) {
            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
               settingsMenu.settingsDrawer.open()
            }
        }
    }
}
