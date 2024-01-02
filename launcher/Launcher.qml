pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Effects

Item {
    id: launcherRoot

    property alias addingListDrawer: addingListDrawer
    property int drawerHeight
    property bool enableTouchSupport: false

    signal buttonPressed

    Component.onCompleted: {
        list.model = launcherDataModel.appsModel;
        list.currentIndex = 0;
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
    LauncherDataModel {
        id: launcherDataModel

    }
    AddingListDrawer {
        id: addingListDrawer

        enableTouchSupport: launcherRoot.enableTouchSupport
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
        // model: launcherDataModel.appsModel
        //        opacity: addingList.activeFocus ? 0.3 : 1
        orientation: ListView.Horizontal
        spacing: 15
        width: parent.width

        add: Transition {
            NumberAnimation {
                duration: 200
                easing.type: Easing.InBounce
                from: 0
                properties: "scale"
                to: 1.0
            }
            NumberAnimation {
                duration: 200
                easing.type: Easing.InBounce
                from: 0
                properties: "opacity"
                to: 1.0
            }
        }
        delegate: FavlistDelegate {
            height: list.height * 0.65
            width: height * 1.7

            MouseArea {
                anchors.fill: parent
                enabled: launcherRoot.enableTouchSupport

                onPressed: {
                    launcherRoot.buttonPressed();
                    if (!deleteButton.focus) {
                        if (launcherDataModel.appsModel.get(index).packageName !== "plus") {
                            list.currentIndex = index;
                            timer.start();
                            list.returnPressed = true;
                        }
                    } else if (!timer.released)
                    // print("event.accepted = false");
                    {
                    }
                }
                onReleased: {
                    if (timer.released) {
                        timer.released = false;
                    } else {
                        // if (Qt.platform.os === "android") {
                        timer.stop();
                        if (launcherDataModel.appsModel.get(index).packageName === "plus") {
                            launcherDataModel.fetchApplicationList();
                            addingListDrawer.open();
                        } else {
                            __platform.launchApplication(launcherDataModel.appsModel.get(index).packageName);
                        }
                    }
                }
            }
        }
        move: Transition {
            NumberAnimation {
                duration: 200
                properties: "x,y"
            }
        }
        moveDisplaced: Transition {
            NumberAnimation {
                duration: 200
                properties: "x,y"
            }
        }
        remove: Transition {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutBounce
                from: 1.0
                properties: "scale"
                to: 0
            }
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutBounce
                from: 1
                properties: "opacity"
                to: 0
            }
        }
        removeDisplaced: Transition {
            NumberAnimation {
                duration: 200
                properties: "x,y"
            }
        }

        Keys.onPressed: function (event) {
            launcherRoot.buttonPressed();
            //            window.resetInactivity();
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
                switch (event.key) {
                case 16777220: //Enter key
                case 32: // Space
                case 16777221 //Ok button
                :
                    timer.stop();
                    if (launcherDataModel.appsModel.get(currentIndex).packageName === "plus") {
                        launcherDataModel.fetchApplicationList();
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
            list.currentItem.isAnimating = false;
            list.forceActiveFocus();
        }
        Keys.onEscapePressed: {
            focus = false;
            list.currentItem.isAnimating = false;
            list.forceActiveFocus();
        }
        // Keys.on
        Keys.onLeftPressed: {
            if (list.currentIndex > 0) {
                let new_pos = list.currentIndex - 1;
                launcherDataModel.appsModel.move(list.currentIndex, new_pos, 1);
                list.model = launcherDataModel.appsModel;
                list.currentIndex = new_pos;
                launcherDataModel.save();
                list.currentItem.isAnimating = true;
            }
        }
        Keys.onReleased: function (event) {
            if (event.key === 16777221 | event.key === 16777220 | event.key === 32 & firstRelease === false) {
                focus = false;
                list.forceActiveFocus();
            }
            firstRelease = false;
        }
        Keys.onRightPressed: {
            if (list.currentIndex < launcherDataModel.appsModel.count - 2) {
                let new_pos = list.currentIndex + 1;
                launcherDataModel.appsModel.move(list.currentIndex, new_pos, 1);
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
