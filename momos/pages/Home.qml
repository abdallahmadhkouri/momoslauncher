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

//import Qt.labs.settings

FocusScope {
    id: home
    focus: true
    property string country: "france"
    property var countryInfo
    property alias $IptoContryControlleur: _ipToCountryControlleur
    signal closing(var close)

    // SETTINGS TEMP
    property bool homeBinding: undefined
    onHomeBindingChanged: if (Qt.platform.os === "android") {
        if (homeBinding) {
            __platform.sendCode(25)
        } else {
            __platform.sendCode(26)
        }
    }
    onClosing: function (close) {
        if (cityChoicePopup.visible) {
            cityChoicePopup.close()
        }

        if (widgetManager.appEditorChoosePopup.visible) {
            widgetManager.appEditorChoosePopup.close()
        } else if (widgetManager.layoutPopup.visible) {
            widgetManager.layoutPopup.close()
        }

        if (settingsPopup.visible) {
            settingsPopup.close()
        }

        close.accepted = false
    }

    Settings {
        id: settings
        property bool homeBinding: true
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

    Connections {
        target: CityInfo
        function onCurrentCountryChanged() {
            //console.log('changed')
            for (var c = 0; c < CityInfo.country_city.length; c++) {
                if (CityInfo.country_city[c].name.toLowerCase(
                            ) === CityInfo.currentCountry.toLowerCase()) {
//                    console.log('Here',
//                                JSON.stringify(CityInfo.country_city[c]))
                    home.countryInfo = CityInfo.country_city[c]
                }
            }
        }
    }

    Item {
        id: _ipToCountryControlleur
        property url ipToCountryUrl: "http://ip-api.com/json/"
        function fetchCurrentCity() {
            Http.checkInternet().then(function () {
                Http.get(ipToCountryUrl).then(function (data) {
                    CityInfo.currentCity = {
                        "name": data.city.toLowerCase().split(' ').join('-'),
                        "latitude": data.lat,
                        "longitude": data.lon
                    }
                    CityInfo.currentCountry = data.country
                })
            })
        }
    }

    HeaderController {
        id: head
        anchors.horizontalCenter: parent.horizontalCenter
        height: 50
        spacing: 14
    }

    CityChoicePopup {
        id: cityChoicePopup
        anchors.centerIn: parent
        height: 330
        width: 400
        onOpened: {
            model = countryInfo["states"]
        }
    }

    SettingsPopup {
        id: settingsPopup
        anchors.centerIn: parent
        height: parent.height
        width: parent.width
        onClosed: head.systemSettingsIconFocus.forceActiveFocus()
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
        sourceComponent: Launcher {}
        KeyNavigation.up: head.systemSettingsIconFocus
        asynchronous: true
    }

    Rectangle {
        width: 8
        height: 68
        color: "grey"
        visible: launcherLdr.activeFocus
        anchors.left: launcherLdr.left
        anchors.leftMargin: -18
        anchors.bottom: launcherLdr.bottom
        anchors.bottomMargin: 12
    }

    Component.onCompleted: {
        $IptoContryControlleur.fetchCurrentCity()
        home.homeBinding = settings.homeBinding
    }
}
