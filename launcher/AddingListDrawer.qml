import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
import momoslaunchermain

Drawer {
    id: addingListDrawer

    property color highlighterColor1: "#404244"
    property color highlighterColor2: "#343537"
    property color textColor: "#D1D1D1"

    edge: Qt.RightEdge

    Overlay.modal: Rectangle {
        color: "#aa000000"
    }

    Keys.onPressed: function (event) {
        if (event.key === Qt.Key_Back || event.key === TeleCommande.back) {
            event.accepted = true;
            addingListDrawer.close();
            list.forceActiveFocus();
        }
    }
    onClosed: addingList.currentIndex = 0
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

                    //                    states: State {
                    //                        name: "active"
                    //                        when: addingAppDelegate.activeFocus

                    //                        PropertyChanges {
                    //                            appBanner2.scale: 1.18
                    //                        }
                    //                    }
                    //                    transitions: Transition {
                    //                        NumberAnimation {
                    //                            duration: 100
                    //                            properties: "scale"
                    //                        }
                    //                        NumberAnimation {
                    //                            duration: 100
                    //                            properties: "font.pixelSize"
                    //                        }
                    //                    }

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
                            source: "image://icon/" + modelData.packageName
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
                        text: modelData.applicationName
                        width: addingList.width * 0.7
                        wrapMode: Text.Wrap
                    }
                }
                highlight: HighLighter {
                    hasFocus: addingList.activeFocus
                    height: addingAppDelegate * 1.1
                }

                Keys.onReleased: function (event) {
                    switch (event.key) {
                    case Qt.Key_Enter:
                    case Qt.Key_Return:
                        launcherDataModel.appsModel.splice(launcherDataModel.appsModel.length - 1, 0, {
                                "applicationName": launcherDataModel.allAppsModel[currentIndex].applicationName,
                                "packageName": launcherDataModel.allAppsModel[currentIndex].packageName
                            });
                        list.model = launcherDataModel.appsModel;
                        launcherDataModel.save();
                        list.currentIndex = list.model.length - 2;
                        addingListDrawer.close();
                        list.focus = true;
                        event.accepted = true;
                        break;
                    case Qt.Key_Menu:
                    case Qt.Key_Back:
                        addingListDrawer.close();
                        list.focus = true;
                        event.accepted = true;
                        break;
                    case Qt.Key_Escape:
                        addingListDrawer.close();
                        list.focus = true;
                        event.accepted = true;
                        break;
                    }
                }
                onVisibleChanged: {
                    if (visible)
                        forceActiveFocus();
                    else
                        list.forceActiveFocus();
                }
            }
        }
    }
}
