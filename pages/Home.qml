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

//import Qt.labs.settings

FocusScope {
    id: home
    focus: true

    //TODO: migrate variables to DataModel
    property string country: "france"
    property var countryInfo
//    property alias $IptoContryController: _ipToCountryController
    signal closing(var close)


    onClosing: function (close) {
        if (widgetManager.appEditorChoosePopup.visible) {
            widgetManager.appEditorChoosePopup.close()
        } else if (widgetManager.layoutPopup.visible) {
            widgetManager.layoutPopup.close()
        }
        close.accepted = false
    }

    Settings {
        id: settings
//        property bool homeBinding: true
        property string layoutPos1: widgetManager.layoutPos1
        property string layoutPos2: widgetManager.layoutPos2
        property string layoutPos3: widgetManager.layoutPos3
        property string layoutPos4: widgetManager.layoutPos4
        property string layoutPos5: widgetManager.layoutPos5
        property string layoutPos6: widgetManager.layoutPos6
    }

    WidgetManager {
        id: widgetManager
        y: 10
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - 20
        height: parent.height - 200

        layoutPos1: settings.layoutPos1
        layoutPos2: settings.layoutPos2
        layoutPos3: settings.layoutPos3
        layoutPos4: settings.layoutPos4
        layoutPos5: settings.layoutPos5
        layoutPos6: settings.layoutPos6

        layoutPopup.onClosed: home.forceActiveFocus()
    }

    HeaderController {
        id: head
        width: parent.width - 20
        anchors.top: parent.top
        anchors.topMargin: 18
        anchors.horizontalCenter: parent.horizontalCenter
//        height: 60
        spacing: 20
    }

    Loader {
        id: launcherLdr
        focus: true
        opacity: widgetManager.layoutPopup.opened ? .2 : 1
        anchors.left: parent.left
        anchors.leftMargin: 60
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 30
        width: 600
        height: 400
        sourceComponent: Launcher {
        }
        Keys.onUpPressed:launcherLdr.item.addingListOpened ? print("addingList opened"): head.appSettings.forceActiveFocus()
        asynchronous: true
    }

//    Rectangle {
//        width: 8
//        height: 68
//        color: "grey"
//        visible: launcherLdr.activeFocus
//        anchors.left: launcherLdr.left
//        anchors.leftMargin: -18
//        anchors.bottom: launcherLdr.bottom
//        anchors.bottomMargin: 12
//    }
}
