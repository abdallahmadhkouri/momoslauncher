import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import launcher
import services

Popup {
    id: backgroundManager
    width: window.width * 0.8
    height: window.height * 0.8
    dim: true
    modal: true
    anchors.centerIn: parent
    padding: 0

    Overlay.modal: Rectangle {
        color: "#aa000000"
    }

    property int backgroundType
    property color gradColor1
    property color gradColor2
    property url imageUrl
    property string imgAuthor
    property string imgSource

    property var backgroundImageJson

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
        width: parent.width
        height: parent.height / 7
        contentHeight: height
        anchors.top: parent.top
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

        Keys.onDownPressed: beackgroundStack.children[currentIndex].up()
    }

    StackLayout {
        id: beackgroundStack
        width: parent.width
        height: parent.height - bar.height
        anchors.bottom: parent.bottom
        currentIndex: bar.currentIndex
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
                highlight: Item {
                    width: imagesGridView.cellWidth + 11
                    height: imagesGridView.cellHeight
                    Rectangle {
                        anchors.fill: parent
                        //                        anchors.margins: 22
                        radius: 10
                        color: "white"
                        visible: imagesGridView.focus
                    }
                }

                delegate: Item {
                    Keys.onPressed: function (event) {
                        if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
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
                    width: imagesGridView.cellWidth
                    height: imagesGridView.cellHeight
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: 10
                        color: "gray"
                        border.color: '#ccc'

                        Image {
                            anchors.fill: parent
                            anchors.margins: 1
                            source: modelData.thumbnail
                        }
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
                model: ListModel {
                    ListElement {
                        name: "Midnight Blue"
                        Color1: "#000033"
                        Color2: "#000066"
                    }
                    ListElement {
                        name: "Forest Green"
                        Color1: "#004d00"
                        Color2: "#009900"
                    }
                    ListElement {
                        name: "Ocean Blue"
                        Color1: "#0000cc"
                        Color2: "#0000ff"
                    }
                    ListElement {
                        name: "Charcoal Grey"
                        Color1: "#333333"
                        Color2: "#666666"
                    }
                    ListElement {
                        name: "Slate Gray"
                        Color1: "#708090"
                        Color2: "#708090"
                    }
                    ListElement {
                        name: "Deep Black"
                        Color1: "#000000"
                        Color2: "#000000"
                    }
                    ListElement {
                        name: "Dark Brown"
                        Color1: "#654321"
                        Color2: "#3d2b1f"
                    }
                    ListElement {
                        name: "Dark Olive Green"
                        Color1: "#556b2f"
                        Color2: "#6b8e23"
                    }
                    ListElement {
                        name: "Dark Slate Gray"
                        Color1: "#2f4f4f"
                        Color2: "#708090"
                    }
                    ListElement {
                        name: "Dark Red"
                        Color1: "#8b0000"
                        Color2: "#a52a2a"
                    }
                    ListElement {
                        name: "Dark Orange"
                        Color1: "#ff8c00"
                        Color2: "#ff4500"
                    }
                    ListElement {
                        name: "Dark Violet"
                        Color1: "#9400d3"
                        Color2: "#8a2be2"
                    }
                    ListElement {
                        name: "Dark Turquoise"
                        Color1: "#00ced1"
                        Color2: "#40e0d0"
                    }
                    ListElement {
                        name: "Dark Goldenrod"
                        Color1: "#b8860b"
                        Color2: "#daa520"
                    }
                    ListElement {
                        name: "Dark Green"
                        Color1: "#006400"
                        Color2: "#556b2f"
                    }
                    ListElement {
                        name: "Dark Khaki"
                        Color1: "#bdb76b"
                        Color2: "#f0e68c"
                    }
                    ListElement {
                        name: "Dark Magenta"
                        Color1: "#8b008b"
                        Color2: "#c71585"
                    }
                    ListElement {
                        name: "Dark Sea Green"
                        Color1: "#8fbc8f"
                        Color2: "#20b2aa"
                    }
                    ListElement {
                        name: "Dark Blue"
                        Color1: "#00008b"
                        Color2: "#0000cd"
                    }
                }
                cellHeight: height / 3
                cellWidth: width / 4
                highlight: Item {
                    width: choosePlugin.cellWidth + 11
                    height: choosePlugin.cellHeight
                    Rectangle {
                        anchors.fill: parent
                        //                        anchors.margins: 22
                        radius: 10
                        color: "white"
                        visible: choosePlugin.focus
                    }
                }

                delegate: Item {
                    Keys.onPressed: function (event) {
                        if (event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                            backgroundType = 1;
                            backgroundType = 0;
                            gradColor1 = Color1;
                            gradColor2 = Color2;
                        } else if (event.key === TeleCommande.up) {
                            if (index < 4)
                                bar.forceActiveFocus();
                        }
                    }
                    width: choosePlugin.cellWidth
                    height: choosePlugin.cellHeight
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 3
                        radius: 10
                        border.color: '#ccc'
                        gradient: Gradient {
                            GradientStop {
                                position: 0.0
                                color: Color1//"#00000066"
                            }
                            GradientStop {
                                position: 1.0
                                color: Color2 //"#FF000000"
                            }
                        }
                    }
                }
            }
        }
    }
}
