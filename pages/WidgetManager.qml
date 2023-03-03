import QtQuick
import QtQuick.Controls

import launcher
import momos.services


import widgets.digitalClock
import widgets.simpleWeather
import widgets.prayerTimes
import widgets.launcher

Item {
    id: widgetManager
    property alias appEditorChoosePopup: _appEditorChoosePopup
    property alias layoutPopup: layoutPopup
    property var layoutEditor: layoutEditor
    property string layoutPos1: "nothing"
    property string layoutPos2: "nothing"
    property string layoutPos3: "nothing"
    property string layoutPos4: "nothing"
    property string layoutPos5: "nothing"
    property string layoutPos6: "nothing"

    property var homePlugin: {
        "weather": weather,
        "digitalClock": digitalClock,
        "prayerTimes": prayerTimes,
        "nothing": null
    }

    Component.onCompleted: {
        loadLayout()
        pluginModel.append({
                               "main": "weather",
                               "name": "Weather"
                           })
        pluginModel.append({
                               "main": "digitalClock",
                               "name": "Digital"
                           })
        pluginModel.append({
                               "main": "prayerTimes",
                               "name": "Prayer"
                           })
        pluginModel.append({
                               "main": "nothing",
                               "name": "Nothing"
                           })
    }

    function loadLayout() {
        layoutAppModel.clear()
        layoutAppModel.append({
                                  "main": widgetManager.layoutPos1,
                                  "isNull": widgetManager.layoutPos1 === "nothing" ? true : false
                              })
        layoutAppModel.append({
                                  "main": widgetManager.layoutPos2,
                                  "isNull": widgetManager.layoutPos2 === "nothing" ? true : false
                              })
        layoutAppModel.append({
                                  "main": widgetManager.layoutPos3,
                                  "isNull": widgetManager.layoutPos3 === "nothing" ? true : false
                              })
        layoutAppModel.append({
                                  "main": widgetManager.layoutPos4,
                                  "isNull": widgetManager.layoutPos4 === "nothing" ? true : false
                              })
        layoutAppModel.append({
                                  "main": widgetManager.layoutPos5,
                                  "isNull": widgetManager.layoutPos5 === "nothing" ? true : false
                              })
        layoutAppModel.append({
                                  "main": widgetManager.layoutPos6,
                                  "isNull": widgetManager.layoutPos6 === "nothing" ? true : false
                              })
    }

    ListModel {
        id: layoutAppModel
    }
    ListModel {
        id: pluginModel
    }

    Component {
        id: digitalClock
        DigitalClock {}
    }
    Component {
        id: weather
        SimpleWeather {
            city: dataModel.city//""//CityInfo.currentCity.name
        }
    }
    Component {
        id: prayerTimes
        PrayerTimes {
            id: prayTimeWidget
            //TODO
            city: dataModel.city//"paris"//CityInfo.currentCity.name
//            country: home.country
            latitude: dataModel.cityLat//CityInfo.currentCity.latitude
            longitude: dataModel.cityLng//CityInfo.currentCity.longitude
//            Connections {
//                target: dataModel
//                function cityLatLngReady() {
//                    print("------cityLatLngReady")
//                    prayTimeWidget.cityLatLngChanged()
//                    prayTimeWidget.latitude = dataModel.cityLat//CityInfo.currentCity.latitude
//                    prayTimeWidget.longitude = dataModel.cityLng//CityInfo.currentCity.longitude
//                }
//                function cityChanged() {
//                    print("------onCityChanged")
//                    prayTimeWidget.city = dataModel.city//CityInfo.currentCity.name
//                }
//            }
        }
    }

    GridView {
        id: appLayout
        anchors.fill: parent
        model: layoutAppModel
        cellHeight: height / 2
        cellWidth: width / 3
        anchors.horizontalCenter: parent.horizontalCenter
        KeyNavigation.down: launcherLdr
        highlight: Item {
            width: appLayout.cellWidth
            height: appLayout.cellHeight
            Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                radius: 10
                color: "#4d383636"
                visible: appLayout.focus
            }
        }
        delegate: Item {
            width: appLayout.cellWidth
            height: appLayout.cellHeight
            Rectangle {
                anchors.fill: parent
                anchors.margins: 3
                radius: 10
                color: 'transparent'
                Loader {
                    anchors.fill: parent
                    sourceComponent: !isNull ? homePlugin[model.main] : null
                }
            }
        }
    }
    Popup {
        id: layoutPopup
        width: parent.width
        height: parent.height
        background: Item {}
        padding: 0
        Control {
            id: layoutEditor
            anchors.fill: parent
            background: Rectangle {
                color: 'black'
                opacity: 0
            }
            GridView {
                y: 50
                id: appLayoutEdit
                width: parent.width
                height: parent.height
                model: layoutAppModel
                cellHeight: height / 2
                cellWidth: width / 3
                anchors.horizontalCenter: parent.horizontalCenter
                Keys.onPressed: function (event) {
                    if (event.key === TeleCommande.ok
                            || event.key === Qt.Key_Space) {
                        _appEditorChoosePopup.open()
                        _appEditorChoosePopup.forceActiveFocus()
                    }
                }

                highlight: Item {
                    width: appLayout.cellWidth
                    height: appLayout.cellHeight
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 2
                        radius: 10
                        color: "#4d383636"
                        border.width: 1
                        border.color: 'white'
                    }
                }
                delegate: Item {
                    width: appLayout.cellWidth
                    height: appLayout.cellHeight
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: 10
                        color: "#33a6a6a6"
                        Text {
                            visible: isNull ?? false
                            text: 'Empty'
                            color: 'white'
                            anchors.centerIn: parent
                        }
                    }
                }
            }
            function show() {
                layoutPopup.open()
                appLayoutEdit.forceActiveFocus()
            }
        }
    }
    Popup {
        id: _appEditorChoosePopup
        height: parent.height - 40
        width: parent.width - 80
        anchors.centerIn: parent
        onClosed: appLayoutEdit.forceActiveFocus()
        onOpened: choosePlugin.forceActiveFocus()
        GridView {
            id: choosePlugin
            anchors.fill: parent
            model: pluginModel
            cellHeight: height / 3
            cellWidth: width / 4
            highlight: Item {
                width: choosePlugin.cellWidth
                height: choosePlugin.cellHeight
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: 10
                    color: "#4d383636"
                    visible: choosePlugin.focus
                }
            }
            Keys.onPressed: function (event) {
                if (event.key === TeleCommande.ok
                        || event.key === Qt.Key_Space) {
                    let pos = appLayoutEdit.currentIndex
//                    console.log(pos,
//                                JSON.stringify(pluginModel.get(currentIndex)))
                    let widget = pluginModel.get(currentIndex).main
                    switch (pos) {
                    case 0:
                        widgetManager.layoutPos1 = widget
                        break
                    case 1:
                        widgetManager.layoutPos2 = widget
                        break
                    case 2:
                        widgetManager.layoutPos3 = widget
                        break
                    case 3:
                        widgetManager.layoutPos4 = widget
                        break
                    case 4:
                        widgetManager.layoutPos5 = widget
                        break
                    case 5:
                        widgetManager.layoutPos6 = widget
                        break
                    }
                    loadLayout()
                    _appEditorChoosePopup.close()
                }
            }

            delegate: Item {
                width: choosePlugin.cellWidth
                height: choosePlugin.cellHeight
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 3
                    radius: 10
                    color: 'transparent'
                    border.color: '#ccc'
                    Text {
                        text: name
                        font.pixelSize: 14
                        color: 'black'
                        anchors.centerIn: parent
                    }
                }
            }
        }
    }
}
