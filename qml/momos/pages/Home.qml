import QtQuick
import QtQuick.Controls

import qml.momos
import qml.momos.services

import widgets.digitalClock
import widgets.simpleWeather
import widgets.prayerTimes
import widgets.launcher

FocusScope {
    id: home
    property string city //: "montigny-le-bretonneux"
    property string country //: "france"
    property variant countries: [
        {"name": "Mali", "cities": ["Segou","Bamako","Kayes","Koulikoro","Kidal"]},
        {"name": "France", "cities": ["Paris","Lyon"]},
        {"name": "Tunisie", "cities": ["tunis"]}
    ]
    property alias $IptoContryControlleur: _ipToCountryControlleur
    focus: true
    Item {
        id: _ipToCountryControlleur
        property url ipToCountryUrl: "http://ip-api.com/json/"

        function fetchCurrentCity() {
            Http.checkInternet().then(function () {
                let query = {
                    "url": ipToCountryUrl,
                    "method": 'GET'
                }
                Http.request(query).then(function(data){
                    home.city = data.city.toLowerCase().split(' ').join('-')
                    home.country = data.country
                }).catch((e) => console.log('[ERROR] %1'.arg(JSON.stringify(e))))
            }).catch((e) => console.log('[ERROR] %1'.arg(JSON.stringify(e))))
        }
    }

    Component.onCompleted: {
        $IptoContryControlleur.fetchCurrentCity()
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
        //closePolicy: Popup.NoAutoClose
        onOpened: {
            countryListView.forceActiveFocus()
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
                if(focus)  {
                    countryListView.forceActiveFocus()
                }
            }

            Column {
                padding: 10
                spacing: 20
                Label {
                    text: 'Choisir un pays'
                    color: 'white'
                    font.pixelSize: 18
                    anchors.horizontalCenter: parent.horizontalCenter
                }
                ListView {
                    id: countryListView
                    height: 230
                    clip: true
                    width: parent.width
                    interactive: false
                    keyNavigationEnabled: true
                    model: countries
                    anchors.horizontalCenter: parent.horizontalCenter
                    highlight: Rectangle {
                        radius: 8
                        color: 'gray'
                    }
                    Keys.onPressed:  function(event) {
                        if(event.key === 16777221 || event.key === Qt.Key_Space) {
                            //home.country = countries[countryListView.currentIndex]['name']
                            cityListView.model = countries[countryListView.currentIndex]['cities']
                            swipeView.incrementCurrentIndex()
                            cityListView.forceActiveFocus()
                        }
                        else if(event.key === 16777313) {
                            cityChoicePopup.close()
                            cityLabelFocus.forceActiveFocus()
                        }
                        else {
                            console.log(event.key)
                        }
                    }

                    delegate: Item {
                        height: 50
                        width: parent.width
                        Text {
                            anchors.centerIn: parent
                            text: modelData['name']
                            color: countryListView.currentIndex === index ? 'black' : 'white'
                            font.pixelSize: 16
                        }
                    }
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
                    model: 20
                    anchors.horizontalCenter: parent.horizontalCenter
                    highlight: Rectangle {
                        radius: 8
                        color: 'gray'
                    }
                    Keys.onPressed:  function(event) {
                        if(event.key === 16777221 || event.key === Qt.Key_Space) {
                            let city = cityListView.model[cityListView.currentIndex]
                            city = city.toLowerCase().split(" ").join("-")
                            home.city = city
                            swipeView.decrementCurrentIndex()
                            cityChoicePopup.close()
                            cityLabelFocus.forceActiveFocus()
                        }
                        else if(event.key === 16777313) {
                            swipeView.decrementCurrentIndex()
                            countryListView.forceActiveFocus()
                        }
                        else {
                            console.log(event.key)
                        }
                    }

                    delegate: Item {
                        height: 50
                        width: parent.width
                        Text {
                            anchors.centerIn: parent
                            text: modelData
                            color: cityListView.currentIndex === index ? 'black' : 'white'
                            font.pixelSize: 16
                        }
                    }
                }
            }
        }
    }

//    Popup {
//        id: appChoicePopup
//        width: home.width - 40
//        height: home.height - 40
//        dim: true
//        modal: true
//        anchors.centerIn: parent
//        background: Rectangle {
//            color: 'black'
//            opacity: .7
//            radius: 8
//        }
//        closePolicy: Popup.NoAutoClose
////        onOpened: {
////            launcherApp.setup()
////        }

////        Launcher {
////            id: launcherApp
////            anchors.fill: parent
////            anchors.margins: 20
////            onBack: {
////                appChoicePopup.close()
////                next.focus = true
////                next.forceActiveFocus()
////            }
////        }
//    }

    FocusZone {
        id: cityLabelFocus
//        focus: true
        anchors.top: parent.top
        anchors.topMargin: 120
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: -6
        width: cityLabel.width + 10
        height: cityLabel.height + 10

        Text {
            id: cityLabel
            text: city.slice(0,1).toUpperCase() + city.slice(1, city.length)
            anchors.centerIn: parent
            font.pixelSize: 24
            color: "white"
            style: Text.Outline; styleColor: "black";
        }
        KeyNavigation.down: launcherLdr
//        KeyNavigation.up: launcherLdr
        Keys.onPressed:function(event) {
            console.log(event.key)
            if(event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                cityChoicePopup.open()
            }
        }
    }

//    FocusZone {
//        id: next
//        anchors.bottom: parent.bottom
//        anchors.bottomMargin: 10
//        x: 10
//        width: 100
//        height: 100
//        Text {
//            text: 'Menu'
//            color: 'white'
//            font.pixelSize: 18
//            font.bold: true
//            anchors.centerIn: parent
//        }

//        Keys.onPressed: function(event)  {
//            if(event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
//                next.focus = false
//                appChoicePopup.open()
//            }
//        }

//        KeyNavigation.up: cityLabelFocus
//        KeyNavigation.down: cityLabelFocus
//    }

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

        //        anchors.verticalCenter: parent.verticalCenter
        //        anchors.left: parent.left
        //        anchors.leftMargin: 30
        SimpleWeather {
            city: home.city
        }
    }

    Loader {
        id: prayerTimesLdr
        active: false
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -200
        anchors.right: parent.right
        anchors.rightMargin: 170

        //        anchors.right: parent.right
        //        anchors.rightMargin: 70
        //        anchors.top: parent.top
        //        anchors.topMargin: 95
        PrayerTimes {
            city: home.city
            country: home.country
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
        //        KeyNavigation.down: cityLabelFocus
        asynchronous: true
        onLoaded: {
            digitalClockLdr.active = true
            prayerTimesLdr.active = true
            simpleWeatherLdr.active = true
            //            background.visible = true
        }
    }



}
