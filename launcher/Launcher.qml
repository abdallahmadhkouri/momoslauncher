pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Material
import QtQuick.Effects

Item {
    id: launcherRoot

    // A short window in which an OK release must not launch anything: used right after a
    // popup closes, where the release belongs to the popup, not to the tile underneath.
    property double suppressLaunchUntil: 0

    function suppressLaunch() {
        suppressLaunchUntil = Date.now() + 700;
    }
    function launchSuppressed() {
        return Date.now() < suppressLaunchUntil;
    }

    property alias addingListDrawer: addingListDrawer
    property int drawerHeight
    property bool enableTouchSupport: false
    property bool grid: false
    property bool lockAddition: false
    property alias viewLoader: viewLoader

    signal buttonPressed

    Timer {
        id: appMenutimer

        property bool released: false

        interval: 600
        repeat: false
        running: false

        onTriggered: {
            viewLoader.item.currentItem.showMenu();
            released = true;
        }
    }
    Timer {
        id: delayFocus

        interval: 500
        repeat: false
        running: false

        onTriggered: viewLoader.forceActiveFocus()
    }
    LauncherDataModel {
        id: launcherDataModel

    }
    AddingListDrawer {
        id: addingListDrawer

        enableTouchSupport: launcherRoot.enableTouchSupport
        height: launcherRoot.drawerHeight

        onChannelAddRequested: function (mode) {
            // The drawer is a Popup too: leaving it open puts a second overlay behind the
            // picker and steals nothing but attention. Close it, then ask.
            addingListDrawer.close();
            channelPicker.openPicker(mode);
        }
    }
    ChannelPicker {
        id: channelPicker

        onPicked: function (record) {
            // The tile is added on the key PRESS; its RELEASE arrives a moment later and
            // lands on the freshly focused tile — which launched it immediately (reported
            // from the box: "when I add a live stream it opens it"). Swallow it.
            launcherRoot.suppressLaunch();
            launcherDataModel.addChannel(record);
            addingListDrawer.close();
            if (viewLoader.item) {
                // focus the tile that was just written, by identity — not by arithmetic on
                // the row count ("count - 2" was a guess that the drawer is the last entry).
                var m = viewLoader.item.model;
                for (var i = m.count - 1; i >= 0; --i) {
                    if (m.get(i).packageName === record.packageName) {
                        viewLoader.item.currentIndex = i;
                        break;
                    }
                }
                viewLoader.forceActiveFocus();
            }
        }
    }
    // A press that cannot end in a stream must say why. Silence reads as a broken tile.
    Connections {
        function onNoPlayer() {
            toast.show(qsTr("SmartTube must be installed on this TV to play YouTube"));
        }

        function onNotLive(title) {
            toast.show(title.length > 0 ? qsTr("%1 has no live stream right now").arg(title)
                                        : qsTr("No live stream right now"));
        }

        target: LiveTiles
    }
    Rectangle {
        id: toast

        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        anchors.horizontalCenter: parent.horizontalCenter
        color: "#dd101418"
        height: 54
        opacity: 0
        radius: 10
        visible: opacity > 0
        width: toastText.width + 48
        z: 50

        function show(message) {
            toastText.text = message;
            toast.opacity = 1;
            toastTimer.restart();
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 180
            }
        }

        Text {
            id: toastText

            anchors.centerIn: parent
            color: "white"
            font.pixelSize: 18
        }

        Timer {
            id: toastTimer

            interval: 3200
            onTriggered: toast.opacity = 0
        }
    }
    Component {
        id: listView

        ListView {
            id: list

            property bool firstImageLoadedEmitted: false
            property bool returnPressed: false

            anchors.fill: parent
            focus: true
            highlightMoveDuration: 50
            model: launcherDataModel.appsModel
            //        opacity: addingList.activeFocus ? 0.3 : 1
            orientation: ListView.Horizontal

            // Accessibility (2026-10-10, P1): name the view itself, so an assistant (or a test)
            // can tell the favourites row from the favourites grid without guessing.
            Accessible.role: Accessible.List
            Accessible.name: "Favourite apps (list)"
            spacing: 15
            visible: !launcherRoot.grid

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
                id: favlistdelegate

                height: list.height * 0.65
                width: height * 1.7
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

            Component.onCompleted: {
                list.forceActiveFocus();
                list.model = launcherDataModel.appsModel;
                list.currentIndex = 0;
            }
        }
    }
    Component {
        id: gridView

        GridView {
            id: grid

            property bool firstImageLoadedEmitted: false
            property bool returnPressed: false

            anchors.fill: parent
            cellHeight: grid.width * 0.25
            cellWidth: grid.cellHeight

            // Accessibility (2026-10-10, P1): see the list view above.
            Accessible.role: Accessible.List
            Accessible.name: "Favourite apps (grid)"
            focus: true
            highlightMoveDuration: 50
            model: launcherDataModel.appsModel
            visible: launcherRoot.grid

            //        opacity: addingList.activeFocus ? 0.3 : 1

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
            delegate: FavgridDelegate {
                id: favgriddelegate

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
        }
    }
    MouseArea {
        id: moveHandler

        property bool firstRelease: true

        focus: false
        // height: viewLoader.item.currentItem !== null ? viewLoader.item.currentItem.height : 0
        visible: focus

        // width: viewLoader.item.currentItem !== null ? viewLoader.item.currentItem.width : 0
        // x: viewLoader.item.currentItem !== null ? viewLoader.item.currentItem.x : 0
        // y: viewLoader.item.currentItem !== null ? viewLoader.item.currentItem.y + viewLoader.item.height * 3.8 : 0

        Keys.onBackPressed: {
            focus = false;
            viewLoader.item.currentItem.isAnimating = false;
            viewLoader.item.forceActiveFocus();
        }
        Keys.onEscapePressed: {
            focus = false;
            viewLoader.item.currentItem.isAnimating = false;
            viewLoader.item.forceActiveFocus();
        }
        // Keys.on
        Keys.onLeftPressed: {
            if (viewLoader.item.currentIndex > 0) {
                let new_pos = viewLoader.item.currentIndex - 1;
                launcherDataModel.appsModel.move(viewLoader.item.currentIndex, new_pos, 1);
                viewLoader.item.model = launcherDataModel.appsModel;
                viewLoader.item.currentIndex = new_pos;
                launcherDataModel.save();
            }
        }
        Keys.onReleased: function (event) {
            if (event.key === 16777221 | event.key === 16777220 | event.key === 33554431 | event.key === 32 & firstRelease === false) {
                focus = false;
                viewLoader.item.forceActiveFocus();
            }
            firstRelease = false;
        }
        Keys.onRightPressed: {
            if (viewLoader.item.currentIndex < launcherDataModel.appsModel.count - 2) {
                let new_pos = viewLoader.item.currentIndex + 1;
                launcherDataModel.appsModel.move(viewLoader.item.currentIndex, new_pos, 1);
                viewLoader.item.model = launcherDataModel.appsModel;
                viewLoader.item.currentIndex = new_pos;
                launcherDataModel.save();
            }
        }
        onFocusChanged: {
            if (focus) {
                viewLoader.item.currentItem.isAnimating = true;
            } else {
                viewLoader.item.currentItem.isAnimating = false;
            }
            firstRelease = true;
        }
    }
    Loader {
        id: viewLoader

        anchors.fill: parent
        sourceComponent: grid ? gridView : listView
    }
}
