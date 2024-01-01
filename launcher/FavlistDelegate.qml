pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Material

// import QtQuick.Effects

Rectangle {
    id: appDeleg

    required property string applicationName
    required property int index

    //            property bool isSlectedForMoving: false
    property bool isAnimating: false // ListView.isCurrentItem && isSlectedForMoving
    property bool isCurrent: ListView.isCurrentItem
    required property string packageName

    function showMenu() {
        dropDownMenu.popup(0, appBanner.height * -1.7);
    }

    color: "transparent"

    Column {
        anchors.fill: parent
        spacing: appBanner.height * 0.15

        states: State {
            name: "active"
            when: appDeleg.activeFocus

            PropertyChanges {
                appBanner.scale: 1.25
                appTxt.font.pixelSize: appDeleg.width / 5.5
            }
        }
        transitions: Transition {
            NumberAnimation {
                duration: 100
                properties: "scale"
            }
            NumberAnimation {
                duration: 100
                properties: "font.pixelSize"
            }
        }

        LauncherAppMenu {
            id: dropDownMenu

            property bool selected: false

            bottomPadding: 2
            currentIndex: 2
            topPadding: 2
            width: 140
        }
        Rectangle {
            id: appBanner

            property int shakeIntensity: 4

            anchors.horizontalCenter: parent.horizontalCenter
            color: "dimgray"
            height: appDeleg.height
            radius: 7
            width: appDeleg.width

            ParallelAnimation {
                id: vibrationAnimation

                loops: Animation.Infinite
                running: appDeleg.isAnimating

                onRunningChanged: {
                    if (running) {
                        appBanner.scale = 1.2;
                    } else {
                        appBanner.scale = 1.0;
                        appBanner.rotation = 0;
                    }
                }

                SequentialAnimation {
                    NumberAnimation {
                        duration: 60
                        easing.type: Easing.InOutSine
                        from: appBanner.y
                        property: "y"
                        target: appBanner
                        to: appBanner.y - 5
                    }
                    NumberAnimation {
                        duration: 120
                        easing.type: Easing.InOutSine
                        from: appBanner.y - 5
                        property: "y"
                        target: appBanner
                        to: appBanner.y + 5
                    }
                    NumberAnimation {
                        duration: 60
                        easing.type: Easing.InOutSine
                        from: appBanner.y + 5
                        property: "y"
                        target: appBanner
                        to: appBanner.y
                    }
                }

                // Small rotations
                SequentialAnimation {
                    id: smallRotations

                    onStopped: appBanner.rotation = 0

                    NumberAnimation {
                        duration: 30
                        easing.type: Easing.InOutSine
                        from: 0
                        property: "rotation"
                        target: appBanner
                        to: -4
                    }
                    NumberAnimation {
                        duration: 60
                        easing.type: Easing.InOutSine
                        from: -4
                        property: "rotation"
                        target: appBanner
                        to: 4
                    }
                    NumberAnimation {
                        duration: 30
                        easing.type: Easing.InOutSine
                        from: 4
                        property: "rotation"
                        target: appBanner
                        to: 0
                    }
                }
            }
            Text {
                anchors.centerIn: parent
                anchors.verticalCenterOffset: -3
                color: "ghostwhite"
                font.pixelSize: appDeleg.packageName === "plus" ? 60 : 10
                font.weight: Font.Bold
                text: appDeleg.packageName === "plus" ? "+" : ""
                wrapMode: Text.Wrap
            }
            Image {
                id: appImg

                anchors.fill: parent
                asynchronous: true
                source: appDeleg.packageName === "plus" ? "" : "image://icon/" + appDeleg.packageName

                Component.onCompleted: {
                    if ((appImg.status === Image.Ready || appImg.status === Image.Null) && appDeleg.index === 0 && !list.firstImageLoadedEmitted) {
                        list.firstImageLoadedEmitted = true;
                    }
                }
            }
            // MultiEffect {
            //     anchors.fill: appImg
            //     brightness: 0.7
            //     colorization: 0.7
            //     //                    saturation: 0.4
            //     //                    blurEnabled: true
            //     //                    blurMax: 64
            //     //                    blur: 1.0
            //     colorizationColor: "#ffffff"
            //     //                    //appBanner
            //     maskEnabled: true
            //     maskSpreadAtMin: 0.2
            //     maskThresholdMin: 255
            //     //                    visible: true
            //     source: appImg

            //     maskSource: Rectangle {
            //         color: "black"
            //         height: appImg.height * 0.9
            //         radius: 15
            //         //                        anchors.fill: appImg
            //         width: appImg.width * 0.9
            //     }
            // }
        }
        Text {
            id: appTxt

            anchors.horizontalCenter: parent.horizontalCenter
            color: "white"
            font.bold: true
            font.pixelSize: width / 8
            horizontalAlignment: Text.AlignHCenter
            style: Text.Outline
            styleColor: "black"
            text: appDeleg.applicationName
            visible: appDeleg.isCurrent && list.activeFocus ? true : false
            width: appBanner.width
        }
    }
}
