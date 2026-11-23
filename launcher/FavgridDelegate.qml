pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Material

// import QtQuick.Effects

Item {
    id: appDeleg

    required property string applicationName
    required property int index

    //            property bool isSlectedForMoving: false
    property bool isAnimating: false // ListView.isCurrentItem && isSlectedForMoving
    property bool isCurrent: ListView.isCurrentItem
    required property string packageName

    // Accessibility (2026-10-10, testing system v2 P1): this item is already exposed in the
    // UI tree, but with an EMPTY content-desc, so nothing could tell one icon from another
    // by name — only by pixel position. Names and roles ONLY: no focus, no key handling,
    // no actions, so nothing here can change how the remote drives the app.
    Accessible.role: Accessible.ListItem
    Accessible.name: packageName === "plus" ? "Add app"
                     : isLiveTile && tileState === "offline" ? qsTr("%1, offline").arg(applicationName)
                     : isLiveTile ? qsTr("%1, live now").arg(applicationName)
                     : applicationName

    readonly property var entry: launcherDataModel.appsModel.get(appDeleg.index)
    readonly property bool isChannel: entry && (entry.kind === "live" || entry.kind === "channel")
    readonly property bool isLiveTile: entry && entry.kind === "live"
    readonly property string tileState: entry && entry.state ? entry.state : "live"

    function showMenu() {
        dropDownMenu.popup(0, appBanner.height * -1.7);
    // timy.start();
    }

    height: grid.cellHeight //* 0.8
    width: grid.cellWidth //* 0.8

    MouseArea {
        anchors.fill: parent
        enabled: launcherRoot.enableTouchSupport

        onPressed: {
            launcherRoot.buttonPressed();
            if (!moveHandler.focus) {
                if (launcherDataModel.appsModel.get(index).packageName !== "plus") {
                    grid.currentIndex = index;
                    appMenutimer.start();
                    grid.returnPressed = true;
                }
            } else if (!appMenutimer.released)
            // print("event.accepted = false");
            {
            }
        }
        onReleased: {
            if (appMenutimer.released) {
                appMenutimer.released = false;
            } else {
                // if (Qt.platform.os === "android") {
                appMenutimer.stop();
                if (launcherRoot.launchSuppressed())
                    return; // the release belongs to the popup that just closed
                if (launcherDataModel.appsModel.get(index).packageName === "plus") {
                    if (launcherRoot.lockAddition === false) {
                        launcherDataModel.fetchApplicationList();
                        addingListDrawer.open();
                    }
                } else if (appDeleg.isChannel) {
                    LiveTiles.press(index, launcherDataModel.appsModel);
                } else {
                    __platform.launchApplication(launcherDataModel.appsModel.get(index).packageName);
                }
            }
        }
    }

    //     Keys.onPressed: function (event) {
    //         launcherRoot.buttonPressed();
    //         //            window.resetInactivity();
    //         switch (event.key) {
    //         case Qt.Key_Enter:
    //         case Qt.Key_Return:
    //             if (!moveHandler.focus) {
    //                 if (launcherDataModel.appsModel.get(currentIndex).packageName !== "plus") {
    //                     timer.start();
    //                     returnPressed = true;
    //                     event.accepted = true;
    //                 }
    //             } else if (!timer.released) {
    //                 event.accepted = false;
    //             }
    //             break;
    //         case Qt.Key_Menu:
    //         case Qt.Key_Back:
    //             event.accepted = true;
    //             break;
    //         }
    //     }
    //     Keys.onReleased: function (event) {
    //         if (timer.released) {
    //             timer.released = false;
    //             event.accepted = false;
    //         } else {
    //             switch (event.key) {
    //             case 16777220: //Enter key
    //             case 32: // Space
    //             case 16777221 //Ok button
    //             :
    //                 timer.stop();
    //                 if (launcherDataModel.appsModel.get(currentIndex).packageName === "plus") {
    //                     launcherDataModel.fetchApplicationList();
    //                     addingListDrawer.open();
    //                 } else {
    //                     __platform.launchApplication(launcherDataModel.appsModel.get(currentIndex).packageName);
    //                 }
    //                 event.accepted = true;
    //                 break;
    //             }
    //         }
    //     }

    Timer {
        id: timy

        interval: 450 // 1 millisecond delay
        running: false

        onTriggered: {
            dropDownMenu.moveMenuItem.forceActiveFocus();
        }
    }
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
            showRefresh: appDeleg.isLiveTile
            topPadding: 2
            width: 140

            onRefreshRequested: LiveTiles.refresh(appDeleg.index, launcherDataModel.appsModel, false)
        }
        Rectangle {
            id: appBanner

            property int shakeIntensity: 4

            anchors.horizontalCenter: parent.horizontalCenter
            // color: "dimgray"
            color: appDeleg.packageName === "plus" ? "dimgray" : "transparent"
            height: appDeleg.height * 0.6
            radius: 7
            visible: !(launcherRoot.lockAddition && appDeleg.packageName === "plus")
            width: appDeleg.width * 0.6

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
                font.pixelSize: appDeleg.packageName === "plus" ? 50 : 10
                font.weight: Font.Bold
                text: appDeleg.packageName === "plus" ? "+" : ""
                visible: !(launcherRoot.lockAddition && appDeleg.packageName === "plus")
                wrapMode: Text.Wrap
            }
            Image {
                id: appImg

                anchors.fill: parent
                asynchronous: true
                source: appDeleg.packageName === "plus" ? ""
                        : appDeleg.isChannel ? (appDeleg.entry.avatarUrl || "")
                        : "image://icon/" + appDeleg.packageName
                visible: !(launcherRoot.lockAddition && appDeleg.packageName === "plus")

                Component.onCompleted: {
                    if ((appImg.status === Image.Ready || appImg.status === Image.Null) && appDeleg.index === 0 && !grid.firstImageLoadedEmitted) {
                        grid.firstImageLoadedEmitted = true;
                    }
                }
            }
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.margins: 3
                color: appDeleg.tileState === "offline" ? "#5a5f63" : "#d31f2b"
                height: 14
                radius: 3
                visible: appDeleg.isLiveTile
                width: gridStateLabel.width + 8

                Text {
                    id: gridStateLabel

                    anchors.centerIn: parent
                    color: "white"
                    font.bold: true
                    font.pixelSize: 9
                    text: appDeleg.tileState === "offline" ? qsTr("OFFLINE") : qsTr("LIVE")
                }
            }
        }
        Text {
            id: appTxt

            anchors.horizontalCenter: parent.horizontalCenter
            color: "white"
            font.bold: true
            font.pixelSize: width / 3.5
            horizontalAlignment: Text.AlignHCenter
            style: Text.Outline
            styleColor: "black"
            text: appDeleg.applicationName
            // visible: true //appDeleg.isCurrent && grid.activeFocus ? true : false
            visible: !(launcherRoot.lockAddition && appDeleg.packageName === "plus")
            width: appBanner.width
        }
    }
}
