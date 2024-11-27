import QtQuick
import QtQuick.Controls.Material
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
// import QtMultimedia
import momoslaunchermain

Popup {
    id: stepperPopup

    property int currentIndex: 0
    property list<Item> data  //: []
    property int dataListLength: data.length
    property alias pages: pageLoader.data

    modal: false

    background: Rectangle {
        id: rec

        opacity: 0
    }

    onCurrentIndexChanged: {
        txt1.text = data[currentIndex].text;
        anim1.from = shp.innerRectX;
        anim2.from = shp.innerRectY;
        anim3.from = shp.innerRectWidth;
        anim4.from = shp.innerRectHeight;
        anim1.to = data[currentIndex].innerRectX;
        anim2.to = data[currentIndex].innerRectY;
        anim3.to = data[currentIndex].innerRectWidth;
        anim4.to = data[currentIndex].innerRectHeight;
        highlighterAnimation.start();
    }
    onOpened: {
        currentIndex = 0;
        txt1.text = data[currentIndex].text;
        anim1.from = headContents.x; //shp.innerRectX
        anim2.from = headContents.y; //shp.innerRectY
        anim3.from = headContents.width;//shp.innerRectWidth
        anim4.from = headContents.height;//shp.innerRectHeight
        anim1.to = data[currentIndex].innerRectX;
        anim2.to = data[currentIndex].innerRectY;
        anim3.to = data[currentIndex].innerRectWidth;
        anim4.to = data[currentIndex].innerRectHeight;
        highlighterAnimation.start();
    }

    Shape {
        id: shp

        property int cornerRadius: 5 // Variable to control corner radius

        property int innerRectHeight: 0 // Variable to control inner rectangle height
        property int innerRectWidth: 0 // Variable to control inner rectangle width
        property int innerRectX: stepperPopup.width / 2  // Variable to control inner rectangle x position
        property int innerRectY: stepperPopup.height / 2  // Variable to control inner rectangle y position

        anchors.centerIn: parent
        height: stepperPopup.height
        width: stepperPopup.width

        ShapePath {
            id: combinedRectangle

            fillColor: "#BC000000" //"#CC000000"
            fillRule: ShapePath.OddEvenFill
            strokeColor: "transparent"
            strokeWidth: 0

            // Outer rectangle
            PathMove {
                x: 0
                y: 0
            }
            PathLine {
                x: stepperPopup.width
                y: 0
            }
            PathLine {
                x: stepperPopup.width
                y: stepperPopup.height
            }
            PathLine {
                x: 0
                y: stepperPopup.height
            }
            PathLine {
                x: 0
                y: 0
            }

            // Inner rectangle
            PathMove {
                x: shp.innerRectX + shp.cornerRadius
                y: shp.innerRectY
            }
            PathLine {
                x: shp.innerRectX + shp.innerRectWidth - shp.cornerRadius
                y: shp.innerRectY
            }
            PathArc {
                direction: PathArc.Clockwise
                radiusX: shp.cornerRadius
                radiusY: shp.cornerRadius
                useLargeArc: false
                x: shp.innerRectX + shp.innerRectWidth
                y: shp.innerRectY + shp.cornerRadius
            }
            PathLine {
                x: shp.innerRectX + shp.innerRectWidth
                y: shp.innerRectY + shp.innerRectHeight - shp.cornerRadius
            }
            PathArc {
                direction: PathArc.Clockwise
                radiusX: shp.cornerRadius
                radiusY: shp.cornerRadius
                useLargeArc: false
                x: shp.innerRectX + shp.innerRectWidth - shp.cornerRadius
                y: shp.innerRectY + shp.innerRectHeight
            }
            PathLine {
                x: shp.innerRectX + shp.cornerRadius
                y: shp.innerRectY + shp.innerRectHeight
            }
            PathArc {
                direction: PathArc.Clockwise
                radiusX: shp.cornerRadius
                radiusY: shp.cornerRadius
                useLargeArc: false
                x: shp.innerRectX
                y: shp.innerRectY + shp.innerRectHeight - shp.cornerRadius
            }
            PathLine {
                x: shp.innerRectX
                y: shp.innerRectY + shp.cornerRadius
            }
            PathArc {
                direction: PathArc.Clockwise
                radiusX: shp.cornerRadius
                radiusY: shp.cornerRadius
                useLargeArc: false
                x: shp.innerRectX + shp.cornerRadius
                y: shp.innerRectY
            }
        }
        ParallelAnimation {
            id: highlighterAnimation

            property int animDuration: 900

            running: false

            NumberAnimation {
                id: anim1

                duration: highlighterAnimation.animDuration
                easing.type: Easing.InOutQuad
                from: shp.innerRectX  //lastInnerRectX
                property: "innerRectX"
                target: shp
                to: data[currentIndex].innerRectX //720 //shp.innerRectWidth
            }
            NumberAnimation {
                id: anim2

                duration: highlighterAnimation.animDuration
                easing.type: Easing.InOutQuad
                from: shp.innerRectY//lastInnerRectY
                property: "innerRectY"
                target: shp
                to: data[currentIndex].innerRectY///90 //shp.innerRectHeight
            }
            NumberAnimation {
                id: anim3

                duration: highlighterAnimation.animDuration
                easing.type: Easing.InOutQuad
                from: shp.innerRectWidth //lastInnerRectWidth
                property: "innerRectWidth"
                target: shp
                to: data[currentIndex].innerRectWidth //720 //shp.innerRectWidth
            }
            NumberAnimation {
                id: anim4

                duration: highlighterAnimation.animDuration
                easing.type: Easing.InOutQuad
                from: shp.innerRectHeight //lastInnerRectHeight
                property: "innerRectHeight"
                target: shp
                to: data[currentIndex].innerRectHeight///90 //shp.innerRectHeight
            }
        }
    }
    ColumnLayout {
        anchors.fill: parent

        Rectangle {
            Layout.alignment: Qt.AlignLeft
            color: "#90000000"
            height: 160//headContents.width * 1.1 //+  100//stepperPopup.height * 0.37//headContents.height * 1.1 //90

            radius: 17
            width: headContents.width //* 1.1//stepperPopup.width * 0.65 // headContents.width * 1.1 // 340

            ColumnLayout {
                id: headContents

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                spacing: 7
                //                anchors.fill: parent
                width: stepperPopup.width * 0.65

                RowLayout {
                    Layout.alignment: {
                        Qt.AlignTop;
                        Qt.AlignHCenter;
                    }
                    Layout.topMargin: headContents.height * 0.06
                    spacing: 15

                    Repeater {
                        id: dotsRepeater

                        model: dataListLength

                        delegate: Item {
                            height: 17
                            width: 17

                            Rectangle {
                                id: dot

                                anchors.centerIn: parent
                                color: index === currentIndex ? "#D3D3D3" : "gray"
                                height: width
                                radius: width / 2
                                width: index === currentIndex ? 20 : 14
                            }
                        }
                    }
                }
                Item {
                    Layout.fillHeight: true
                }
                Label {
                    id: txt1

                    Layout.alignment: {
                        Qt.AlignVCenter;
                        Qt.AlignHCenter;
                    }
                    color: "white"
                    font.pixelSize: 23
                    //                    Layout.fillHeight: false
                    //                    Layout.alignment: Qt.AlignVCenter
                    //                    text: data[currentIndex].text
                    horizontalAlignment: Text.AlignHCenter
                    style: Text.Outline
                    styleColor: "black"
                    verticalAlignment: Text.AlignVCenter
                }
                Item {
                    Layout.fillHeight: true
                }

                //                Video {
                //                    id: video1
                //                    Layout.alignment: {
                //                        //                        Qt.AlignCenter
                //                        Qt.AlignVCenter
                //                        Qt.AlignHCenter
                //                    }
                //                    Layout.preferredWidth: parent.width
                //                    Layout.preferredHeight: 180
                //                    //                                            Layout.fillHeight: true

                //                    //                                            width: backRec.width * 0.9
                //                    //                                            height: backRec.height * 0.9
                //                    //                                            anchors.centerIn: parent
                //                    source: "https://momoslauncher.web.app/launcher_demo2.mp4"
                //                    loops: MediaPlayer.Infinite
                //                    fillMode: VideoOutput.PreserveAspectFit
                //                    Component.onCompleted: video1.play()
                //                }
                //                                        BusyIndicator {
                //                                            id: busyIndicator
                //                                            anchors.centerIn: parent
                //                                            running: video1.bufferProgress < 1
                //                                        }

                //                Item {
                //                    Layout.fillHeight: true
                //                }
            }
            RowLayout {
                id: stepperButtons

                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                //                Layout.alignment: {
                //                    Qt.AlignBottom
                //                    Qt.AlignHCenter
                //                }
                //                Layout.bottomMargin: headContents.height * 0.01 //headContents.height * 0.01
                spacing: 10

                MomosButton {
                    id: prevButton

                    enabled: currentIndex > 0
                    text: "Previous"

                    Keys.onPressed: function (event) {
                        if (event.key === Qt.Key_Back || event.key === TeleCommande.back) {
                            //                        print("back from prevButton")
                            event.accepted = true;
                            stepperPopup.close();
                        } else if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return) {
                            currentIndex -= 1;
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Right) {
                            closeButton.forceActiveFocus();
                            event.accepted = true;
                        }
                    }
                    onClicked: currentIndex -= 1
                    onEnabledChanged: {
                        if (!enabled) {
                            nextButton.forceActiveFocus();
                        }
                    }
                }
                MomosButton {
                    id: closeButton

                    property bool okPressed: false

                    text: "Close"

                    Keys.onPressed: function (event) {
                        if (event.key === Qt.Key_Back || event.key === TeleCommande.back) {
                            //                        print("back from closeButton")
                            event.accepted = true;
                            stepperPopup.close();
                        } else if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return) {
                            okPressed = true;
                        } else if (event.key === Qt.Key_Right && nextButton.enabled) {
                            nextButton.forceActiveFocus();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Left && prevButton.enabled) {
                            prevButton.forceActiveFocus();
                            event.accepted = true;
                        }
                    }
                    Keys.onReleased: function (event) {
                        if ((event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return) && okPressed) {
                            okPressed = false;
                            event.accepted = true;
                            stepperPopup.close();
                        }
                    }
                }
                MomosButton {
                    id: nextButton

                    enabled: currentIndex < pages.length - 2
                    focus: true
                    text: "Next"

                    Keys.onPressed: function (event) {
                        if (event.key === Qt.Key_Back || event.key === TeleCommande.back) {
                            //                        print("back from nextButton")
                            event.accepted = true;
                            stepperPopup.close();
                        } else if (event.key === TeleCommande.ok || event.key === TeleCommande.ok_bluetooth || event.key === Qt.Key_Space || event.key === Qt.Key_Return) {
                            event.accepted = true;
                            currentIndex += 1;
                            //                        highlighterAnimation.start()
                        } else if (event.key === Qt.Key_Left) {
                            closeButton.forceActiveFocus();
                            event.accepted = true;
                        }
                    }
                    onClicked: currentIndex += 1
                    onEnabledChanged: {
                        if (!enabled) {
                            closeButton.forceActiveFocus();
                        }
                    }
                }
            }
        }
        Item {
            Layout.fillHeight: true
            Layout.fillWidth: true

            NumberAnimation {
                id: scaleInAnim

                duration: 250
                easing.type: Easing.InOutQuad
                from: 0.7
                property: "scale"
                target: pageLoader
                to: 1
            }
            NumberAnimation {
                id: fadeInAnim

                duration: 250
                easing.type: Easing.InOutQuad
                from: 0
                property: "opacity"
                target: pageLoader
                to: 1
            }
            Loader {
                id: pageLoader

                active: false
                anchors.fill: parent
                sourceComponent: pages[currentIndex]

                onLoaded: {
                    scaleInAnim.start();
                    fadeInAnim.start();
                }
            }
        }
    }
}
