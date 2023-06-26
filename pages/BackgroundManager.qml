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


    function refreshData(){
        var doc = new XMLHttpRequest();
        doc.onreadystatechange = function() {
            if (doc.readyState === XMLHttpRequest.DONE) {
                backgroundImageJson = doc.responseText;
                var mdlTemp = JSON.parse(backgroundImageJson)
                imagesGridView.model = mdlTemp.backgroundImages// JSON.parse(backgroundImageJson[0]);
            }
        }
        doc.open("GET", "https://momoslauncher-default-rtdb.europe-west1.firebasedatabase.app/backgroundImages.json");
        doc.send();
    }

    background: Rectangle {
        color: 'black'
        opacity: .6
    }
    onOpened: {
        tab2.forceActiveFocus()
        refreshData()
    }

    TabBar {
        id: bar
        width: parent.width
        height: parent.height/7
        contentHeight : height
        anchors.top : parent.top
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
                imagesGridView.forceActiveFocus()
            }

            GridView {
                id: imagesGridView
                anchors.fill: parent
               // model: JSON.parse(backgroundImageJson);

                cellHeight: height / 3
                cellWidth: width / 4
                highlight: Item {
                    width: imagesGridView.cellWidth +11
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
                    Keys.onPressed: function(event) {
                        if(event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                            backgroundType = 0
                            backgroundType = 1
                            imageUrl = ""
                            imageUrl = modelData.image
                            imgAuthor = ""
                            imgAuthor = modelData.author
                            imgSource = ""
                            imgSource = modelData.source
                        }
                        else if (event.key === TeleCommande.up ) {
                            if (index < 4)
                                bar.forceActiveFocus()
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
                choosePlugin.forceActiveFocus()
            }

            GridView {
                id: choosePlugin
                anchors.fill: parent
                model: ListModel {
                    ListElement { name: "darkBlue"; Color1: "darkBlue"; Color2: "darkBlue" }
                    ListElement { name: "darkGreen"; Color1: "darkGreen"; Color2: "darkGreen"  }
                    ListElement { name: "Blue"; Color1: "blue"; Color2: "blue"  }
                    ListElement { name: "dark blue"; Color1: "darkGrey"; Color2: "darkGrey"  }
                    ListElement { name: "Gray"; Color1: "gray"; Color2: "gray" }
                    ListElement { name: "Yellow"; Color1: "darkGray"; Color2: "yellow"  }
                    ListElement { name: "Blue"; Color1: "blue"; Color2: "gray"  }
                    ListElement { name: "dark blue"; Color1: "darkBlue"; Color2: "gray"  }
                }
                cellHeight: height / 3
                cellWidth: width / 4
                highlight: Item {
                    width: choosePlugin.cellWidth +11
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
                    Keys.onPressed: function(event) {
                        if(event.key === TeleCommande.ok || event.key === Qt.Key_Space) {
                            backgroundType = 1
                            backgroundType = 0
                            gradColor1 = Color1
                            gradColor2 = Color2
                        }
                        else if (event.key === TeleCommande.up ) {
                            if (index < 4)
                                bar.forceActiveFocus()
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

