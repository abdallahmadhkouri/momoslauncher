import QtQuick
import QtQuick.Controls

import qml.momos
import qml.momos.services
import qml.momos.utils

import widgets.digitalClock
import widgets.simpleWeather
import widgets.prayerTimes
import widgets.launcher

FocusScope {
    id: home
    property string country: "france"
    property var countryInfo
    property alias $IptoContryControlleur: _ipToCountryControlleur
    focus: true

    Connections {
        target: CityInfo
        function onCurrentCountryChanged() {
            for (var c = 0; c < CityInfo.country_city.length; c++) {
                if (CityInfo.country_city[c].name.toLowerCase(
                            ) === CityInfo.currentCountry.toLowerCase()) {
                    CityInfo.currentCity = CityInfo.country_city[c]
                    home.countryInfo = CityInfo.country_city[c]
                    console.log(JSON.stringify(home.countryInfo))
                }
            }
        }
    }

    Connections {
        target: CityInfo
        function onCurrentCityChanged() {
            prayTimeWidget.city = CityInfo.currentCity.name
            prayTimeWidget.country = home.country
            prayTimeWidget.latitude = CityInfo.currentCity.latitude
            prayTimeWidget.longitude = CityInfo.currentCity.longitude
            cityLabel.text = Util.capitalize(CityInfo.currentCity.name) ?? ''
        }
    }

    Item {
        id: _ipToCountryControlleur
        property url ipToCountryUrl: "http://ip-api.com/json/"
        function fetchCurrentCity() {
            console.log('let fetch')
            Http.checkInternet().then(function () {
                console.log('Internet?', ipToCountryUrl)
                Http.get(ipToCountryUrl).then(function (data) {
                    console.log('Fetched')
                    CityInfo.currentCity = {
                        "name": data.city.toLowerCase().split(' ').join('-'),
                        "latitude": data.lat,
                        "longitude": data.lon
                    }
                    cityLabel.text = Util.capitalize(
                                CityInfo.currentCity.name) ?? ''
                    console.log('chaning country')
                    CityInfo.currentCountry = data.country
                })
            })
        }
    }

    Component.onCompleted: $IptoContryControlleur.fetchCurrentCity()

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: "#00000000"
            }
            GradientStop {
                position: 1.0
                color: "#FF000000"
            }
        }
    }

    Popup {
        id: cityChoicePopup
        width: 400
        height: 330
        dim: true
        modal: true
        anchors.centerIn: parent
        background: Rectangle {
            color: 'black'
            opacity: .7
            radius: 8
        }
        onOpened: {
            cityListView.forceActiveFocus()
            cityListView.model = countryInfo["states"]
            swipeView.currentIndex = 0
        }

        onClosed: cityLabelFocus.forceActiveFocus()
        SwipeView {
            id: swipeView
            width: parent.width - 40
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 30
            clip: true
            interactive: false
            onFocusChanged: {
                if (focus) {
                    cityListView.forceActiveFocus()
                }
            }

            Column {
                padding: 10
                spacing: 20
                Label {
                    text: 'Choisissez une ville'
                    color: 'white'
                    font.pixelSize: 18
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                ListView {
                    id: cityListView
                    height: 230
                    clip: true
                    width: parent.width
                    interactive: false
                    keyNavigationEnabled: true
                    anchors.horizontalCenter: parent.horizontalCenter
                    highlight: Rectangle {
                        radius: 8
                        color: 'gray'
                    }
                    Keys.onPressed: function (event) {
                        if (event.key === TeleCommande.ok
                                || event.key === Qt.Key_Space) {
                            let city = cityListView.model[cityListView.currentIndex]
                            CityInfo.currentCity = city
                            cityChoicePopup.close()
                        } else if (event.key === 16777313) {
                            cityChoicePopup.close()
                        }
                    }

                    delegate: Item {
                        height: 50
                        width: cityListView.width
                        Text {
                            anchors.centerIn: parent
                            text: modelData['name'].replace(" Region",
                                                            "").replace(
                                      "Region ", "")
                            color: cityListView.currentIndex === index ? 'black' : 'white'
                            font.pixelSize: 16
                        }
                    }
                }
            }
        }
    }

    FocusZone {
        id: cityLabelFocus
        anchors.top: parent.top
        anchors.topMargin: 120
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: -6
        width: cityLabel.width + 10
        height: cityLabel.height + 10

        Text {
            id: cityLabel
            text: Util.capitalize(CityInfo.currentCity.name) ?? ''
            anchors.centerIn: parent
            font.pixelSize: 24
            color: "white"
            style: Text.Outline
            styleColor: "black"
        }
        KeyNavigation.down: launcherLdr
        KeyNavigation.up: launcherLdr
        Keys.onPressed: function (event) {
            console.log(event.key)
            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                cityChoicePopup.open()
            }
        }
    }

    Loader {
        id: digitalClockLdr
        active: false
        anchors.top: parent.top
        anchors.topMargin: 12
        anchors.horizontalCenter: parent.horizontalCenter
        DigitalClock {
            anchors.horizontalCenter: parent.horizontalCenter
        }
    }

    Loader {
        id: simpleWeatherLdr
        active: false
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -180
        anchors.left: parent.left
        anchors.leftMargin: 80
        SimpleWeather {
            city: CityInfo.currentCity.name
        }
    }

    Loader {
        id: prayerTimesLdr
        active: false
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -200
        anchors.right: parent.right
        anchors.rightMargin: 170
        PrayerTimes {
            id: prayTimeWidget
            city: CityInfo.currentCity.name
            country: home.country
            latitude: CityInfo.currentCity.latitude
            longitude: CityInfo.currentCity.longitude
        }
    }

    Loader {
        id: launcherLdr
        focus: true
        anchors.left: parent.left
        anchors.leftMargin: 60
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 50
        width: 600
        height: 400
        sourceComponent: Launcher {}
        KeyNavigation.up: cityLabelFocus
        KeyNavigation.down: cityLabelFocus
        asynchronous: true
        onLoaded: {
            digitalClockLdr.active = true
            prayerTimesLdr.active = true
            simpleWeatherLdr.active = true
        }
    }
}
