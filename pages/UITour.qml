import QtQuick
import QtQuick.Controls.Material
import QtQuick.Window
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import QtMultimedia
import launcher

Popup {
    id: stepperPopup
    property alias pages: pageLoader.data
    property list<Item> data  //: []
    property int dataListLength: data.length

    property int currentIndex: 0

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
    modal: false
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

    background: Rectangle {
        id: rec
        opacity: 0
    }

    Shape {
        id: shp
        width: stepperPopup.width
        height: stepperPopup.height
        anchors.centerIn: parent

        property int innerRectWidth: 0 // Variable to control inner rectangle width
        property int innerRectHeight: 0 // Variable to control inner rectangle height
        property int innerRectX: stepperPopup.width / 2  // Variable to control inner rectangle x position
        property int innerRectY: stepperPopup.height / 2  // Variable to control inner rectangle y position
        property int cornerRadius: 5 // Variable to control corner radius

        ShapePath {
            id: combinedRectangle
            strokeColor: "transparent"
            fillColor: "#BC000000" //"#CC000000"
            strokeWidth: 0
            fillRule: ShapePath.OddEvenFill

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
                x: shp.innerRectX + shp.innerRectWidth
                y: shp.innerRectY + shp.cornerRadius
                radiusX: shp.cornerRadius
                radiusY: shp.cornerRadius
                useLargeArc: false
                direction: PathArc.Clockwise
            }
            PathLine {
                x: shp.innerRectX + shp.innerRectWidth
                y: shp.innerRectY + shp.innerRectHeight - shp.cornerRadius
            }
            PathArc {
                x: shp.innerRectX + shp.innerRectWidth - shp.cornerRadius
                y: shp.innerRectY + shp.innerRectHeight
                radiusX: shp.cornerRadius
                radiusY: shp.cornerRadius
                useLargeArc: false
                direction: PathArc.Clockwise
            }
            PathLine {
                x: shp.innerRectX + shp.cornerRadius
                y: shp.innerRectY + shp.innerRectHeight
            }
            PathArc {
                x: shp.innerRectX
                y: shp.innerRectY + shp.innerRectHeight - shp.cornerRadius
                radiusX: shp.cornerRadius
                radiusY: shp.cornerRadius
                useLargeArc: false
                direction: PathArc.Clockwise
            }
            PathLine {
                x: shp.innerRectX
                y: shp.innerRectY + shp.cornerRadius
            }
            PathArc {
                x: shp.innerRectX + shp.cornerRadius
                y: shp.innerRectY
                radiusX: shp.cornerRadius
                radiusY: shp.cornerRadius
                useLargeArc: false
                direction: PathArc.Clockwise
            }
        }
        ParallelAnimation {
            id: highlighterAnimation
            running: false
            property int animDuration: 900

            NumberAnimation {
                id: anim1
                target: shp
                property: "innerRectX"
                from: shp.innerRectX  //lastInnerRectX
                to: data[currentIndex].innerRectX //720 //shp.innerRectWidth
                duration: highlighterAnimation.animDuration
                easing.type: Easing.InOutQuad
            }
            NumberAnimation {
                id: anim2
                target: shp
                property: "innerRectY"
                from: shp.innerRectY//lastInnerRectY
                to: data[currentIndex].innerRectY///90 //shp.innerRectHeight
                duration: highlighterAnimation.animDuration
                easing.type: Easing.InOutQuad
            }
            NumberAnimation {
                id: anim3
                target: shp
                property: "innerRectWidth"
                from: shp.innerRectWidth //lastInnerRectWidth
                to: data[currentIndex].innerRectWidth //720 //shp.innerRectWidth
                duration: highlighterAnimation.animDuration
                easing.type: Easing.InOutQuad
            }
            NumberAnimation {
                id: anim4
                target: shp
                property: "innerRectHeight"
                from: shp.innerRectHeight //lastInnerRectHeight
                to: data[currentIndex].innerRectHeight///90 //shp.innerRectHeight
                duration: highlighterAnimation.animDuration
                easing.type: Easing.InOutQuad
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        Rectangle {
            Layout.alignment: Qt.AlignLeft
            color: "#90000000"
            radius: 17
            width: headContents.width //* 1.1//stepperPopup.width * 0.65 // headContents.width * 1.1 // 340
            height: 160//headContents.width * 1.1 //+  100//stepperPopup.height * 0.37//headContents.height * 1.1 //90

            ColumnLayout {
                id: headContents
                anchors.top: parent.top
                anchors.horizontalCenter: parent.horizontalCenter
                //                anchors.fill: parent
                width: stepperPopup.width * 0.65
                spacing: 7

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
                            width: 17
                            height: 17
                            Rectangle {
                                id: dot
                                anchors.centerIn: parent
                                width: index === currentIndex ? 20 : 14
                                height: width
                                radius: width / 2
                                color: index === currentIndex ? "#D3D3D3" : "gray"
                            }
                        }
                    }
                }
                Item {
                    Layout.fillHeight: true
                }
                Label {
                    id: txt1
                    //                    Layout.fillHeight: false
                    //                    Layout.alignment: Qt.AlignVCenter
                    //                    text: data[currentIndex].text
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    Layout.alignment: {
                        Qt.AlignVCenter;
                        Qt.AlignHCenter;
                    }
                    color: "white"
                    style: Text.Outline
                    styleColor: "black"
                    font.pixelSize: 23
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
                    text: "Previous"
                    enabled: currentIndex > 0
                    onClicked: currentIndex -= 1

                    Keys.onPressed: function (event) {
                        if (event.key === Qt.Key_Back || event.key === TeleCommande.back) {
                            //                        print("back from prevButton")
                            event.accepted = true;
                            stepperPopup.close();
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Space || event.key === TeleCommande.ok) {
                            currentIndex -= 1;
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Right) {
                            closeButton.forceActiveFocus();
                            event.accepted = true;
                        }
                    }
                    onEnabledChanged: {
                        if (!enabled) {
                            nextButton.forceActiveFocus();
                        }
                    }
                }

                MomosButton {
                    id: closeButton
                    text: "Close"
                    property bool okPressed: false
                    Keys.onReleased: function (event) {
                        if (event.key === TeleCommande.ok && okPressed) {
                            okPressed = false;
                            event.accepted = true;
                            stepperPopup.close();
                        }
                    }
                    Keys.onPressed: function (event) {
                        if (event.key === Qt.Key_Back || event.key === TeleCommande.back) {
                            //                        print("back from closeButton")
                            event.accepted = true;
                            stepperPopup.close();
                        } else if (event.key === TeleCommande.ok) {
                            okPressed = true;
                        } else if (event.key === Qt.Key_Right && nextButton.enabled) {
                            nextButton.forceActiveFocus();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Left && prevButton.enabled) {
                            prevButton.forceActiveFocus();
                            event.accepted = true;
                        }
                    }
                }

                MomosButton {
                    id: nextButton
                    text: "Next"
                    enabled: currentIndex < pages.length - 2
                    onClicked: currentIndex += 1
                    focus: true
                    Keys.onPressed: function (event) {
                        if (event.key === Qt.Key_Back || event.key === TeleCommande.back) {
                            //                        print("back from nextButton")
                            event.accepted = true;
                            stepperPopup.close();
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Space || event.key === TeleCommande.ok) {
                            event.accepted = true;
                            currentIndex += 1;
                            //                        highlighterAnimation.start()
                        } else if (event.key === Qt.Key_Left) {
                            closeButton.forceActiveFocus();
                            event.accepted = true;
                        }
                    }
                    onEnabledChanged: {
                        if (!enabled) {
                            closeButton.forceActiveFocus();
                        }
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            NumberAnimation {
                id: scaleInAnim
                target: pageLoader
                property: "scale"
                from: 0.7
                to: 1
                duration: 250
                easing.type: Easing.InOutQuad
            }
            NumberAnimation {
                id: fadeInAnim
                target: pageLoader
                property: "opacity"
                from: 0
                to: 1
                duration: 250
                easing.type: Easing.InOutQuad
            }

            Loader {
                id: pageLoader
                anchors.fill: parent
                active: false
                sourceComponent: pages[currentIndex]
                onLoaded: {
                    scaleInAnim.start();
                    fadeInAnim.start();
                }
            }
        }
    }
}
