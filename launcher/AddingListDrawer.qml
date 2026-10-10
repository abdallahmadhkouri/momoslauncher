import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts

Drawer {
    id: addingListDrawer

    property bool enableTouchSupport: false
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
        addingList.forceActiveFocus();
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
                model: launcherDataModel.allAppsModel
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
                            launcherDataModel.appsModel.insert(launcherDataModel.appsModel.count - 1, {
                                    "applicationName": launcherDataModel.allAppsModel.get(index).applicationName,
                                    "packageName": launcherDataModel.allAppsModel.get(index).packageName
                                });
                            launcherDataModel.save();
                            addingListDrawer.close();
                            viewLoader.item.currentIndex = viewLoader.item.model.count - 2;
                            viewLoader.forceActiveFocus();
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
                            source: "image://icon/" + packageName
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
                        launcherDataModel.appsModel.insert(launcherDataModel.appsModel.count - 1, {
                                "applicationName": launcherDataModel.allAppsModel.get(currentIndex).applicationName,
                                "packageName": launcherDataModel.allAppsModel.get(currentIndex).packageName
                            });
                        launcherDataModel.save();
                        addingListDrawer.close();
                        viewLoader.item.currentIndex = viewLoader.item.model.count - 2;
                        viewLoader.forceActiveFocus();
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
