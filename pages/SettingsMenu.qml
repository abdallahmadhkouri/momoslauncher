import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import launcher

//TODO: optimization (variables, simplification)
//TODO: when country changes defaultCity(last saved one or capital, bydefault takes capital unless a validated city is saved) goes the city

Item {
    id: settingsMenu
    property alias settingsDrawer : settingsDrawer

    property color textColor : "#D1D1D1"
    property color highlighterColor: "#343537"


    //TODO: get details before changing city otherwise last lat and lng will be used
//    Connections {
//        target: DataModel
//        function cityDetailsReady() {
//            dataModel.city = dataModel.cityModel.get(citiesListView.currentIndex).city// citiesListView.currentItem.txt.text

//            //            rptr
//            //            timeUpdater.start()
//        }
//    }


    Drawer {
        id: settingsDrawer
        height: parent.height
        //        width: window.width/3
        edge: Qt.RightEdge

        onOpened: {
            lst.forceActiveFocus()
        }

        onClosed:
        {
            pane2.finished = true
            pane2.busy = false
            pane2.visible = false
            home.forceActiveFocus()
            lst.currentIndex = 0
        }

        RowLayout {
            height: parent.height
            spacing: 0

            Rectangle {
                id: pane2
                color: "#1B1C1E"
                Layout.fillHeight: true
                Layout.preferredWidth: 200
                visible: false

                property bool finished: false
                property bool busy: false

                onActiveFocusChanged: if (dataModel.settingsModel.get(lst.currentIndex).txt === "Select your city")
                                      {
                                          cityTextField.forceActiveFocus()
                                      }
                                      else if (dataModel.settingsModel.get(lst.currentIndex).txt === "Select Country")
                                      {

                                          allCountriesListView.forceActiveFocus()
                                          //                                          editCountryButton.focus = true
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
                        //                        highlightFollowsCurrentItem: false
                        currentIndex: dataModel.selectedCountryIndex
                        onFocusChanged: {
                            //                            print("onFocusChanged :", dataModel.selectedCountryIndex)
                            allCountriesListView.currentIndex = dataModel.selectedCountryIndex
                        }

                        highlight: Rectangle {
                            z: -1
                            color: highlighterColor
                            border.width: 1
                            border.color: "#cccccc"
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
                                //                                font.weight: Font.Bold
                                color: textColor
                                text: model.name
                            }
                        }

                        onCurrentItemChanged: {
                            dataModel.manualCountry = true
                            dataModel.selectedCountry = dataModel.allCountriesModel.get(allCountriesListView.currentIndex).name
                            dataModel.selectedCountryIndex = currentIndex
                            dataModel.selectedCountryCode = dataModel.allCountriesModel.get(allCountriesListView.currentIndex).countryCode
//                            print("onCurrentItemChanged : ", dataModel.selectedCountry, ", ", dataModel.selectedCountryIndex, " , ", dataModel.selectedCountryCode)
                        }

                        Keys.onPressed:function (event) {
                            if (event.key === TeleCommande.back || event.key === TeleCommande.right)
                            {
                                pane2.visible = false
                                lst.forceActiveFocus()
                            }
                            //                            else if (event.key === TeleCommande.up || event.key === TeleCommande.down)
                            //                            {
                            //                                dataModel.manualCountry = true
                            //                                dataModel.selectedCountry = dataModel.allCountriesModel.get(allCountriesListView.currentIndex).name
                            //                                dataModel.selectedCountryIndex = currentIndex
                            //                                //                            print("onCurrentItemChanged : ", dataModel.selectedCountry, ", ", dataModel.selectedCountryIndex)
                            //                            }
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
                    //                    onVisibleChanged: if(visible)  cityTextField.forceActiveFocus()
                    Column{
                        id: pane2Column
                        anchors.topMargin: 20
                        anchors.fill: parent
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: 10

                        TextField {
                            id: cityTextField
                            //                            inputMethodHints: Qt.ImhNoPredictiveText
                            placeholderTextColor: textColor
                            color: textColor
                            anchors.horizontalCenter: parent.horizontalCenter
                            placeholderText: dataModel.city //"Change city" //TODO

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
                                    //                                    cityTextField.cursorVisible = false
                                    print("quitting pane2?", event.key)

                                    dataModel.cityModel.clear()
                                    pane2.visible = false
                                    Qt.callLater(lst.forceActiveFocus)
                                    //                                    lst.forceActiveFocus()
                                }
                            }
                        }

                        Loader{
                            anchors.horizontalCenter: parent.horizontalCenter
                            //                            width : parent.width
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

                                highlight: Rectangle {
                                    z: -1
                                    color: highlighterColor
                                    border.width: 1
                                    border.color: "#cccccc"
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
                                        //                                        print(citiesListView.currentItem.txt.text)
                                        //                                        print(dataModel.cityModel.get(citiesListView.currentIndex).text)
                                        cityTextField.text = dataModel.cityModel.get(citiesListView.currentIndex).city //citiesListView.currentItem.txt.text
                                        dataModel.city = dataModel.cityModel.get(citiesListView.currentIndex).city// citiesListView.currentItem.txt.text
//                                        print("city changed : ")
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
                                        pane2.visible = false
                                        lst.forceActiveFocus()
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
                Layout.preferredWidth: 310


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
                                if (event.key === TeleCommande.ok)
                                    __platform.launchSettings()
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
                            text: 'Remap Home button'
                            leftPadding: 22
                            font.pixelSize: 15
                            font.weight: Font.Bold
                            color: textColor
                        }
                        Switch {
                            id: homeBingSwitch
                            focus: true
                            checked: dataModel.homeBinding
                            Keys.onPressed: function (event) {
                                if (event.key === TeleCommande.ok
                                        || event.key === Qt.Key_Space) {
                                    dataModel.homeBinding = !dataModel.homeBinding
                                }
                            }
                        }
                    }
                }

                ColumnLayout {
                    spacing: 0
                    anchors.fill: parent
                    Rectangle {
                        z: 1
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
                        highlight: Rectangle {
                            color: highlighterColor
                            z: -1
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
}
