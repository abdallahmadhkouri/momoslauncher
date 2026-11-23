pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Material

// import QtQuick.Effects

Item {
    id: appDeleg

    required property string applicationName
    property alias dropDownMenu: dropDownMenu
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
    Accessible.name: packageName === "plus" ? "Add app" : applicationName

    // A channel tile is an entry in the same model as the apps; `kind` is what tells
    // them apart. Read through the model rather than a declared role so that app
    // entries (which have no `kind`) stay valid.
    readonly property var entry: launcherDataModel.appsModel.get(appDeleg.index)
    readonly property bool isChannel: entry && (entry.kind === "live" || entry.kind === "channel")
    readonly property string tileState: entry && entry.state ? entry.state : "live"

    function showMenu() {
        dropDownMenu.popup(0, appBanner.height * -1.7);
        timy.start();
    }

    Keys.onPressed: function (event) {
        launcherRoot.buttonPressed();
        switch (event.key) {
        case 16777221:
        case 33554431:
        case Qt.Key_Enter:
        case Qt.Key_Return:            
            if (!moveHandler.focus) {
                if (launcherDataModel.appsModel.get(currentIndex).packageName !== "plus") {
                    appMenutimer.start();
                    returnPressed = true;
                    event.accepted = true;
                }
            } else if (!appMenutimer.released) {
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
        if (appMenutimer.released) {
            appMenutimer.released = false;
            event.accepted = false;
        } else {
            switch (event.key) {
            case 16777220: //Enter key
            case 32: // Space
            case 16777221: //Ok button
            case 33554431: //Ok bluetooth
                if (launcherRoot.launchSuppressed()) {
                    event.accepted = true;
                    break;
                }
                appMenutimer.stop();
                if (launcherDataModel.appsModel.get(currentIndex).packageName === "plus") {
                    launcherDataModel.fetchApplicationList();
                    addingListDrawer.open();
                } else {
                    if (appDeleg.isChannel) {
                        LiveTiles.press(currentIndex, launcherDataModel.appsModel);
                    } else {
                        __platform.launchApplication(launcherDataModel.appsModel.get(currentIndex).packageName); //Launch the app !
                    }
                }
                event.accepted = true;
                break;
            }
        }
    }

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
            showRefresh: appDeleg.isChannel && appDeleg.entry.kind === "live"
            topPadding: 2
            width: 140

            onRefreshRequested: LiveTiles.refresh(appDeleg.index, launcherDataModel.appsModel, false)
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
                source: appDeleg.packageName === "plus" ? ""
                        : appDeleg.isChannel ? (appDeleg.entry.avatarUrl || "")
                        : "image://icon/" + appDeleg.packageName

                Component.onCompleted: {
                    if ((appImg.status === Image.Ready || appImg.status === Image.Null) && appDeleg.index === 0 && !list.firstImageLoadedEmitted) {
                        list.firstImageLoadedEmitted = true;
                    }
                }
            }
            // LIVE / OFFLINE pill: a channel tile must read as television, not as an app.
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.margins: 4
                color: appDeleg.tileState === "offline" ? "#5a5f63" : "#d31f2b"
                height: 16
                radius: 4
                // A channel shortcut is not a live stream: no pill. Only kind === "live"
                // is showing something now.
                visible: appDeleg.isChannel && appDeleg.entry.kind === "live"
                width: stateLabel.width + 10

                Text {
                    id: stateLabel

                    anchors.centerIn: parent
                    color: "white"
                    font.bold: true
                    font.pixelSize: 10
                    text: appDeleg.tileState === "offline" ? qsTr("OFFLINE") : qsTr("LIVE")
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
            text: appDeleg.applicationName
            visible: appDeleg.isCurrent && list.activeFocus ? true : false
            width: appBanner.width
        }
    }
}
