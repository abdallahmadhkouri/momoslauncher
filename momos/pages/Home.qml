import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import Qt.labs.settings

import momos
import momos.services
import momos.utils

import widgets.digitalClock
import widgets.simpleWeather
import widgets.prayerTimes
import widgets.launcher


FocusScope {
    id: home
    focus: true
    property string country: "france"
    property var countryInfo
    property alias $IptoContryControlleur: _ipToCountryControlleur
    signal closing(var close)

    // SETTINGS TEMP
    property bool homeBinding: undefined
    onHomeBindingChanged: {
        if(homeBinding) {
            __platform.sendCode(25)
        } else {
            __platform.sendCode(26)
        }
    }
    onClosing: function(close) {
        if(cityChoicePopup.visible) {
            cityChoicePopup.close()
        }

        if(appEditorChoosePopup.visible) {
            appEditorChoosePopup.close()
        } else if(widgetManager.layoutPopup.visible){
            widgetManager.layoutPopup.close()
        }

        if(settingsPopup.visible) {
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


    WidgetManager{
        id: widgetManager
        y: 10
        anchors.horizontalCenter : parent.horizontalCenter
        width: parent.width - 20
        height: parent.height - 200

        layoutPos1 : settings.layoutPos1
        layoutPos2 : settings.layoutPos2
        layoutPos3 : settings.layoutPos3
        layoutPos4 : settings.layoutPos4
        layoutPos5 : settings.layoutPos5
        layoutPos6 : settings.layoutPos6
    }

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
//        loadLayout()

//        pluginModel.append({main: "weather", name: "Weather"})
//        pluginModel.append({main: "digitalClock", name: "Digital"})
//        pluginModel.append({main: "prayerTimes", name: "Prayer"})
//        pluginModel.append({main: "nothing", name: "Nothing"})
    }

    RowLayout {
        width: parent.width - 20
        height: 50
        spacing: 14
        anchors.horizontalCenter: parent.horizontalCenter
        Item {
            id: cityLabelFocus
            Layout.preferredWidth: cityLabel.width + 10
            height: cityLabel.height + 10
            Layout.alignment: Qt.AlignVCenter
            visible: false
            Text {
                id: cityLabel
                text: Util.capitalize(CityInfo.currentCity.name) ?? ''
                anchors.centerIn: parent
                font.pixelSize: 21
                color: "white"
                style: Text.Outline
                styleColor: "black"
            }
//            KeyNavigation.down: bgSettings
//            KeyNavigation.right: bgSettings
//            KeyNavigation.up: launcherLdr
//            KeyNavigation.left: launcherLdr
            Keys.onPressed: function (event) {
                if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                    cityChoicePopup.open()
                }
            }
        }
        Item { Layout.fillWidth: true; Layout.fillHeight: true }
        FocusZone {
            id: bgSettings
            Layout.preferredWidth: settingsIcon.width + 3
            Layout.preferredHeight: settingsIcon.height
            Layout.alignment: Qt.AlignVCenter
            opacity: widgetManager.layoutPopup.opened?.2:1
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
                }
            }
        }
        FocusZone {
            id: settingsLabel
            Layout.preferredWidth: settingsIcon.width + 3
            Layout.preferredHeight: settingsIcon.height
            Layout.alignment: Qt.AlignVCenter
            opacity: widgetManager.layoutPopup.opened?.2:1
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
            id: systemSettingsIconFocus
            Layout.preferredWidth: settingsIcon.width + 3
            Layout.preferredHeight: settingsIcon.height
            Layout.alignment: Qt.AlignVCenter
            opacity: widgetManager.layoutPopup.opened?.2:1
            Text {
                id: settingsIcon
                text: String.fromCodePoint("0x2699")
                anchors.centerIn: parent
                font.pixelSize: 34
                color: "white"
            }
            KeyNavigation.left: settingsLabel
            KeyNavigation.down: launcherLdr
            Keys.onPressed:function(event) {
                if(event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                    settingsPopup.open()
                    //__platform.launchSettings()
                }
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
        property var previousItem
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

        onClosed: systemSettingsIconFocus.forceActiveFocus()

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
                        model: ["System settings", "City", "Remote control"]
                        highlight: Rectangle {
                            color: "#424242"
                        }
                        highlightMoveDuration: 10
                        Keys.onRightPressed: {
                            if (settingListView.currentIndex != 0)
                            settingsContent.children[currentIndex].up()

                        }
                        Keys.onPressed:
                            function(event) {
                                if (settingListView.currentIndex == 0 && event.key === TeleCommande.ok)
                                __platform.launchSettings()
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

                    }

                    Item {
                        function up() {
                            countryButtonSettings.forceActiveFocus()
                        }
                        Column {
                            width: parent.width - 20
                            padding: 10
                            spacing: 10
                            Label {
                                text: 'City'
                                color: 'white'
                                font.bold: true
                                font.pixelSize: 22
                            }
                            FocusZone {
                                id: countryButtonSettings
                                width: parent.width
                                height: 40
                                Keys.onPressed: function(event) {
                                    if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                                        cityChoicePopup.show(countryButtonSettings)
                                    }
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    Label {
                                        text: 'Choose your city'
                                        color: 'white'
                                        leftPadding: 2
                                        font.pixelSize: 18
                                        Layout.fillWidth: true
                                    }
                                    Button {
                                        text: cityLabel.text ?? ''
                                        Layout.preferredHeight: 30
                                    }
                                }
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
                                text: 'Remote control'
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
                                        text: 'Remap Home button to MomosLauncher'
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

    Loader {
        id: launcherLdr
        focus: true
        opacity: widgetManager.layoutPopup.opened?.2:1
        anchors.left: parent.left
        anchors.leftMargin: 60
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 30
        width: 600
        height: 400
        sourceComponent: Launcher {}
        KeyNavigation.up: systemSettingsIconFocus
        asynchronous: true
    }

    Rectangle{
        width: 8
        height: 68
        color: "grey"
        visible: launcherLdr.activeFocus
        anchors.left: launcherLdr.left
        anchors.leftMargin: -18
        anchors.bottom: launcherLdr.bottom
        anchors.bottomMargin: 12
    }

}
