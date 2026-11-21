import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import momoslaunchermain
import services

Popup {
    id: backgroundManager

    property var backgroundImageJson
    property int backgroundType
    property color gradColor1
    property color gradColor2
    property url imageUrl
    property string imgAuthor
    property string imgSource

    function refreshData() {
        var doc = new XMLHttpRequest();
        doc.onreadystatechange = function () {
            if (doc.readyState === XMLHttpRequest.DONE) {
                backgroundImageJson = doc.responseText;
                var mdlTemp = JSON.parse(backgroundImageJson);
                imagesGridView.model = mdlTemp.backgroundImages;// JSON.parse(backgroundImageJson[0]);
            }
        };
        doc.open("GET", "https://momoslauncher-default-rtdb.europe-west1.firebasedatabase.app/backgroundImages.json");
        doc.send();
    }

    anchors.centerIn: parent
    dim: true
    height: window.height * 0.8
    modal: true
    padding: 0
    width: window.width * 0.8

    Overlay.modal: Rectangle {
        color: "#aa000000"
    }
    background: Rectangle {
        color: 'black'
        opacity: .6
    }

    onOpened: {
        tab2.forceActiveFocus();
        refreshData();
    }

    TabBar {
        id: bar

        anchors.top: parent.top
        contentHeight: height
        height: parent.height / 7
        width: parent.width

        Keys.onDownPressed: beackgroundStack.children[currentIndex].up()

        //        TabButton {
        //            id: tab1
        //            text: qsTr("Interactive")
        //        }
        TabButton {
            id: tab2

            text: qsTr("Images")
        }
        TabButton {
            text: qsTr("Colors")
        }
        TabButton {
            id: tab3

            text: qsTr("Living")
        }
    }
    StackLayout {
        id: beackgroundStack

        anchors.bottom: parent.bottom
        currentIndex: bar.currentIndex
        height: parent.height - bar.height
        width: parent.width

        //        Item {
        //            id: interactiveTab

        //        }
        Item {
            id: imagesTab

            function up() {
                imagesGridView.forceActiveFocus();
            }

            GridView {
                id: imagesGridView

                anchors.fill: parent

                // model: JSON.parse(backgroundImageJson);

                cellHeight: height / 3
                cellWidth: width / 4

                delegate: Item {
                    id: imageCell

                    height: imagesGridView.cellHeight
                    width: imagesGridView.cellWidth

                    // Accessibility (2026-10-10, P1): a picture is this cell's only label; the
                    // author is the one useful name for it.
                    Accessible.role: Accessible.ListItem
                    Accessible.name: modelData.author ? ("Background image by " + modelData.author) : ("Background image " + (index + 1))
                    Accessible.focusable: true

                    Keys.onPressed: function (event) {
                        if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return) {
                            backgroundType = 0;
                            backgroundType = 1;
                            imageUrl = "";
                            imageUrl = modelData.image;
                            imgAuthor = "";
                            imgAuthor = modelData.author;
                            imgSource = "";
                            imgSource = modelData.source;
                        } else if (event.key === TeleCommande.up) {
                            if (index < 4)
                                bar.forceActiveFocus();
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        border.color: '#ccc'
                        color: "gray"
                        radius: 10

                        Image {
                            anchors.fill: parent
                            anchors.margins: 1
                            asynchronous: true
                            source: modelData.thumbnail
                        }
                    }
                }
                highlight: Item {
                    height: imagesGridView.cellHeight
                    width: imagesGridView.cellWidth + 11

                    Rectangle {
                        anchors.fill: parent
                        color: "white"
                        //                        anchors.margins: 22
                        radius: 10
                        visible: imagesGridView.focus
                    }
                }
            }
        }
        Item {
            id: colorsTab

            function up() {
                choosePlugin.forceActiveFocus();
            }

            GridView {
                id: choosePlugin

                anchors.fill: parent
                cellHeight: height / 3
                cellWidth: width / 4

                delegate: Item {
                    id: colorCell

                    height: choosePlugin.cellHeight
                    width: choosePlugin.cellWidth

                    // Accessibility (2026-10-10, P1): each gradient already has a name.
                    Accessible.role: Accessible.ListItem
                    Accessible.name: name
                    Accessible.focusable: true

                    Keys.onPressed: function (event) {
                        if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return) {
                            backgroundType = 1;
                            backgroundType = 0;
                            gradColor1 = Color1;
                            gradColor2 = Color2;
                        } else if (event.key === TeleCommande.up) {
                            if (index < 4)
                                bar.forceActiveFocus();
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        border.color: '#ccc'
                        radius: 10

                        gradient: Gradient {
                            GradientStop {
                                color: Color1//"#00000066"
                                position: 0.0
                            }
                            GradientStop {
                                color: Color2 //"#FF000000"
                                position: 1.0
                            }
                        }
                    }
                }
                highlight: Item {
                    height: choosePlugin.cellHeight
                    width: choosePlugin.cellWidth + 11

                    Rectangle {
                        anchors.fill: parent
                        color: "white"
                        //                        anchors.margins: 22
                        radius: 10
                        visible: choosePlugin.focus
                    }
                }
                model: ListModel {
                    ListElement {
                        Color1: "#000033"
                        Color2: "#000066"
                        name: "Midnight Blue"
                    }
                    ListElement {
                        Color1: "#004d00"
                        Color2: "#009900"
                        name: "Forest Green"
                    }
                    ListElement {
                        Color1: "#0000cc"
                        Color2: "#0000ff"
                        name: "Ocean Blue"
                    }
                    ListElement {
                        Color1: "#333333"
                        Color2: "#666666"
                        name: "Charcoal Grey"
                    }
                    ListElement {
                        Color1: "#708090"
                        Color2: "#708090"
                        name: "Slate Gray"
                    }
                    ListElement {
                        Color1: "#000000"
                        Color2: "#000000"
                        name: "Deep Black"
                    }
                    ListElement {
                        Color1: "#654321"
                        Color2: "#3d2b1f"
                        name: "Dark Brown"
                    }
                    ListElement {
                        Color1: "#556b2f"
                        Color2: "#6b8e23"
                        name: "Dark Olive Green"
                    }
                    ListElement {
                        Color1: "#2f4f4f"
                        Color2: "#708090"
                        name: "Dark Slate Gray"
                    }
                    ListElement {
                        Color1: "#8b0000"
                        Color2: "#a52a2a"
                        name: "Dark Red"
                    }
                    ListElement {
                        Color1: "#ff8c00"
                        Color2: "#ff4500"
                        name: "Dark Orange"
                    }
                    ListElement {
                        Color1: "#9400d3"
                        Color2: "#8a2be2"
                        name: "Dark Violet"
                    }
                    ListElement {
                        Color1: "#00ced1"
                        Color2: "#40e0d0"
                        name: "Dark Turquoise"
                    }
                    ListElement {
                        Color1: "#b8860b"
                        Color2: "#daa520"
                        name: "Dark Goldenrod"
                    }
                    ListElement {
                        Color1: "#006400"
                        Color2: "#556b2f"
                        name: "Dark Green"
                    }
                    ListElement {
                        Color1: "#bdb76b"
                        Color2: "#f0e68c"
                        name: "Dark Khaki"
                    }
                    ListElement {
                        Color1: "#8b008b"
                        Color2: "#c71585"
                        name: "Dark Magenta"
                    }
                    ListElement {
                        Color1: "#8fbc8f"
                        Color2: "#20b2aa"
                        name: "Dark Sea Green"
                    }
                    ListElement {
                        Color1: "#00008b"
                        Color2: "#0000cd"
                        name: "Dark Blue"
                    }
                }
            }
        }
        Item {
            id: livingTab

            function up() {
                livingCard.forceActiveFocus();
            }

            Rectangle {
                id: livingCard

                // 16:9 card, centred — the scene is the product, so it gets a real preview
                anchors.centerIn: parent
                border.color: livingCard.activeFocus ? "white" : "#666"
                border.width: livingCard.activeFocus ? 3 : 1
                color: "#101418"
                focus: false
                height: Math.min(parent.height * 0.86, width * 9 / 16)
                radius: 10
                width: Math.min(parent.width * 0.46, height * 16 / 9)

                Accessible.focusable: true
                Accessible.name: qsTr("Living landscape background")
                Accessible.role: Accessible.ListItem

                Keys.onPressed: function (event) {
                    if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth
                            || event.key === Qt.Key_Space || event.key === Qt.Key_Return) {
                        backgroundType = 3;
                        event.accepted = true;
                    } else if (event.key === TeleCommande.up) {
                        bar.forceActiveFocus();
                        event.accepted = true;
                    }
                }

                LivingScene {
                    id: livingPreview

                    anchors.fill: parent
                    anchors.margins: 3
                    clip: true
                    quality: 0
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    anchors.left: parent.left
                    anchors.margins: 10
                    color: "#99000000"
                    height: 34
                    radius: 6
                    width: livingLabel.width + 20

                    Text {
                        id: livingLabel

                        anchors.centerIn: parent
                        color: "white"
                        font.pixelSize: 16
                        text: qsTr("Living landscape — follows the sun")
                    }
                }
            }
        }
    }
}
