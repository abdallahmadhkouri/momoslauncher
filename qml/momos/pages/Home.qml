import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Qt.labs.settings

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

    // SETTINGS TEMP
    property bool homeBinding: undefined
    onHomeBindingChanged: {
        if(homeBinding) {
            __platform.sendCode(25)
        } else {
            __platform.sendCode(26)
        }
    }
    //

    Settings {
        id: settings
        property bool homeBinding: true
    }

    focus: true

    Connections {
        target: CityInfo
        function onCurrentCountryChanged() {
            for (var c = 0; c < CityInfo.country_city.length; c++) {
                if (CityInfo.country_city[c].name.toLowerCase(
                            ) === CityInfo.currentCountry.toLowerCase()) {
                    home.countryInfo = CityInfo.country_city[c]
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
            Http.checkInternet().then(function () {
                Http.get(ipToCountryUrl).then(function (data) {
                    CityInfo.currentCity = {
                        "name": data.city.toLowerCase().split(' ').join('-'),
                        "latitude": data.lat,
                        "longitude": data.lon
                    }
                    cityLabel.text = Util.capitalize(
                                CityInfo.currentCity.name) ?? ''
                    CityInfo.currentCountry = data.country
                })
            })
        }
    }

    Component.onCompleted: {
        $IptoContryControlleur.fetchCurrentCity()
        home.homeBinding = settings.homeBinding
    }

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

    Popup {
        id: settingsPopup
        width: parent.width
        height: parent.height
        dim: true
        modal: true
        anchors.centerIn: parent
        padding: 0
        background: Rectangle {
            color: 'black'
            opacity: .9
        }
        onOpened: {
            settingListView.forceActiveFocus()
        }

        onClosed: cityLabelFocus.forceActiveFocus()

        ColumnLayout {
            anchors.fill: parent
            spacing: 0
            Rectangle {
                color: "#1a1919"
                opacity: .8
                Layout.fillWidth: true
                Layout.preferredHeight: 60
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 2
                    color: 'black'
                }

                Label {
                    text: 'Settings'
                    anchors.centerIn: parent
                    color: 'white'
                    font.pixelSize: 24
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Rectangle {
                    color: "#1a1919"
                    opacity: .8
                    Layout.fillHeight: true
                    Layout.preferredWidth: 160
                    ListView {
                        id: settingListView
                        anchors.fill: parent
                        keyNavigationEnabled: true
                        model: ["General", "Commande Controlleur"]
                        highlight: Rectangle {
                            color: "#424242"
                        }
                        highlightMoveDuration: 10
                        Keys.onRightPressed: {
                            settingsContent.children[currentIndex].up()
                        }

                        delegate: Button {
                            width: settingListView.width
                            height: 60
                            font.pixelSize: 18
                            background: Rectangle {
                                color: 'transparent'
                            }

                            Label {
                                anchors.centerIn: parent
                                width: parent.width
                                horizontalAlignment: Label.AlignHCenter
                                text: modelData
                                wrapMode: Label.WordWrap
                                color: 'white'
                            }
                        }
                    }
                }

                StackLayout {
                    id: settingsContent
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    currentIndex: settingListView.currentIndex
                    Keys.onLeftPressed: {
                        settingListView.forceActiveFocus()
                    }

                    Item {
                        function up() {
                            console.log('here')
                        }
                        Column {


                            padding: 10
                            spacing: 10
                            Label {
                                text: 'General - Settings'
                                color: 'white'
                                font.pixelSize: 22
                            }
                        }
                    }
                    Item {
                        function up() {
                            homeButtonSettings.forceActiveFocus()
                        }

                        Column {
                            width: parent.width - 20
                            padding: 10
                            spacing: 10
                            Label {
                                text: 'Commande - Settings'
                                color: 'white'
                                font.bold: true
                                font.pixelSize: 22
                            }
                            FocusZone {
                                id: homeButtonSettings
                                width: parent.width
                                height: 40
                                Keys.onPressed: function(event) {
                                    if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                                        home.homeBinding = !home.homeBinding
                                        settings.homeBinding = home.homeBinding
                                    }
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    Label {
                                        text: 'Home Button Binding'
                                        color: 'white'
                                        leftPadding: 2
                                        font.pixelSize: 18
                                        Layout.fillWidth: true
                                    }
                                    Switch {
                                        id: homeBingSwitch
                                        focus: true
                                        checked: home.homeBinding
                                        height: 30
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

    }

    FocusZone {
        id: systemSettingsIconFocus
        anchors.top: parent.top
        anchors.topMargin: 8
        anchors.right: parent.right
        anchors.rightMargin: 12
        width: settingsIcon.width + 3
        height: settingsIcon.height
        Text {
            id: settingsIcon
            text: String.fromCodePoint("0x2699")
            anchors.centerIn: parent
            font.pixelSize: 34
            color: "white"
        }
        KeyNavigation.down: cityLabelFocus
        KeyNavigation.left: settingsLabel
        Keys.onPressed:function(event) {
            console.log(event.key)
            if(event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                __platform.launchSettings()
            }
        }
    }

    FocusZone {
        id: settingsLabel
        anchors.top: parent.top
        anchors.topMargin: 10
        x: 20
        width: 200
        height: 40

        Text {
            text: "Settings"
            anchors.centerIn: parent
            font.pixelSize: 24
            color: "white"
            style: Text.Outline
            styleColor: "black"
        }
        KeyNavigation.down: cityLabelFocus
        KeyNavigation.up: launcherLdr
        KeyNavigation.right: systemSettingsIconFocus
        Keys.onPressed: function (event) {
            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                 settingsPopup.open()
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
        KeyNavigation.up: settingsLabel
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
        KeyNavigation.down: settingsLabel
        asynchronous: true
        onLoaded: {
            digitalClockLdr.active = true
            prayerTimesLdr.active = true
            simpleWeatherLdr.active = true
        }
    }
}
