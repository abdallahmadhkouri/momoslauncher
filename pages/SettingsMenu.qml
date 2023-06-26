import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import launcher

//TODO: optimization (variables, simplification)
//TODO: when country changes defaultCity(last saved one or capital, bydefault takes capital unless a validated city is saved) goes the city
//TODO: separate component for the highliter, with animations

Drawer  {
    id: settingsMenu
    edge: Qt.RightEdge

    property color textColor : "#D1D1D1"
    property color highlighterColor1: "#404244"
    property color highlighterColor2: "#343537"

    Overlay.modal: Rectangle {
        color: "#aa000000"
    }

    onOpened: {
        lst.forceActiveFocus()
    }

    onClosed:
    {
        pane2.finished = true
        pane2.busy = false
        pane2.visible = false
        lst.currentIndex = 0
        if(stepper.opened)
            stepper.forceActiveFocus()
        else
            head.appSettings.forceActiveFocus()
    }

    //Key Back
    Keys.onPressed: function (event) {
        if ( event.key === Qt.Key_Back || event.key === TeleCommande.back) {
            event.accepted = true;
            settingsMenu.close()
            head.appSettings.forceActiveFocus()
        }
    }

    RowLayout {
        height: parent.height
        spacing: 0

        Rectangle {
            id: pane2
            color: "#1B1C1E"
            Layout.fillHeight: true
            Layout.preferredWidth: pane1.width * 0.6 //200
            visible: false

            property bool finished: false
            property bool busy: false

            Keys.onPressed: function (event) {
                if ( event.key === Qt.Key_Back || event.key === TeleCommande.back) {
                    event.accepted = true;
                    settingsMenu.close()
                    head.appSettings.forceActiveFocus()
                }
            }              
            onActiveFocusChanged: if (dataModel.settingsModel.get(lst.currentIndex).txt === "Select your city")
                                  {
                                      cityTextField.forceActiveFocus()
                                  }
                                  else if (dataModel.settingsModel.get(lst.currentIndex).txt === "Select Country")
                                  {
                                      allCountriesListView.forceActiveFocus()
                                  }

            onVisibleChanged: if(visible)
                              {
                                  if (dataModel.settingsModel.get(lst.currentIndex).txt === "Select your city")
                                  {
                                      citySelectionContent.visible  = true
                                  }
                                  else if (dataModel.settingsModel.get(lst.currentIndex).txt === "Select Country")
                                  {
                                      editCountryContent.visible  = true
                                  }
                              }
                              else
                              {
                                  citySelectionContent.visible  = false
                                  editCountryContent.visible  = false
                                  finished = true
                                  busy = false
                              }

            Item {
                id: editCountryContent
                anchors.fill: parent

                ListView {
                    id: allCountriesListView
                    focus: true
                    model: dataModel.allCountriesModel
                    anchors.fill: parent
                    highlightMoveDuration: 500
                    currentIndex: dataModel.selectedCountryIndex
                    property bool firstModelLoad: true
                    highlight: HighLighter{
                        hasFocus: allCountriesListView.activeFocus
                    }
                    delegate: Rectangle {
                        width: allCountriesListView.width
                        height: 30
                        color: "transparent"
                        Text {
                            anchors.centerIn: parent
                            verticalAlignment: Text.AlignVCenter
                            leftPadding: 22
                            width: parent.width
                            height: parent.height
                            font.pixelSize: 14
                            color: textColor
                            text: model.name
                        }
                    }
                    onFocusChanged: {
                        allCountriesListView.currentIndex = dataModel.selectedCountryIndex
                    }

                    onCurrentItemChanged: {
                        //at the first time this signal is triggered we shouldn't use currentIndex coz it is 0
                        if(!firstModelLoad){
                            dataModel.manualCountry = true
                            dataModel.selectedCountry = dataModel.allCountriesModel.get(allCountriesListView.currentIndex).name
                            dataModel.selectedCountryIndex = currentIndex
                            dataModel.selectedCountryCode = dataModel.allCountriesModel.get(allCountriesListView.currentIndex).countryCode
                        }
                        firstModelLoad = false
                    }
                    Keys.onPressed:function (event) {
                        if (event.key === TeleCommande.back || event.key === TeleCommande.right)
                        {
                            pane2.visible = false
                            lst.forceActiveFocus()
                        }
                    }
                    Connections{
                        target: dataModel
                        function onSelectedCountryIndexChanged(){
                            allCountriesListView.currentIndex = dataModel.selectedCountryIndex
                        }
                    }
                }
            }

            Item{
                id: citySelectionContent
                anchors.fill: parent
                visible: false

                Column{
                    id: pane2Column
                    anchors.topMargin: 20
                    anchors.fill: parent
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 10

                    TextField {
                        id: cityTextField
                        width: parent.width * 0.9
                        placeholderTextColor: textColor
                        color: textColor
                        anchors.horizontalCenter: parent.horizontalCenter
                        placeholderText: dataModel.city

                        onTextEdited: {
                            if(cityTextField.length === 0)
                                dataModel.cityModel.clear()
                            else{
                                pane2.busy = dataModel.autocompleteLoading
                                pane2.finished = false
                                //                        dataModel.fetchAutocomplete(cityTextField.text)
                                Qt.callLater(dataModel.fetchAutocomplete, text)
                            }
                        }

                        Keys.onPressed:function (event) {
                            if (event.key === TeleCommande.down && cityTextField.length>0)
                            {
                                popupLdr.forceActiveFocus()
                                event.accepted = true
                            }
                            else if (event.key === TeleCommande.back || event.key === TeleCommande.right)
                            {
                                dataModel.cityModel.clear()
                                pane2.visible = false
                                Qt.callLater(lst.forceActiveFocus)
                            }
                            else if (event.key === 16777217 && cityTextField.length>0)
                            {
                                Qt.callLater(popupLdr.forceActiveFocus)
                                event.accepted = true
                            }
                        }
                    }

                    Loader{
                        anchors.horizontalCenter: parent.horizontalCenter
                        id: popupLdr
                        sourceComponent: pane2.busy ? busy_component: lv_component
                    }

                    Component{
                        id: busy_component
                        BusyIndicator {
                            running: true
                        }
                    }

                    Component{
                        id: lv_component

                        ListView {
                            id: citiesListView
                            signal focusRequested()
                            width: pane2Column.width
                            height: pane2Column.height
                            focus: true
                            model: dataModel.cityModel
                            spacing: 10

                            highlight: HighLighter{
                                hasFocus: citiesListView.activeFocus
                            }
                            delegate: Rectangle {
                                width: allCountriesListView.width
                                height: 30
                                color: "transparent"
                                property alias txt: cityDelegateText

                                Text {
                                    id: cityDelegateText
                                    text: model.city
                                    anchors.fill: parent
                                    verticalAlignment: Text.AlignVCenter
                                    font.pixelSize: 15
                                    color: textColor
                                    leftPadding: 18
                                    wrapMode: Text.Wrap
                                }
                            }
                            Keys.onPressed:function (event) {
                                if (event.key === TeleCommande.ok || event.key === Qt.Key_Return)
                                {
                                    dataModel.cityLat = ""
                                    dataModel.cityLng = ""
                                    cityTextField.text = dataModel.cityModel.get(citiesListView.currentIndex).city //citiesListView.currentItem.txt.text
                                    dataModel.city = dataModel.cityModel.get(citiesListView.currentIndex).city// citiesListView.currentItem.txt.text
                                    dataModel.getPlaceDetails(dataModel.cityModel.get(citiesListView.currentIndex).placeId)

                                    pane2.finished = true
                                    event.accepted = true
                                }
                                else if (event.key === TeleCommande.up)
                                {
                                    if (currentIndex < 1)
                                        cityTextField.forceActiveFocus()
                                }

                                else if (event.key === TeleCommande.back || event.key === TeleCommande.right)
                                {
                                    cityTextField.clear()
                                    dataModel.cityModel.clear()
                                    pane2.visible = false
                                    Qt.callLater(lst.forceActiveFocus)
                                }
                            }
                        }
                    }
                }
            }
        }
        Rectangle {
            id: pane1
            color: "#252627"
            Layout.fillHeight: true
            Layout.preferredWidth: window.width * 0.38// parent.width * 0.7

            Keys.onPressed: function (event) {
                if ( event.key === Qt.Key_Back || event.key === TeleCommande.back) {
                    event.accepted = true;
                    settingsMenu.close()
                    head.appSettings.forceActiveFocus()
                }
            }
            Component {
                id: btn
                RowLayout {
                    width: pane1.width
                    height: pane1.height * 0.08
                    Label {
                        text: "System Settings"
                        focus: true
                        leftPadding: 22
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: textColor
                        Keys.onPressed: function (event) {
                            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space || event.key === Qt.Key_Return)
                            {
                                event.accepted = true
                                __platform.launchSettings()
                            }
                        }
                    }
                }
            }
            Component {
                id: btn2
                ColumnLayout {
                    width: pane1.width
                    height: pane1.height * 0.08
                    Layout.fillWidth: false
                    spacing: -10
                    Label {
                        text: "Select Country"
                        focus: true
                        leftPadding: 22
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: textColor
                        Keys.onPressed:function (event) {
                            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space || event.key === TeleCommande.left)
                            {
                                pane2.visible = true
                                pane2.forceActiveFocus()
                            }
                        }
                    }
                    Label {
                        text: dataModel.selectedCountry
                        leftPadding: 22
                        font.pixelSize: 12
                        font.weight: Font.Light
                        color: textColor
                    }
                }
            }
            Component {
                id: mnu
                ColumnLayout {
                    width: pane1.width
                    height: pane1.height * 0.08
                    spacing: -10
                    Label{
                        text: "Choose City"
                        focus: true
                        leftPadding: 22
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: textColor
                        Keys.onPressed:function (event) {
                            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space || event.key === TeleCommande.left)
                            {
                                pane2.visible = true
                                pane2.forceActiveFocus()
                            }
                        }
                    }
                    Label {
                        text: dataModel.city
                        leftPadding: 22
                        font.pixelSize: 12
                        font.weight: Font.Light
                        color: textColor
                    }
                }
            }
            Component {
                id: swc
                RowLayout {
                    width: pane1.width
                    height: pane1.height * 0.08
                    Label {
                        text: 'Default launcher (home button)'
                        leftPadding: 22
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: textColor
                    }
                    Switch {
                        id: homeBingSwitch
                        focus: true
                        enabled: true
                        checked: dataModel.homeBinding
                        Connections{
                            target: dataModel
                            function onHomeBindingChanged(){
                                homeBingSwitch.checked = dataModel.homeBinding
                            }
                        }
                        Component.onCompleted: {
                            if(!__platform.isAccessEnabled()){
                                dataModel.homeBinding = false
                                homeBingSwitch.checked = dataModel.homeBinding
                            }
                        }
                        Keys.onPressed: function (event) {
                            if (event.key === TeleCommande.ok) {

                                if (homeBingSwitch.checked)
                                {
                                    dataModel.homeBinding = false
                                    dataModel.manuallyDisabledAccessibility = true
                                }
                                //Now we are going to activate the switch
                                else if (__platform.isAccessEnabled())
                                {
                                    dataModel.homeBinding = true
                                    dataModel.manuallyDisabledAccessibility = false
                                    homeBingSwitch.forceActiveFocus()
                                } else if (!__platform.isAccessEnabled())
                                {
                                    dataModel.homeBinding = false
                                    accessibilityPopup.open()
                                    openSettingsButton.forceActiveFocus()
                                    event.accepted = true
                                }
                            }
                        }
                    }
                }
            }
            Component {
                id: launchUITour
                ColumnLayout {
                    width: pane1.width
                    height: pane1.height * 0.08
                    Layout.fillWidth: false
                    spacing: -10
                    Label {
                        text: "How to use the app"
                        focus: true
                        leftPadding: 22
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: textColor
                        Keys.onPressed: function (event) {
                            if (event.key === TeleCommande.ok || event.key === Qt.Key_Space){
                                stepper.open()
                                settingsMenu.close()
                            }
                        }
                    }
                    Label {
                        text: "See how to add/remove apps, widgets or backgrounds"
                        leftPadding: 22
                        font.pixelSize: 12
                        font.weight: Font.Light
                        color: textColor
                    }
                }
            }
            Component {
                id: appVersion
                ColumnLayout {
                    width: pane1.width
                    height: pane1.height * 0.08
                    Layout.fillWidth: false
                    spacing: -10
                    Label {
                        text: "Application version"
                        focus: true
                        leftPadding: 22
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: textColor
                    }
                    Label {
                        text: Application.version
                        leftPadding: 22
                        font.pixelSize: 12
                        font.weight: Font.Light
                        color: textColor
                    }
                }
            }
            ColumnLayout {
                spacing: 0
                anchors.fill: parent
                Rectangle {
                    height: 80
                    color: "#393939"
                    Layout.fillWidth: true
                }
                ListView {
                    id:lst
                    focus: true
                    spacing: 12
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    highlight: HighLighter{
                        hasFocus: lst.activeFocus
                    }
                    model: dataModel.settingsModel
                    delegate: Component {
                        id: delegateComponent
                        Loader {
                            sourceComponent: switch(txt) {
                                             case "System settings": return btn
                                             case "Select Country": return btn2
                                             case "Select your city": return mnu
                                             case "Home button remapping": return swc
                                             case "UI tour": return launchUITour
                                             case "App version": return appVersion
                                             }
                        }
                    }
                    onCurrentIndexChanged:
                    {
                        if ( dataModel.settingsModel.get(lst.currentIndex).submenu === true)
                        {
                            pane2.visible = false
                            pane2.visible = true
                        }
                        else
                            pane2.visible = false
                    }
                }
            }
        }
    }
}
