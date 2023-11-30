import QtQuick
import QtQuick.Controls.Material
import QtQuick.Effects

Item {
    id: launcherRoot

    property alias addingListDrawer: addingListDrawer
    property int drawerHeight

    Component.onCompleted: {
        list.model = launcherDataModel.appsModel;
        list.currentIndex = 0;
    }

    LauncherDataModel {
        id: launcherDataModel

    }
    AddingListDrawer {
        id: addingListDrawer

        height: launcherRoot.drawerHeight
    }
    ListView {
        id: list

        property bool firstImageLoadedEmitted: false
        property bool returnPressed: false

        anchors.bottom: parent.bottom
        anchors.left: parent.left
        focus: true
        height: parent.height * 0.2
        highlightMoveDuration: 50
        //        model: launcherDataModel.appsModel
        //        opacity: addingList.activeFocus ? 0.3 : 1
        orientation: ListView.Horizontal
        spacing: 15
        width: parent.width

        delegate: Column {
            id: appDeleg

            //            property bool isSlectedForMoving: false
            property bool isAnimating: false // ListView.isCurrentItem && isSlectedForMoving

            property bool isCurrent: ListView.isCurrentItem

            function showMenu() {
                dropDownMenu.popup(0, appBanner.height * -1.7);
            }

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
                height: list.height * 0.65
                radius: 7
                width: height * 1.7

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
                    font.pixelSize: packageName === "plus" ? 60 : 10
                    font.weight: Font.Bold
                    text: packageName === "plus" ? "+" : ""
                    wrapMode: Text.Wrap
                }
                Image {
                    id: appImg

                    anchors.fill: parent
                    source: packageName === "plus" ? "" : "image://icon/" + packageName

                    Component.onCompleted: {
                        if ((status === Image.Ready || status === Image.Null) && index === 0 && !list.firstImageLoadedEmitted) {
                            __platform.stopFullStartuptrace();
                            list.firstImageLoadedEmitted = true;
                        }
                    }
                }
                MultiEffect {
                    anchors.fill: appImg
                    brightness: 0.7
                    colorization: 0.7
                    //                    saturation: 0.4
                    //                    blurEnabled: true
                    //                    blurMax: 64
                    //                    blur: 1.0
                    colorizationColor: "#ffffff"
                    //                    //appBanner
                    maskEnabled: true
                    maskSpreadAtMin: 0.2
                    maskThresholdMin: 255
                    //                    visible: true
                    source: appImg

                    maskSource: Rectangle {
                        color: "black"
                        height: appImg.height * 0.9
                        radius: 15
                        //                        anchors.fill: appImg
                        width: appImg.width * 0.9
                    }
                }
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
                text: applicationName
                visible: isCurrent && list.activeFocus ? true : false
                width: appBanner.width
            }
        }

        Keys.onPressed: function (event) {
            window.resetInactivity();
            switch (event.key) {
            case Qt.Key_Enter:
            case Qt.Key_Return:
                if (!deleteButton.focus) {
                    if (launcherDataModel.appsModel.get(currentIndex).packageName !== "plus") {
                        timer.start();
                        returnPressed = true;
                        event.accepted = true;
                    }
                } else if (!timer.released) {
                    event.accepted = false;
                }
                break;
            case Qt.Key_Menu:
            case Qt.Key_Back:
                event.accepted = true;
                break;
            }
        }
        Keys.onReleased: function (event) {
            if (timer.released) {
                timer.released = false;
                event.accepted = false;
            } else {
                if (Qt.platform.os === "android") {
                    switch (event.key) {
                    case 16777221:
                        timer.stop();
                        if (launcherDataModel.appsModel.get(currentIndex).packageName === "plus") {
                            let globalX = (list.currentItem.x - list.currentItem.mapFromGlobal(list.currentItem.x, 0).x) - 60;
                            launcherDataModel.fetchApplicationList();
                            addingListDrawer.open();
                        } else {
                            __platform.launchApplication(launcherDataModel.appsModel.get(currentIndex).packageName);
                        }
                        event.accepted = true;
                        break;
                    }
                } else {
                    switch (event.key) {
                    case 16777220:
                        //16777221 || 16777220 || 32:
                        timer.stop();
                        if (launcherDataModel.appsModel.get(currentIndex).packageName === "plus") {
                            let globalX = (list.currentItem.x - list.currentItem.mapFromGlobal(list.currentItem.x, 0).x) - 60;
                            launcherDataModel.allAppsModel = launcherDataModel.fakeAllApps;
                            addingListDrawer.open();
                        } else {
                            __platform.launchApplication(launcherDataModel.appsModel.get(currentIndex).packageName);
                        }
                        event.accepted = true;
                        break;
                    }
                }
            }
        }

        Timer {
            id: timer

            property bool released: false

            interval: 600
            repeat: false
            running: false

            onTriggered: {
                list.currentItem.showMenu();
                released = true;
            }
        }
        Timer {
            id: delayFocus

            interval: 500
            repeat: false
            running: false

            onTriggered: list.forceActiveFocus()
        }
    }
    MouseArea {
        id: deleteButton

        property bool firstRelease: true

        focus: false
        height: list.currentItem != null ? list.currentItem.height : 0
        visible: focus
        width: list.currentItem != null ? list.currentItem.width : 0
        x: list.currentItem != null ? list.currentItem.x : 0
        y: list.currentItem != null ? list.currentItem.y + list.height * 3.8 : 0

        Keys.onBackPressed: {
            focus = false;
            list.forceActiveFocus();
        }
        Keys.onLeftPressed: {
            if (list.currentIndex > 0) {
                let new_pos = list.currentIndex - 1;
                launcherDataModel.array_move(launcherDataModel.appsModel, list.currentIndex, new_pos);
                list.model = launcherDataModel.appsModel;
                list.currentIndex = new_pos;
                launcherDataModel.save();
                list.currentItem.isAnimating = true;
            }
        }
        Keys.onReleased: function (event) {
            if (event.key === 16777221 & firstRelease === false) {
                focus = false;
                list.forceActiveFocus();
            }
            firstRelease = false;
        }
        Keys.onRightPressed: {
            if (list.currentIndex < launcherDataModel.appsModel.count - 2) {
                let new_pos = list.currentIndex + 1;
                launcherDataModel.array_move(launcherDataModel.appsModel, list.currentIndex, new_pos);
                list.model = launcherDataModel.appsModel;
                list.currentIndex = new_pos;
                launcherDataModel.save();
                list.currentItem.isAnimating = true;
            }
        }
        onFocusChanged: {
            if (focus) {
                list.currentItem.isAnimating = true;
            } else {
                list.currentItem.isAnimating = false;
            }
            firstRelease = true;
        }
    }
}
