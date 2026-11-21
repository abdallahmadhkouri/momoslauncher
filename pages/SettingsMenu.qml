import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import momoslaunchermain

//TODO: optimization (variables, simplification)
//TODO: when country changes defaultCity(last saved one or capital, bydefault takes capital unless a validated city is saved) goes the city
//TODO: separate component for the highliter, with animations

Drawer {
    id: settingsMenu

    property color highlighterColor1: "#404244"
    property color highlighterColor2: "#343537"
    property color textColor: "#D1D1D1"
    // true while the pane itself writes the city into the field, so that write does not
    // start another search.
    property bool settingCityText: false

    // The country is saved when the user presses OK on it, never while scrolling.
    function commitCountry() {
        if (allCountriesListView.currentIndex < 0 || allCountriesListView.currentIndex >= dataModel.allCountriesModel.count)
            return;
        var row = dataModel.allCountriesModel.get(allCountriesListView.currentIndex);
        dataModel.manualCountry = true;
        dataModel.selectedCountry = row.name;
        dataModel.selectedCountryCode = row.countryCode;
        dataModel.selectedCountryIndex = allCountriesListView.currentIndex;
        // A city in the country we just left is not a location any more.
        if (dataModel.cityCountryCode !== "" && dataModel.cityCountryCode !== dataModel.selectedCountryCode)
            dataModel.clearCity();
    }

    edge: Qt.RightEdge

    Overlay.modal: Rectangle {
        color: "#aa000000"
    }

    //Key Back
    // Keys.onPressed: function (event) {
    //     if (event.key === Qt.Key_Back || event.key === TeleCommande.back) {
    //         event.accepted = true;
    //         settingsMenu.close();
    //         head.appSettings.forceActiveFocus();
    //     }
    // }
    onClosed: {
        pane2.finished = true;
        pane2.busy = false;
        pane2.visible = false;
        lst.currentIndex = 0;
        if (stepper.opened)
            stepper.forceActiveFocus();
        else
            head.appSettings.forceActiveFocus();
    }
    onOpened: {
        lst.forceActiveFocus();
    }

    RowLayout {
        height: parent.height
        spacing: 0

        Rectangle {
            id: pane2

            property bool busy: false
            property bool finished: false
            // true while the suggestions own the remote; the Loader recreates the list
            // when results arrive, which drops any focus set before that moment
            property bool listMode: false

            // The suggestion list is the Loader's item (its id lives inside a Component, so
            // it is not addressable from here - that raised ReferenceError at runtime).
            function focusCityList() {
                if (popupLdr.item === null)
                    return;
                popupLdr.item.currentIndex = 0;
                popupLdr.item.forceActiveFocus();
            }

            Layout.fillHeight: true
            Layout.preferredWidth: pane1.width * 0.6 //200
            color: "#1B1C1E"
            visible: false

            Keys.onPressed: function (event) {
                if (event.key === Qt.Key_Back || event.key === TeleCommande.back) {
                    event.accepted = true;
                    settingsMenu.close();
                    head.appSettings.forceActiveFocus();
                }
            }
            onActiveFocusChanged: if (dataModel.settingsModel.get(lst.currentIndex).txt === "Select your city") {
                cityTextField.forceActiveFocus();
            } else if (dataModel.settingsModel.get(lst.currentIndex).txt === "Select Country") {
                allCountriesListView.forceActiveFocus();
            }
            onVisibleChanged: if (visible) {
                if (dataModel.settingsModel.get(lst.currentIndex).txt === "Select your city") {
                    // A list from the last time the pane was open is not this session's search.
                    dataModel.cityModel.clear();
                    cityTextField.clear();
                    citySelectionContent.visible = true;
                    // The field takes the focus and asks Android for its keyboard. Nothing
                    // raises the IME on its own on a TV: no tap, and the remote can't.
                    Qt.callLater(function () {
                        // The real editor is an Android EditText (see Launcher.java): Qt's
                        // own field never gets a usable EditorInfo, so the IME draws nothing.
                        var win = cityTextField.Window.window;
                        var p = cityTextField.mapToItem(null, 0, 0);
                        // The field keeps the QML focus as well: when the IME closes, the
                        // remote's keys come back through its Keys handler.
                        cityTextField.forceActiveFocus();
                        __platform.openCityInput(cityTextField.text,
                                                 p.x / win.width, p.y / win.height,
                                                 cityTextField.width / win.width,
                                                 cityTextField.height / win.height);
                    });
                } else if (dataModel.settingsModel.get(lst.currentIndex).txt === "Select Country") {
                    // The rows are built here, not at start-up: 249 of them cost ~95 ms of
                    // cold start and this pane is opened a handful of times in a lifetime.
                    dataModel.ensureCountries();
                    editCountryContent.visible = true;
                    // The focus has to move into the list, or the remote keeps driving the
                    // settings rows: the pane opened, nothing was highlighted, DOWN walked
                    // the menu instead of the countries and OK committed nothing.
                    Qt.callLater(allCountriesListView.forceActiveFocus);
                }
            } else {
                citySelectionContent.visible = false;
                editCountryContent.visible = false;
                __platform.closeCityInput();
                finished = true;
                busy = false;
            }

            Item {
                id: editCountryContent

                anchors.fill: parent

                ListView {
                    id: allCountriesListView

                    property bool firstModelLoad: true

                    anchors.fill: parent
                    currentIndex: dataModel.selectedCountryIndex
                    focus: true
                    highlightMoveDuration: 500
                    model: dataModel.allCountriesModel

                    delegate: Rectangle {
                        id: countryRow

                        // Accessibility (2026-10-10, P1)
                        Accessible.role: Accessible.ListItem
                        Accessible.name: model.name
                        Accessible.focusable: true

                        color: "transparent"
                        height: 30
                        width: allCountriesListView.width

                        Text {
                            anchors.centerIn: parent
                            color: textColor
                            font.pixelSize: 14
                            height: parent.height
                            leftPadding: 22
                            text: model.name
                            verticalAlignment: Text.AlignVCenter
                            width: parent.width
                        }
                    }
                    highlight: HighLighter {
                        hasFocus: allCountriesListView.activeFocus
                    }

                    Keys.onPressed: function (event) {
                        if (event.key === TeleCommande.back || event.key === TeleCommande.right) {
                            pane2.visible = false;
                            lst.forceActiveFocus();
                        } else if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                            commitCountry();
                            event.accepted = true;
                        }
                    }
                    onCurrentItemChanged: {
                        // Browsing is not choosing. This used to write the country on every
                        // move of the D-pad - on a 249-row list that silently rewrote the saved
                        // country as you scrolled (measured on the box: it landed on Tuvalu) and
                        // could wipe the city through the "city in another country" rule.
                        // The choice is committed on OK only (see commitCountry).
                        firstModelLoad = false;
                    }
                    onFocusChanged: {
                        allCountriesListView.currentIndex = dataModel.selectedCountryIndex;
                    }

                    Connections {
                        function onSelectedCountryIndexChanged() {
                            allCountriesListView.currentIndex = dataModel.selectedCountryIndex;
                        }

                        target: dataModel
                    }
                }
            }
            Item {
                id: citySelectionContent

                anchors.fill: parent
                visible: false

                Column {
                    id: pane2Column

                    anchors.fill: parent
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.topMargin: 20
                    spacing: 10

                    TextField {
                        id: cityTextField

                        anchors.horizontalCenter: parent.horizontalCenter
                        color: textColor
                        // Qt passes the input hints to Android's EditorInfo. With no hint the
                        // type arrives as NULL and Gboard starts an empty input view - it
                        // "shows" without a keyboard. A text hint gives it a real type.
                        inputMethodHints: Qt.ImhPreferLatin | Qt.ImhNoAutoUppercase
                        placeholderText: dataModel.city
                        placeholderTextColor: textColor
                        // Editable, and the system keyboard (Gboard) is what types here:
                        // the field raises it when it takes focus - see onActiveFocusChanged.
                        width: parent.width * 0.9

                        Keys.onPressed: function (event) {
                            if (event.key === TeleCommande.down && cityTextField.text.length > 0 && dataModel.cityModel.count > 0) {
                                pane2.listMode = true;
                                __platform.closeCityInput();
                                pane2.focusCityList();
                                event.accepted = true;
                            } else if (event.key === TeleCommande.back || event.key === TeleCommande.right) {
                                dataModel.cityModel.clear();
                                pane2.visible = false;
                                Qt.callLater(lst.forceActiveFocus);
                            }
                        }
                        // onTextChanged, not onTextEdited: on a TV the text arrives through the
                        // on-screen keyboard as an input-method event, which does not raise
                        // textEdited - the search never fired. Guard the programmatic set below.
                        onTextChanged: {
                            if (settingsMenu.settingCityText)
                                return;
                            if (cityTextField.text.length === 0) {
                                cityDebounce.stop();
                                dataModel.cityModel.clear();
                            } else {
                                pane2.finished = false;
                                cityDebounce.restart();
                            }
                        }
                    }
                    // The native field is the keyboard's target; its text and its DOWN/OK
                    // arrive here.
                    Connections {
                        target: __platform

                        function onCityTextChanged(text) {
                            pane2.listMode = false;
                            settingsMenu.settingCityText = true;
                            cityTextField.text = text;
                            settingsMenu.settingCityText = false;
                            cityDebounce.restart();
                        }

                        function onCityInputDone() {
                            pane2.listMode = true;
                            __platform.closeCityInput();
                            // The native view still holds Android's focus for a moment; a
                            // focus request made now is overridden when the Activity takes
                            // it back, and every key keeps landing on the hidden EditText.
                            cityFocusTimer.restart();
                        }
                    }
                    Timer {
                        id: cityFocusTimer

                        interval: 220
                        repeat: false

                        onTriggered: {
                            if (pane2.listMode && dataModel.cityModel.count > 0)
                                pane2.focusCityList();
                        }
                    }
                    // The Loader swaps busy -> list when the answer arrives, so the list that
                    // exists now is not the one that got the focus a moment ago.
                    Connections {
                        target: dataModel.cityModel

                        function onCountChanged() {
                            if (pane2.listMode && count > 0)
                                pane2.focusCityList();
                        }
                    }
                    // One request per pause, not one per keystroke.
                    Timer {
                        id: cityDebounce

                        interval: 300
                        repeat: false

                        onTriggered: dataModel.fetchAutocomplete(cityTextField.text)
                    }
                    Loader {
                        id: popupLdr

                        anchors.horizontalCenter: parent.horizontalCenter
                        sourceComponent: dataModel.autocompleteLoading ? busy_component : lv_component
                    }
                    // The system keyboard (Gboard) is what types here, raised by the field
                    // itself. controls/TvKeyboard.qml is kept as the fallback for a device
                    // with no IME at all, but the city pane does not show it.
                    Component {
                        id: busy_component

                        BusyIndicator {
                            running: true
                        }
                    }
                    Component {
                        id: lv_component

                        ListView {
                            id: citiesListView

                            signal focusRequested

                            // NOT focus:true. A focusable ListView inside a Loader takes the
                            // active focus the moment it is created, which is at once: the
                            // city field then never holds focus, so the IME never opened and
                            // typed characters went nowhere. The field keeps the focus; the
                            // list is focused explicitly when the remote moves down into it.
                            focus: false
                            height: Math.max(140, pane2Column.height - 330)
                            model: dataModel.cityModel
                            spacing: 10
                            width: pane2Column.width

                            delegate: Rectangle {
                                id: cityRow

                                property alias txt: cityDelegateText

                                // Accessibility (2026-10-10, P1)
                                Accessible.role: Accessible.ListItem
                                Accessible.name: model.label
                                Accessible.focusable: true

                                color: "transparent"
                                height: 30
                                width: allCountriesListView.width

                                Text {
                                    id: cityDelegateText

                                    anchors.fill: parent
                                    color: textColor
                                    font.pixelSize: 15
                                    leftPadding: 18
                                    text: model.label
                                    verticalAlignment: Text.AlignVCenter
                                    wrapMode: Text.Wrap
                                }
                            }
                            highlight: HighLighter {
                                hasFocus: citiesListView.activeFocus
                            }

                            Keys.onPressed: function (event) {
                                if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return) {
                                    if (citiesListView.currentIndex < 0 || citiesListView.currentIndex >= dataModel.cityModel.count)
                                        return;
                                    // The geocoder already returned the coordinates: one
                                    // lookup, no follow-up request, no empty lat/lng.
                                    var chosen = dataModel.cityModel.get(citiesListView.currentIndex);
                                    dataModel.selectCity(citiesListView.currentIndex);
                                    settingsMenu.settingCityText = true;
                                    cityTextField.text = chosen.city;
                                    settingsMenu.settingCityText = false;
                                    pane2.finished = true;
                                    event.accepted = true;
                                } else if (event.key === TeleCommande.up) {
                                    if (currentIndex < 1) {
                                        // Back to typing: reopen the native editor.
                                        pane2.listMode = false;
                                        cityTextField.forceActiveFocus();
                                        var win = cityTextField.Window.window;
                                        var p = cityTextField.mapToItem(null, 0, 0);
                                        __platform.openCityInput(cityTextField.text,
                                                                 p.x / win.width, p.y / win.height,
                                                                 cityTextField.width / win.width,
                                                                 cityTextField.height / win.height);
                                    }
                                } else if (event.key === TeleCommande.back || event.key === TeleCommande.right) {
                                    cityTextField.clear();
                                    dataModel.cityModel.clear();
                                    pane2.visible = false;
                                    Qt.callLater(lst.forceActiveFocus);
                                }
                            }
                        }
                    }
                }
            }
        }
        Rectangle {
            id: pane1

            Layout.fillHeight: true
            Layout.preferredWidth: window.width * 0.38// parent.width * 0.7

            color: "#252627"

            Keys.onPressed: function (event) {
                if (event.key === Qt.Key_Back || event.key === TeleCommande.back) {
                    event.accepted = true;
                    settingsMenu.close();
                    head.appSettings.forceActiveFocus();
                }
            }

            Component {
                id: btn

                RowLayout {
                    height: pane1.height * 0.08
                    width: pane1.width

                    Label {
                        color: textColor
                        focus: true
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        leftPadding: 22
                        text: "System Settings"

                        // Accessibility (2026-10-10, P1): a focusable Label acting as a button.
                        Accessible.role: Accessible.Button
                        Accessible.name: text
                        Accessible.focusable: true

                        Keys.onPressed: function (event) {
                            if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return) {
                                event.accepted = true;
                                __platform.launchSettings();
                            }
                        }
                    }
                }
            }
            Component {
                id: btn2

                ColumnLayout {
                    Layout.fillWidth: false
                    height: pane1.height * 0.08
                    spacing: -10
                    width: pane1.width

                    Label {
                        color: textColor
                        focus: true
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        leftPadding: 22
                        text: "Select Country"

                        Accessible.role: Accessible.Button
                        Accessible.name: text
                        Accessible.focusable: true

                        Keys.onPressed: function (event) {
                            if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === TeleCommande.left) {
                                pane2.visible = true;
                                pane2.forceActiveFocus();
                            }
                        }
                    }
                    Label {
                        color: textColor
                        font.pixelSize: 12
                        font.weight: Font.Light
                        leftPadding: 22
                        text: dataModel.selectedCountry
                    }
                }
            }
            Component {
                id: mnu

                ColumnLayout {
                    height: pane1.height * 0.08
                    spacing: -10
                    width: pane1.width

                    Label {
                        color: textColor
                        focus: true
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        leftPadding: 22
                        text: "Choose City"

                        Accessible.role: Accessible.Button
                        Accessible.name: text
                        Accessible.focusable: true

                        Keys.onPressed: function (event) {
                            if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return || event.key === TeleCommande.left) {
                                pane2.visible = true;
                                pane2.forceActiveFocus();
                            }
                        }
                    }
                    Label {
                        color: textColor
                        font.pixelSize: 12
                        font.weight: Font.Light
                        leftPadding: 22
                        text: dataModel.city
                    }
                }
            }
            Component {
                id: swc

                RowLayout {
                    height: pane1.height * 0.08
                    width: pane1.width

                    Label {
                        color: textColor
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        leftPadding: 22
                        text: 'Default launcher (home button)'
                    }
                    Switch {
                        id: homeBingSwitch

                        // Accessibility (2026-10-10, P1)
                        Accessible.name: "Default launcher (home button)"

                        checked: dataModel.homeBinding
                        enabled: true
                        focus: true

                        Keys.onPressed: function (event) {
                            if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return) {
                                accessibilityPopup.open();
                            }
                        }
                    }
                }
            }
            Component {
                id: launchUITour

                ColumnLayout {
                    Layout.fillWidth: false
                    height: pane1.height * 0.08
                    spacing: -10
                    width: pane1.width

                    Label {
                        color: textColor
                        focus: true
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        leftPadding: 22
                        text: "How to use the app"

                        Accessible.role: Accessible.Button
                        Accessible.name: text
                        Accessible.focusable: true

                        Keys.onPressed: function (event) {
                            if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return) {
                                stepper.open();
                                settingsMenu.close();
                            }
                        }
                    }
                    Label {
                        color: textColor
                        font.pixelSize: 12
                        font.weight: Font.Light
                        leftPadding: 22
                        text: "See how to add/remove apps, widgets or backgrounds"
                    }
                }
            }
            Component {
                id: appVersion

                ColumnLayout {
                    Layout.fillWidth: false
                    height: pane1.height * 0.08
                    spacing: -10
                    width: pane1.width

                    Label {
                        color: textColor
                        focus: true
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        leftPadding: 22
                        text: "Application version"

                        // Informational, not a button — it is in the list, but pressing OK does
                        // nothing, and saying so is better than pretending otherwise.
                        Accessible.role: Accessible.StaticText
                        Accessible.name: text + ": " + Application.version
                    }
                    Label {
                        color: textColor
                        font.pixelSize: 12
                        font.weight: Font.Light
                        leftPadding: 22
                        text: Application.version
                    }
                }
            }
            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                Rectangle {
                    Layout.fillWidth: true
                    color: "#393939"
                    height: 80
                }
                ListView {
                    id: lst

                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    focus: true
                    model: dataModel.settingsModel
                    spacing: 12

                    delegate: Component {
                        id: delegateComponent

                        Loader {
                            sourceComponent: switch (txt) {
                            case "System settings":
                                return btn;
                            case "Select Country":
                                return btn2;
                            case "Select your city":
                                return mnu;
                            case "Home button remapping":
                                return swc;
                            case "UI tour":
                                return launchUITour;
                            case "App version":
                                return appVersion;
                            }
                        }
                    }
                    highlight: HighLighter {
                        hasFocus: lst.activeFocus
                    }

                    onCurrentIndexChanged: {
                        if (dataModel.settingsModel.get(lst.currentIndex).submenu === true) {
                            pane2.visible = false;
                            pane2.visible = true;
                        } else
                            pane2.visible = false;
                    }
                }
            }
        }
    }
}
