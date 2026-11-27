import QtQuick
import QtQuick.Controls.Material
import momoslaunchermain
import services
import widgets.digitalClock
import widgets.simpleWeather
import qmlPrayerTimes
import widgets.prayerBoard
import widgets.nextPrayer
import widgets.nextPrayerEvent
import widgets.ramadan
import widgets.hijriEvent
import widgets.jumua

Item {
    id: widgetManager

    property alias appEditorChoosePopup: _appEditorChoosePopup
    property var homePlugin: {
        "weather": weather,
        "digitalClock": digitalClock,
        "prayerTimes": prayerTimes,
        "islamicBoard": islamicBoard,
        "islamicNext": islamicNext,
        "islamicNextEvent": islamicNextEvent,
        "islamicRamadan": islamicRamadan,
        "islamicHijri": islamicHijri,
        "islamicJumua": islamicJumua,
        "nothing": null
    }
    property var layoutEditor: layoutEditor
    property alias layoutPopup: layoutPopup
    property string layoutPos1: "weather"
    property string layoutPos2: "digitalClock"
    property string layoutPos3: "nothing"
    property string layoutPos4: "nothing"
    property string layoutPos5: "nothing"
    property string layoutPos6: "nothing"

    function loadLayout() {
        layoutAppModel.clear();
        layoutAppModel.append({
                "main": widgetManager.layoutPos1,
                "isNull": widgetManager.layoutPos1 === "nothing" ? true : false
            });
        layoutAppModel.append({
                "main": widgetManager.layoutPos2,
                "isNull": widgetManager.layoutPos2 === "nothing" ? true : false
            });
        layoutAppModel.append({
                "main": widgetManager.layoutPos3,
                "isNull": widgetManager.layoutPos3 === "nothing" ? true : false
            });
        layoutAppModel.append({
                "main": widgetManager.layoutPos4,
                "isNull": widgetManager.layoutPos4 === "nothing" ? true : false
            });
        layoutAppModel.append({
                "main": widgetManager.layoutPos5,
                "isNull": widgetManager.layoutPos5 === "nothing" ? true : false
            });
        layoutAppModel.append({
                "main": widgetManager.layoutPos6,
                "isNull": widgetManager.layoutPos6 === "nothing" ? true : false
            });
    }

    Component.onCompleted: {
        loadLayout();
        pluginModel.append({
                "main": "weather",
                "name": "Weather"
            });
        pluginModel.append({
                "main": "digitalClock",
                "name": "Digital clock"
            });
        pluginModel.append({
                "main": "prayerTimes",
                "name": "Prayer"
            });
        pluginModel.append({
                "main": "islamicBoard",
                "name": "Prayer board"
            });
        pluginModel.append({
                "main": "islamicNext",
                "name": "Next prayer"
            });
        pluginModel.append({
                "main": "islamicNextEvent",
                "name": "Next prayer + event"
            });
        pluginModel.append({
                "main": "islamicRamadan",
                "name": "Ramadan"
            });
        pluginModel.append({
                "main": "islamicHijri",
                "name": "Hijri date"
            });
        pluginModel.append({
                "main": "islamicJumua",
                "name": "Jumua"
            });
        pluginModel.append({
                "main": "nothing",
                "name": "Empty"
            });

        // the city is what the prayer times need; refresh whenever it is known
        if (dataModel.cityLat !== "" && dataModel.cityLng !== "")
            islamicTimes.refresh(Number(dataModel.cityLat), Number(dataModel.cityLng));

        //            widgetManager.layoutPos1 = pluginModel.get(0).main
    }

    ListModel {
        id: layoutAppModel

    }
    ListModel {
        id: pluginModel

    }
    Component {
        id: digitalClock

        DigitalClock {
        }
    }
    Component {
        id: weather

        SimpleWeather {
            city: dataModel.city
            // Coordinates win: OpenWeatherMap resolves any point, but not every name
            // the geocoder returns exists in its city table.
            latitude: dataModel.cityLat
            longitude: dataModel.cityLng
        }
    }
    Connections {
        target: dataModel

        function onCityLatChanged() {
            if (dataModel.cityLat !== "" && dataModel.cityLng !== "")
                islamicTimes.refresh(Number(dataModel.cityLat), Number(dataModel.cityLng));
        }
    }

    Component {
        id: islamicBoard

        PrayerBoard {
        }
    }
    Component {
        id: islamicNext

        NextPrayer {
        }
    }
    Component {
        id: islamicNextEvent

        NextPrayerEvent {
        }
    }
    Component {
        id: islamicRamadan

        Ramadan {
        }
    }
    Component {
        id: islamicHijri

        HijriEvent {
        }
    }
    Component {
        id: islamicJumua

        Jumua {
        }
    }
    Component {
        id: prayerTimes

        PrayerTimes {
            id: prayTimeWidget

            city: dataModel.city
            latitude: dataModel.cityLat
            longitude: dataModel.cityLng
        }
    }
    GridView {
        id: appLayout

        KeyNavigation.down: launcherLdr
        anchors.fill: parent
        anchors.horizontalCenter: parent.horizontalCenter
        cellHeight: height / 2
        cellWidth: width / 3
        model: layoutAppModel

        delegate: Item {
            height: appLayout.cellHeight
            width: appLayout.cellWidth

            // Accessibility (2026-10-10, testing system v2 P1): the six widget cells are
            // exposed to the UI tree but were anonymous, so a test could only say "cell at
            // these pixels" and a screen reader said nothing useful. Names and roles ONLY:
            // no focus, no key handling, no actions.
            Accessible.role: Accessible.Pane
            Accessible.name: isNull ? "Empty widget slot" : model.main + " widget"

            Rectangle {
                anchors.fill: parent
                anchors.margins: 3
                color: 'transparent'
                radius: 10

                Loader {
                    anchors.fill: parent
                    sourceComponent: !isNull ? homePlugin[model.main] : null
                }
            }
        }
        highlight: Item {
            height: appLayout.cellHeight
            width: appLayout.cellWidth

            Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                color: "#4d383636"
                radius: 10
                visible: appLayout.focus
            }
        }
    }
    Popup {
        id: layoutPopup

        height: parent.height
        padding: 0
        width: parent.width

        background: Item {
        }

        Control {
            id: layoutEditor

            function show() {
                layoutPopup.open();
                appLayoutEdit.forceActiveFocus();
            }

            anchors.fill: parent

            background: Rectangle {
                color: 'black'
                opacity: 0
            }

            GridView {
                id: appLayoutEdit

                anchors.horizontalCenter: parent.horizontalCenter
                cellHeight: height / 2
                cellWidth: width / 3
                height: parent.height
                model: layoutAppModel
                width: parent.width
                y: 50

                delegate: Item {
                    height: appLayout.cellHeight
                    width: appLayout.cellWidth

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        color: "#33a6a6a6"
                        radius: 10

                        Text {
                            anchors.centerIn: parent
                            color: 'white'
                            text: 'Empty'
                            visible: isNull ?? false
                        }
                    }
                }
                highlight: Item {
                    height: appLayout.cellHeight
                    width: appLayout.cellWidth

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 2
                        border.color: 'white'
                        border.width: 1
                        color: "#4d383636"
                        radius: 10
                    }
                }

                Keys.onPressed: function (event) {
                    if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return) {
                        _appEditorChoosePopup.open();
                        _appEditorChoosePopup.forceActiveFocus();
                    }
                }
            }
        }
    }
    Popup {
        id: _appEditorChoosePopup

        anchors.centerIn: parent
        height: parent.height - 40
        //        radius: 15
        modal: true
        width: parent.width - 80

        Overlay.modal: Rectangle {
            color: "#aa000000"
        }

        onClosed: appLayoutEdit.forceActiveFocus()
        onOpened: choosePlugin.forceActiveFocus()

        GridView {
            id: choosePlugin

            anchors.fill: parent
            cellHeight: height / 3
            cellWidth: width / 4
            highlightMoveDuration: 200
            model: pluginModel

            delegate: Item {
                height: choosePlugin.cellHeight
                width: choosePlugin.cellWidth

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 3
                    border.color: '#ccc'
                    color: "#33a6a6a6"
                    radius: 10

                    Text {
                        anchors.centerIn: parent
                        color: Material.primaryTextColor
                        font.pixelSize: 14
                        text: name
                    }
                }
            }
            highlight: Item {
                height: choosePlugin.cellHeight
                width: choosePlugin.cellWidth

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 2
                    border.color: 'white'
                    border.width: 1
                    color: Material.primaryColor //"#4d383636"
                    radius: 10
                }
            }

            Keys.onPressed: function (event) {
                if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return) {
                    let pos = appLayoutEdit.currentIndex;
                    let widget = pluginModel.get(currentIndex).main;
                    switch (pos) {
                    case 0:
                        widgetManager.layoutPos1 = widget;
                        break;
                    case 1:
                        widgetManager.layoutPos2 = widget;
                        break;
                    case 2:
                        widgetManager.layoutPos3 = widget;
                        break;
                    case 3:
                        widgetManager.layoutPos4 = widget;
                        print(widget);
                        break;
                    case 4:
                        widgetManager.layoutPos5 = widget;
                        break;
                    case 5:
                        widgetManager.layoutPos6 = widget;
                        break;
                    }
                    loadLayout();
                    _appEditorChoosePopup.close();
                }
            }
        }
    }
}
