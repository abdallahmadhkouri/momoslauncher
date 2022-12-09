import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import QtCore

import momos
import momos.services
import momos.utils

import widgets.digitalClock
import widgets.simpleWeather
import widgets.prayerTimes
import widgets.launcher

Popup {
    // City Choice popup to mage user city choice
    id: cityChoicePopup
    dim: true
    modal: true
    property var countryInfoAlias
    property var previousItem
    property alias model: cityListView.model
    background: Rectangle {
        color: 'black'
        opacity: .7
        radius: 8
    }
    onOpened: {
        cityListView.forceActiveFocus()
        swipeView.currentIndex = 0
    }

    function show(item) {
        previousItem = item
        open()
    }

    onClosed: previousItem.forceActiveFocus()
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
                                                        "").replace("Region ",
                                                                    "")
                        color: cityListView.currentIndex === index ? 'black' : 'white'
                        font.pixelSize: 16
                    }
                }
            }
        }
    }
}
