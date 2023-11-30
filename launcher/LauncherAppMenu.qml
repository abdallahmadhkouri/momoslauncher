import QtQuick
import QtQuick.Controls.Material
import momoslaunchermain

Menu {
    id: dropDownMenu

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
        id: moveMenuItem

        height: 35

        onTriggered: {
            dropDownMenu.selected = true;
            deleteButton.forceActiveFocus();
        }

        HighLighter {
            id: highlight

            hasFocus: moveMenuItem.activeFocus
            height: moveMenuItem.height
            visible: dropDownMenu.currentIndex === 0
            width: parent.width
        }
        Row {
            anchors.fill: parent
            anchors.verticalCenter: parent.verticalCenter
            spacing: 11

            Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Material.primaryTextColor
                font.family: "Material Design Icons"
                font.pixelSize: 23
                style: Text.Normal
                styleColor: "black"
                text: "&#xF04E1"
                textFormat: Text.RichText
            }
            Text {
                id: name

                anchors.verticalCenter: parent.verticalCenter
                color: Material.primaryTextColor
                font.pixelSize: 12
                text: qsTr("Move")
            }
        }
    }
    MenuItem {
        id: rmv

        height: 35

        onTriggered: {
            list.focus = true;
            delayFocus.start();
            dropDownMenu.selected = false;
            //            launcherDataModel.appsModel.splice(list.currentIndex, 1);
            launcherDataModel.appsModel.remove(list.currentIndex, 1);
            launcherDataModel.save();
            list.model = launcherDataModel.appsModel;
        }

        HighLighter {
            id: highlight2

            hasFocus: rmv.activeFocus
            height: rmv.height
            visible: dropDownMenu.currentIndex === 1
            width: parent.width
        }
        Row {
            anchors.fill: parent
            anchors.verticalCenter: parent.verticalCenter
            spacing: 11

            Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Material.primaryTextColor
                font.family: "Material Design Icons"
                font.pixelSize: 23
                style: Text.Normal
                styleColor: "black"
                text: "&#xF1569"
                textFormat: Text.RichText
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Material.primaryTextColor
                font.pixelSize: 12
                text: qsTr("Remove")
            }
        }
    }
}
