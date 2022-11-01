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
    signal closing(var close)
    property var homePlugin: {
        "weather": weather,
        "digitalClock": digitalClock,
        "prayerTimes": prayerTimes,
        "nothing": null
    }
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
        } else if(layoutPopup.visible){
            layoutPopup.close()
        }

        if(settingsPopup.visible) {
            settingsPopup.close()
        }

        close.accepted = false
    }

    Settings {
        id: settings
        property bool homeBinding: true
        property string layoutPos1: "nothing"
        property string layoutPos2: "nothing"
        property string layoutPos3: "nothing"
        property string layoutPos4: "nothing"
        property string layoutPos5: "nothing"
        property string layoutPos6: "nothing"
    }

    Component {
        id: digitalClock
        DigitalClock {}
    }
    Component {
        id: weather
        SimpleWeather {
            city: CityInfo.currentCity.name
        }
    }
    Component {
        id: prayerTimes
        PrayerTimes {
            id: prayTimeWidget
            city: CityInfo.currentCity.name
            country: home.country
            latitude: CityInfo.currentCity.latitude
            longitude: CityInfo.currentCity.longitude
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
        }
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

    ListModel {
        id: layoutAppModel
    }
    ListModel {
        id: pluginModel
    }

    function loadLayout() {
        layoutAppModel.clear()
        layoutAppModel.append({"main":settings.layoutPos1, "isNull": settings.layoutPos1 === "nothing" ? true: false})
        layoutAppModel.append({"main":settings.layoutPos2, "isNull": settings.layoutPos2 === "nothing" ? true: false})
        layoutAppModel.append({"main":settings.layoutPos3, "isNull": settings.layoutPos3 === "nothing" ? true: false})
        layoutAppModel.append({"main":settings.layoutPos4, "isNull": settings.layoutPos4 === "nothing" ? true: false})
        layoutAppModel.append({"main":settings.layoutPos5, "isNull": settings.layoutPos5 === "nothing" ? true: false})
        layoutAppModel.append({"main":settings.layoutPos6, "isNull": settings.layoutPos6 === "nothing" ? true: false})
    }

    Component.onCompleted: {
        $IptoContryControlleur.fetchCurrentCity()
        home.homeBinding = settings.homeBinding
        loadLayout()

        pluginModel.append({main: "weather", name: "Weather"})
        pluginModel.append({main: "digitalClock", name: "Digital"})
        pluginModel.append({main: "prayerTimes", name: "Prayer"})
        pluginModel.append({main: "nothing", name: "Nothing"})
    }

    RowLayout {
        width: parent.width - 20
        height: 50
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
            KeyNavigation.down: bgSettings
            KeyNavigation.right: bgSettings
            KeyNavigation.up: launcherLdr
            KeyNavigation.left: launcherLdr
            Keys.onPressed: function (event) {
                if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                    cityChoicePopup.open()
                }
            }
        }
        Item { Layout.fillWidth: true; Layout.fillHeight: true }
        FocusZone {
            id: bgSettings
            Layout.preferredWidth: 120
            Layout.preferredHeight: 40
            Layout.alignment: Qt.AlignVCenter
            Text {
                text: "BGSettings"
                anchors.centerIn: parent
                font.pixelSize: 21
                color: "white"
                style: Text.Outline
                styleColor: "black"
            }
            KeyNavigation.down: launcherLdr
            KeyNavigation.right: settingsLabel
            Keys.onPressed: function (event) {
                if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                     //layoutEditor.show()
                }
            }
        }
        FocusZone {
            id: settingsLabel
            Layout.preferredWidth: 60
            Layout.preferredHeight: 40
            Layout.alignment: Qt.AlignVCenter
            Text {
                text: String.fromCharCode("0x270F")
                anchors.centerIn: parent
                font.pixelSize: 21
                color: "white"
                style: Text.Outline
                styleColor: "black"
            }
            KeyNavigation.left: bgSettings
            KeyNavigation.down: systemSettingsIconFocus
            KeyNavigation.right: systemSettingsIconFocus
            Keys.onPressed: function (event) {
                if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                     layoutEditor.show()
                }
            }
        }
        FocusZone {
            id: systemSettingsIconFocus
            Layout.preferredWidth: settingsIcon.width + 3
            Layout.preferredHeight: settingsIcon.height
            Layout.alignment: Qt.AlignVCenter
            Text {
                id: settingsIcon
                text: String.fromCodePoint("0x2699")
                anchors.centerIn: parent
                font.pixelSize: 34
                color: "white"
            }
            KeyNavigation.down: launcherLdr
            Keys.onPressed:function(event) {
                if(event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                    settingsPopup.open()
                    //__platform.launchSettings()
                }
            }
        }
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

        onClosed: settingsLabel.forceActiveFocus()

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
                            countryButtonSettings.forceActiveFocus()
                        }
                        Column {
                            width: parent.width - 20
                            padding: 10
                            spacing: 10
                            Label {
                                text: 'General - Settings'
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
                                        text: 'City'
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
                            FocusZone {
                                id: systemSettingsButton
                                KeyNavigation.up: countryButtonSettings
                                width: parent.width
                                height: 40
                                Keys.onPressed: function(event) {
                                    if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                                        __platfor__platform.launchSettings()
                                    }
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    Label {
                                        text: ''
                                        color: 'white'
                                        leftPadding: 2
                                        font.pixelSize: 18
                                        Layout.fillWidth: true
                                    }
                                    Button {
                                        text: 'Système settings'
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

//    Loader {
//        id: digitalClockLdr
//        active: false
//        anchors.top: parent.top
//        anchors.topMargin: 12
//        anchors.horizontalCenter: parent.horizontalCenter
//        DigitalClock {
//            anchors.horizontalCenter: parent.horizontalCenter
//        }
//    }

//    Loader {
//        id: simpleWeatherLdr
//        active: false
//        anchors.verticalCenter: parent.verticalCenter
//        anchors.verticalCenterOffset: -180
//        anchors.left: parent.left
//        anchors.leftMargin: 80
//        SimpleWeather {
//            city: CityInfo.currentCity.name
//        }
//    }

//    Loader {
//        id: prayerTimesLdr
//        active: false
//        anchors.verticalCenter: parent.verticalCenter
//        anchors.verticalCenterOffset: -200
//        anchors.right: parent.right
//        anchors.rightMargin: 170
//        PrayerTimes {
//            id: prayTimeWidget
//            city: CityInfo.currentCity.name
//            country: home.country
//            latitude: CityInfo.currentCity.latitude
//            longitude: CityInfo.currentCity.longitude
//        }
//    }
    Popup {
        id: appEditorChoosePopup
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
            Keys.onPressed: function(event) {
                if(event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                    let pos = appLayoutEdit.currentIndex
                    console.log(pos, JSON.stringify(pluginModel.get(currentIndex)))
                    let widget = pluginModel.get(currentIndex).main
                    switch(pos) {
                    case 0:
                        settings.layoutPos1 = widget
                        break
                    case 1:
                        settings.layoutPos2 = widget
                        break
                    case 2:
                        settings.layoutPos3 = widget
                        break
                    case 3:
                        settings.layoutPos4 = widget
                        break
                    case 4:
                        settings.layoutPos5 = widget
                        break
                    case 5:
                        settings.layoutPos6 = widget
                        break
                    }
                    loadLayout()
                    appEditorChoosePopup.close()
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
                    Text  {
                        text: name
                        font.pixelSize: 14
                        color: 'black'
                        anchors.centerIn: parent
                    }
                }
            }
        }
    }

    GridView {
        y: 50
        id: appLayout
        width: parent.width - 20
        height: parent.height - 200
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
                    sourceComponent: !isNull ? home.homePlugin[model.main] : null
                }
            }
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
        KeyNavigation.up: systemSettingsIconFocus
        asynchronous: true
    }
    Popup {
        id: layoutPopup
        width: parent.width
        height: parent.height
        background: Item {}
        padding: 0
        onClosed: settingsLabel.forceActiveFocus()
        Control {
            id: layoutEditor
            anchors.fill: parent
            background: Rectangle {
                color: 'black'
                opacity: .7
            }
            GridView {
                y: 50
                id: appLayoutEdit
                width: parent.width - 20
                height: parent.height - 200
                model: layoutAppModel
                cellHeight: height / 2
                cellWidth: width / 3
                anchors.horizontalCenter: parent.horizontalCenter
                Keys.onPressed: function(event){
                    if(event.key === TeleCommande.ok  || event.key === Qt.Key_Space) {
                        appEditorChoosePopup.open()
                        appEditorChoosePopup.forceActiveFocus()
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
                        Text  {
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
}
