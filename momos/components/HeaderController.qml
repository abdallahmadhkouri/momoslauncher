import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QtCore

import momos
import momos.services


import widgets.digitalClock
import widgets.simpleWeather
import widgets.prayerTimes
import widgets.launcher

RowLayout {
    width: parent.width - 20
//    property alias cityLabel: _cityLabel
    property alias bgSettings: _bgSettings
    property alias settingsLabel: _settingsLabel
    property alias systemSettingsIconFocus: _systemSettingsIconFocus
//    Item {
//        id: cityLabelFocus
//        Layout.preferredWidth: cityLabel.width + 10
//        height: cityLabel.height + 10
//        Layout.alignment: Qt.AlignVCenter
//        visible: true
//        Text {
//            id: _cityLabel
//            text: Util.capitalize(CityInfo.currentCity.name) ?? ''
//            anchors.centerIn: parent
//            font.pixelSize: 21
//            color: "white"
//            style: Text.Outline
//            styleColor: "black"
//        }
//        Keys.onPressed: function (event) {
//            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
//                cityChoicePopup.open()
//            }
//        }
//    }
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
            text: String.fromCharCode("0x2756")
            anchors.centerIn: parent
            font.pixelSize: 34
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
            text: String.fromCharCode("0x270F")
            anchors.centerIn: parent
            font.pixelSize: 34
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
            text: String.fromCodePoint("0x2699")
            anchors.centerIn: parent
            font.pixelSize: 34
            color: "white"
        }
        KeyNavigation.left: settingsLabel
        KeyNavigation.down: launcherLdr
        Keys.onPressed: function (event) {
            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                //settingsPopup.open()
                settingsDrawer.open()

                //__platform.launchSettings()
            }
        }
    }

//    Connections {
//        target: CityInfo
////        function onCurrentCityChanged() {
////            _cityLabel.text = Util.capitalize(CityInfo.currentCity.name) ?? ''
////        }
//    }
}
