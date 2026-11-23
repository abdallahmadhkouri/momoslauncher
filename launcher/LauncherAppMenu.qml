import QtQuick
import QtQuick.Controls.Material

Menu {
    id: dropDownMenu

    property alias moveMenuItem: moveMenuItem
    property bool selected: false
    // Refresh only exists where it means something: a live tile whose stream id can go
    // stale. Never on an app, never on a channel shortcut.
    property bool showRefresh: false

    signal refreshRequested()

    bottomPadding: 2
    // The row the menu opens on. Apps land on the last row they always did (Move); a live
    // tile lands on Refresh, which only exists there.
    currentIndex: showRefresh ? 2 : 1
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
            viewLoader.forceActiveFocus();
        }
        selected = false;
        currentIndex = showRefresh ? 2 : 1;
        appMenutimer.released = false;
    }

    MenuItem {
        id: rmv

        height: 35

        // icon.source: "../images/star-remove-outline-custom.png"
        // text: "Remove"

        onTriggered: {
            // delayFocus.start();
            viewLoader.forceActiveFocus(); //TEST
            dropDownMenu.selected = false;
            //            launcherDataModel.appsModel.splice(list.currentIndex, 1);
            if (launcherRoot.grid)
                launcherDataModel.appsModel.remove(grid.currentIndex, 1);
            else
                launcherDataModel.appsModel.remove(list.currentIndex, 1);
            launcherDataModel.save();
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

            // IconImage {
            //     anchors.verticalCenter: parent.verticalCenter
            //     color: Material.primaryTextColor
            //     source: "images/star-remove-outline-custom.png"
            // }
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
            moveHandler.forceActiveFocus();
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

            // IconImage {
            //     anchors.verticalCenter: parent.verticalCenter
            //     color: Material.primaryTextColor
            //     source: "images/swap-horizontal-custom.png"
            // }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Material.primaryTextColor
                font.bold: true
                font.pixelSize: 13
                text: qsTr("Move")
            }
        }
    }
    // Looks for the channel's current live stream and updates the stored id. The cheap
    // probe runs first; the 1.2 MB re-resolve only happens when the probe says the id is
    // dead. This is the manual escape hatch for "the link stopped working".
    MenuItem {
        id: refreshMenuItem

        // Invisible is not enough: the Menu's list still measures the row, which left the
        // menu taller than its contents on every app tile. A hidden row takes no space.
        // enabled as well as hidden: a visible:false row could still take D-pad focus.
        enabled: dropDownMenu.showRefresh
        height: dropDownMenu.showRefresh ? 35 : 0
        visible: dropDownMenu.showRefresh

        onTriggered: {
            dropDownMenu.selected = true;
            dropDownMenu.refreshRequested();
        }

        LauncherHighLighter {
            id: highlight3

            hasFocus: refreshMenuItem.activeFocus
            height: refreshMenuItem.height
            visible: dropDownMenu.currentIndex === 2
            width: parent.width
        }
        Row {
            anchors.fill: parent
            anchors.verticalCenter: parent.verticalCenter
            spacing: 11

            Text {
                anchors.verticalCenter: parent.verticalCenter
                color: Material.primaryTextColor
                font.bold: true
                font.pixelSize: 13
                text: qsTr("Refresh")
            }
        }
    }
}
