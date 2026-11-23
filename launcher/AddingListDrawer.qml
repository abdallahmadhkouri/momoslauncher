import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts

Drawer {
    id: addingListDrawer

    property bool enableTouchSupport: false

    // The picker lives in Launcher.qml, not here: a Popup inside a Popup (the drawer is
    // one) is a focus trap. The drawer asks, the launcher shows.
    signal channelAddRequested(string mode)

    property color highlighterColor1: "#404244"
    property color highlighterColor2: "#343537"
    property color textColor: "#D1D1D1"

    edge: Qt.RightEdge

    Overlay.modal: Rectangle {
        color: "#aa000000"
    }

    // Keys.onPressed: function (event) {
    //     if (event.key === Qt.Key_Back || event.key === TeleCommande.back) {
    //         event.accepted = true;
    //         addingListDrawer.close();
    //         list.forceActiveFocus();
    //     }
    // }
    onClosed: {
        viewLoader.forceActiveFocus();
    }
    onOpened: {
        rebuildModel();
        addingList.forceActiveFocus();
    }

    // The list is apps + the two channel entries, in one focusable list: pressing DOWN
    // through the installed apps reaches them at the bottom, which is where Saif asked
    // for them. A separate list would need its own focus hand-off for no gain.
    function rebuildModel() {
        addModel.clear();
        for (var i = 0; i < launcherDataModel.allAppsModel.count; ++i) {
            var a = launcherDataModel.allAppsModel.get(i);
            addModel.append({ "applicationName": a.applicationName, "packageName": a.packageName });
        }
        addModel.append({ "applicationName": qsTr("YouTube live stream"), "packageName": "yt_live" });
        // v1 ships live streams only. A channel entry was built and measured, but SmartTube
        // treats every youtube.com channel URL as a search query when launched cold (its
        // manifest registers no channel path), so the shortcut opened a search box. It
        // comes back when there is a form that opens the channel itself.
    }

    function activateCurrent() {
        var i = addingList.currentIndex;
        if (i < 0 || i >= addModel.count)
            return;
        var e = addModel.get(i);
        if (e.packageName === "yt_live") {
            addingListDrawer.channelAddRequested("live");
            return;
        }
        launcherDataModel.appsModel.insert(launcherDataModel.appsModel.count - 1, {
                                               "applicationName": e.applicationName,
                                               "packageName": e.packageName
                                           });
        launcherDataModel.save();
        addingListDrawer.close();
        viewLoader.item.currentIndex = viewLoader.item.model.count - 2;
        viewLoader.forceActiveFocus();
    }

    ListModel {
        id: addModel
    }

    Column {
        anchors.fill: parent
        z: 2

        Rectangle {
            color: "#3e4041" //default drawer color
            height: 60
            width: parent.width
            z: 2

            Text {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 9
                anchors.left: parent.left
                color: "white"
                font.bold: true
                font.pixelSize: 20
                horizontalAlignment: Text.AlignLeft
                leftPadding: 12
                style: Text.Outline
                styleColor: "black"
                text: "Add application"
                wrapMode: Text.Wrap
                y: 30
            }
        }
        Rectangle {
            id: pane1

            color: "#252627"
            height: parent.height - 60
            width: parent.width
            z: 1

            ListView {
                id: addingList

                anchors.fill: parent
                anchors.topMargin: 10
                highlightMoveDuration: 500
                highlightRangeMode: ListView.ApplyRange
                model: addModel
                orientation: ListView.Vertical
                preferredHighlightBegin: addingList.height / 2 - 40
                preferredHighlightEnd: addingList.height / 2 + 40
                spacing: 18
                visible: true

                delegate: Item {
                    id: addingAppDelegate

                    property bool isCurrent: ListView.isCurrentItem

                    height: appBanner2.height * 1.2
                    width: addingListDrawer.width

                    // Accessibility (2026-10-10, P1): the drawer lists the same apps as the
                    // favourite views but its items were anonymous.
                    Accessible.role: Accessible.ListItem
                    Accessible.name: applicationName
                    Accessible.focusable: true

                    MouseArea {
                        anchors.fill: parent
                        enabled: addingListDrawer.enableTouchSupport

                        onClicked: {
                            addingList.currentIndex = index;
                            addingListDrawer.activateCurrent();
                        }
                    }
                    Rectangle {
                        id: appBanner2

                        anchors.left: parent.left
                        anchors.leftMargin: 20
                        anchors.verticalCenter: parent.verticalCenter
                        color: "grey"
                        height: width * 0.6
                        width: addingList.width * 0.22

                        Image {
                            anchors.fill: parent
                            asynchronous: true
                            source: packageName.indexOf("yt_") === 0 ? "" : "image://icon/" + packageName
                            visible: packageName.indexOf("yt_") !== 0
                        }
                        // A YouTube entry is not a package, so there is no icon to ask for.
                        // Drawn here rather than typed: a bare "\u25B6" glyph looked like a
                        // stray character next to real app tiles. The tile body, the red
                        // play mark and the live dot use the same red as the LIVE badge, so
                        // the row reads as one family.
                        Item {
                            id: ytLiveIcon

                            anchors.fill: parent
                            visible: packageName === "yt_live"

                            Rectangle {
                                anchors.fill: parent
                                border.color: "#2c3238"
                                border.width: 1
                                color: "#171c21"
                                radius: 6
                            }
                            // Canvas, not QtQuick.Shapes: Canvas is part of Qt Quick core and
                            // needs no extra QML module inside the APK.
                            Canvas {
                                anchors.centerIn: parent
                                height: ytLiveIcon.height * 0.42
                                width: ytLiveIcon.width * 0.34

                                onPaint: {
                                    var ctx = getContext("2d");
                                    ctx.clearRect(0, 0, width, height);
                                    ctx.beginPath();
                                    ctx.moveTo(0, 0);
                                    ctx.lineTo(width, height * 0.5);
                                    ctx.lineTo(0, height);
                                    ctx.closePath();
                                    ctx.fillStyle = "#e5484d";
                                    ctx.fill();
                                }
                            }
                            Rectangle {
                                anchors.right: parent.right
                                anchors.rightMargin: -1
                                anchors.top: parent.top
                                anchors.topMargin: -1
                                border.color: "#171c21"
                                border.width: 2
                                color: "#e5484d"
                                height: width
                                radius: width / 2
                                width: parent.height * 0.2
                            }
                        }
                        Text {
                            anchors.centerIn: parent
                            color: "white"
                            font.bold: true
                            font.pixelSize: appBanner2.height * 0.45
                            text: "\u25C9"
                            visible: packageName === "yt_channel"
                        }
                    }
                    Text {
                        id: appTxt2

                        anchors.left: appBanner2.right
                        anchors.leftMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        color: "white"
                        font.bold: isCurrent ? true : false
                        font.pixelSize: addingList.width * 0.04
                        horizontalAlignment: Text.AlignLeft
                        style: Text.Outline
                        styleColor: "black"
                        text: applicationName
                        width: addingList.width * 0.7
                        wrapMode: Text.Wrap
                    }
                }
                highlight: LauncherHighLighter {
                    hasFocus: addingList.activeFocus
                    //                    height: addingAppDelegate * 1.1
                }

                Keys.onReleased: function (event) {
                    switch (event.key) {
                    case 16777221:
                    case 33554431:
                    case Qt.Key_Enter:
                    case Qt.Key_Return:
                        addingListDrawer.activateCurrent();
                        event.accepted = true;
                        break;
                    case Qt.Key_Menu:
                    case Qt.Key_Back:
                    case Qt.Key_Escape:
                        addingListDrawer.close();
                        viewLoader.forceActiveFocus();
                        event.accepted = true;
                        break;
                    }
                }
            }
        }
    }
}
