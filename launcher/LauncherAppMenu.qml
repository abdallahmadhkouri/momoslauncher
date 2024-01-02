import QtQuick
import QtQuick.Controls.Material

Menu {
    id: dropDownMenu

    property alias moveMenuItem: moveMenuItem
    property bool selected: false

    bottomPadding: 2
    currentIndex: 2
    topPadding: 2
    width: 140

    background: Rectangle {
        anchors.fill: parent
        anchors.margins: -4
        color: Material.backgroundColor
        radius: 8

        Rectangle {
            color: Material.backgroundColor
            height: 10
            rotation: 45
            width: 10
            x: parent.x + 25
            y: parent.y + parent.height
        }
    }

    onClosed: {
        if (!selected) {
            list.forceActiveFocus();
        }
        selected = false;
        currentIndex = 2;
        timer.released = false;
    }

    MenuItem {
        id: rmv

        height: 35

        // icon.source: "../images/star-remove-outline-custom.png"
        // text: "Remove"

        onTriggered: {
            list.focus = true;
            delayFocus.start();
            dropDownMenu.selected = false;
            //            launcherDataModel.appsModel.splice(list.currentIndex, 1);
            launcherDataModel.appsModel.remove(list.currentIndex, 1);
            launcherDataModel.save();
            list.model = launcherDataModel.appsModel;
        }

        LauncherHighLighter {
            id: highlight2

            hasFocus: rmv.activeFocus
            height: rmv.height
            visible: dropDownMenu.currentIndex === 0
            width: parent.width
        }
        Row {
            anchors.fill: parent
            anchors.verticalCenter: parent.verticalCenter
            spacing: 11

            IconImage {
                anchors.verticalCenter: parent.verticalCenter
                color: Material.primaryTextColor
                source: "images/star-remove-outline-custom.png"
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Material.primaryTextColor
                font.bold: true
                font.pixelSize: 13
                text: qsTr("Remove")
            }
        }
    }
    MenuItem {
        id: moveMenuItem

        height: 35

        // icon.source: "../images/add_home_FILL0_wght500_GRAD0_opsz24.png"
        // text: "Move"

        onTriggered: {
            dropDownMenu.selected = true;
            deleteButton.forceActiveFocus();
        }

        LauncherHighLighter {
            id: highlight

            hasFocus: moveMenuItem.activeFocus
            height: moveMenuItem.height
            visible: dropDownMenu.currentIndex === 1
            width: parent.width
        }
        Row {
            anchors.fill: parent
            anchors.verticalCenter: parent.verticalCenter
            spacing: 11

            IconImage {
                anchors.verticalCenter: parent.verticalCenter
                color: Material.primaryTextColor
                source: "images/swap-horizontal-custom.png"
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Material.primaryTextColor
                font.bold: true
                font.pixelSize: 13
                text: qsTr("Move")
            }
        }
    }
}
