import QtQuick
import QtQuick.Controls.Material
import QtQuick.Layouts
// import Qt.labs.qmlmodels
import QtCore
import services
import momoslaunchermain
import widgets.digitalClock
import widgets.simpleWeather
import qmlPrayerTimes

Window {
    id: window

    function resetInactivity() {
        inactivityTimer.restart();
        launcherLdr.opacity = 1;
        head.opacity = 1;
    }

    Material.accent: Material.Brown
    Material.primary: Material.Teal
    Material.theme: Material.Dark
    color: "black"
    height: Qt.platform.os.toString() === "android" ? Screen.height : 600
    title: qsTr("ATV Launcher")
    visible: true
    width: Qt.platform.os.toString() === "android" ? Screen.width : 900

    Component.onCompleted: {
        dataModel.fetchData();
        resetInactivity();
        if (!__platform.isAccessEnabled()) {
            dataModel.homeBinding = false;
        } else {
            dataModel.homeBinding = true;
        }
        // if (dataModel.firstLaunch === true) {
        //     // stepper.open();
        //     // stepper.forceActiveFocus();
        //     //Set default background
        //     dataModel.backgroundType = 1;
        //     dataModel.imageUrl = "https://momoslauncher.web.app/pexels-asad-photo-maldives-3601453.jpg";
        //     dataModel.imgAuthor = "Asad Photo Maldives";
        //     dataModel.imgSource = "Pexels";
        // }
    }
    Keys.onPressed: {
        resetInactivity();
    }

    Connections {
        function onStateChanged() {
            //when Home button is pressed drawers should be closed
            // print("---  qml :", Qt.application.state);
            settingsMenu.close();
            launcherLdr.item.addingListDrawer.close();
            backgroundmanager.close();
            widgetManager.appEditorChoosePopup.close();
            widgetManager.layoutPopup.close();
            accessibilityPopup.close();
            stepper.close();
            if (Qt.application.state === Qt.ApplicationActive) {
                launcherLdr.forceActiveFocus();
                resetInactivity();
                if (!__platform.isAccessEnabled()) {
                    dataModel.homeBinding = false;
                } else {
                    dataModel.homeBinding = true;
                }
                if (dataModel.firstLaunch === true) {
                    // stepper.open();
                    // stepper.forceActiveFocus();
                    //Set default background
                    dataModel.backgroundType = 1;
                    dataModel.imageUrl = "https://momoslauncher.web.app/pexels-asad-photo-maldives-3601453.jpg";
                    dataModel.imgAuthor = "Asad Photo Maldives";
                    dataModel.imgSource = "Pexels";
                } else
                    launcherLdr.forceActiveFocus();
            }
        }

        target: Qt.application
    }
    Settings {
        id: settings

        property string layoutPos1: widgetManager.layoutPos1
        property string layoutPos2: widgetManager.layoutPos2
        property string layoutPos3: widgetManager.layoutPos3
        property string layoutPos4: widgetManager.layoutPos4
        property string layoutPos5: widgetManager.layoutPos5
        property string layoutPos6: widgetManager.layoutPos6
    }
    DataModel {
        id: dataModel

    }
    Popup {
        id: accessibilityPopup

        anchors.centerIn: parent
        closePolicy: Popup.NoAutoClose
        focus: false
        height: 300
        modal: true
        width: 400

        Overlay.modal: Rectangle {
            color: "#aa000000"
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 20

            Text {
                id: popupTxt

                Layout.fillWidth: true
                color: Material.primaryTextColor
                font.pixelSize: 18
                text: "To use this app, you need to enable the accessibility service. Please follow these steps:\n\n1. Open 'Settings'\n2. Go to 'Accessibility'\n3. Find and enable 'Your App Name'"
                wrapMode: Text.Wrap
            }
            MomosButton {
                id: openSettingsButton

                focus: true
                text: "Open Accessibility Settings"
                textSize: 20

                Keys.onPressed: function (event) {
                    if (event.key === TeleCommande.ok || event.key === Qt.Key_Return) {
                        event.accepted = true;
                        accessibilityPopup.close();
                        __platform.launchAccessibilitySettings();
                    }
                    if (event.key === TeleCommande.back) /*|| event.key === TeleCommande.right*/                                                                                                                                                                          {
                        event.accepted = true;
                        accessibilityPopup.close();
                        head.setDefault.forceActiveFocus();
                    }
                }
            }
        }
    }
    UITour {
        id: stepper

        property color backColor: "#90000000"
        property int labelTopMargin: 85
        property int textSize: 31

        height: window.height //* 0.95

        width: window.width //* 0.95
        x: 0
        y: 0

        data: [
            Item {
                property int innerRectHeight: launcherLdr.height * 0.25 //clmn.recHeight
                property int innerRectWidth: launcherLdr.width * 1.15//clmn.recWidth
                property int innerRectX: launcherLdr.x - 20  //clmn.recX
                property int innerRectY: launcherLdr.y + (launcherLdr.height * 0.77) //clmn. recY
                property string text: "Here you can add, \n remove and arrange your favorite applications"
            },
            //            Item {
            //                property int innerRectX : launcherLdr.x - 20  //clmn.recX
            //                property int innerRectY: launcherLdr.y + (launcherLdr.height * 0.77) //clmn. recY
            //                property int innerRectWidth : launcherLdr.width * 1.15//clmn.recWidth
            //                property int innerRectHeight : launcherLdr.height * 0.25 //clmn.recHeight
            //                property string text : "Here you can add, \n remove and arrange your favorite applications"
            //            },
            Item {
                property int innerRectHeight: head.setDefault.height * 1.6 //clmn.recHeight
                property int innerRectWidth: head.setDefault.width * 1.6 //* 0.05//clmn.recWidth
                property int innerRectX: head.x - 7//+ (window.width * 0.8) //clmn.recX
                property int innerRectY: head.y //clmn. recY
                property string text: "And here you can set the app as a default launcher"
            },
            Item {
                property int innerRectHeight: head.bgSettings.height * 1.6//clmn.recHeight
                property int innerRectWidth: head.bgSettings.width * 1.6//* 0.05//clmn.recWidth
                property int innerRectX: head.x + head.bgSettings.x - 7 //+ (window.width  * 0.8) + 55 //clmn.recX
                property int innerRectY: head.y + head.bgSettings.y //clmn. recY
                property string text: "You can change background and screen saver"
            },
            Item {
                property int innerRectHeight: head.widgets.height * 1.6//clmn.recHeight
                property int innerRectWidth: head.widgets.width * 1.6//* 0.05//clmn.recWidth
                property int innerRectX: head.x + head.widgets.x - 7//+ (window.width  * 0.8) + 110 //clmn.recX
                property int innerRectY: head.y + head.widgets.y //clmn. recY
                property string text: "And you can add widgets to your home screen"
            },
            Item {
                property int innerRectHeight: head.appSettings.height * 1.6  //clmn.recHeight
                property int innerRectWidth: head.appSettings.width * 1.6 //* 0.05//clmn.recWidth
                property int innerRectX: head.x + head.appSettings.x - 7//+ (window.width  * 0.8) + 110 //clmn.recX
                property int innerRectY: head.y + head.appSettings.y //clmn. recY
                property string text: "And here you can change your city and other settings"
            }
        ]
        pages: [
            Component {
                Column {
                    id: clmn

                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: stepper.labelTopMargin
                    spacing: 5
                    //                    Rectangle{
                    //                        anchors.horizontalCenter: parent.horizontalCenter
                    //                        color: "#90000000"
                    //                        radius: 15
                    //                        width: txt1.width * 1.1
                    //                        height: txt1.height * 1.2
                    //                        Label {
                    //                            id: txt1
                    //                            text: "Here you can add, \n remove and arrange your favorite applications"
                    //                            horizontalAlignment: Text.AlignHCenter
                    //                            verticalAlignment: Text.AlignVCenter
                    //                            anchors.centerIn: parent
                    ////                            color: "white"
                    //                            style: Text.Outline
                    //                            styleColor: "black"
                    //                            font.pixelSize: stepper.textSize
                    //                        }
                    //                    }
                }
            },
            Component {
                Column {
                    id: clmn

                    anchors.centerIn: parent
                    anchors.top: parent.top
                    anchors.topMargin: stepper.labelTopMargin
                    spacing: 5
                    //                    Rectangle{
                    //                        id: backRec
                    //                        anchors.horizontalCenter: parent.horizontalCenter
                    //                        color: "#90000000"
                    //                        radius: 15
                    //                        width: window.width * 0.67
                    //                        height: window.height * 0.67
                    //                        Video {
                    //                            id: video1
                    //                            width: backRec.width * 0.9
                    //                            height: backRec.height * 0.9
                    //                            anchors.centerIn: parent
                    //                            source: "https://momoslauncher.web.app/launcher_demo2.mp4"
                    //                            loops: MediaPlayer.Infinite
                    //                            fillMode: VideoOutput.PreserveAspectFit
                    //                            Component.onCompleted: video1.play()
                    //                        }
                    //                        BusyIndicator {
                    //                            id: busyIndicator
                    //                            anchors.centerIn: parent
                    //                            running: video1.bufferProgress < 1
                    //                        }
                    //                    }
                }
            },
            Component {
                Column {
                    id: clmn

                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: stepper.labelTopMargin
                    spacing: 5
                    //                    Rectangle{
                    //                        anchors.horizontalCenter: parent.horizontalCenter
                    //                        color: "#90000000"
                    //                        radius: 15
                    //                        width: txt1.width * 1.1
                    //                        height: txt1.height * 1.2

                    //                        Label {
                    //                            id: txt1
                    //                            text: "And here you can set the app as a default launcher"
                    //                            horizontalAlignment: Text.AlignHCenter
                    //                            verticalAlignment: Text.AlignVCenter
                    //                            //                        Layout.alignment: Qt.AlignLeft
                    //                            anchors.centerIn: parent
                    //                            color: "white"
                    //                            style: Text.Outline
                    //                            styleColor: "black"
                    //                            font.pixelSize: stepper.textSize
                    //                        }
                    //                    }
                }
            },
            Component {
                Column {
                    id: clmn

                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: stepper.labelTopMargin
                    spacing: 5
                    //                    Rectangle{
                    //                        anchors.horizontalCenter: parent.horizontalCenter
                    //                        color: "#90000000"
                    //                        radius: 15
                    //                        width: txt1.width * 1.1
                    //                        height: txt1.height * 1.2
                    //                        Label {
                    //                            id: txt1
                    //                            text: "You can change background and screen saver"
                    //                            horizontalAlignment: Text.AlignHCenter
                    //                            verticalAlignment: Text.AlignVCenter
                    //                            anchors.centerIn: parent
                    //                            color: "white"
                    //                            style: Text.Outline
                    //                            styleColor: "black"
                    //                            font.pixelSize: stepper.textSize
                    //                        }
                    //                    }
                }
            },
            Component {
                Column {
                    id: clmn

                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: stepper.labelTopMargin
                    spacing: 5
                    //                    Rectangle{
                    //                        anchors.horizontalCenter: parent.horizontalCenter
                    //                        color: "#90000000"
                    //                        radius: 15
                    //                        width: txt1.width * 1.1
                    //                        height: txt1.height * 1.2
                    //                        Label {
                    //                            id: txt1
                    //                            text: "And you can add widgets to your home screen"
                    //                            horizontalAlignment: Text.AlignHCenter
                    //                            verticalAlignment: Text.AlignVCenter
                    //                            anchors.centerIn: parent
                    //                            color: "white"
                    //                            style: Text.Outline
                    //                            styleColor: "black"
                    //                            font.pixelSize: stepper.textSize
                    //                        }
                    //                    }
                }
            },
            Component {
                Column {
                    id: clmn

                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: stepper.labelTopMargin
                    spacing: 5
                    //                    Rectangle{
                    //                        anchors.horizontalCenter: parent.horizontalCenter
                    //                        color: "#90000000"
                    //                        radius: 15
                    //                        width: txt1.width * 1.1
                    //                        height: txt1.height * 1.2
                    //                        Label {
                    //                            id: txt1
                    //                            text: "And here you can change your city and other settings"
                    //                            horizontalAlignment: Text.AlignHCenter
                    //                            verticalAlignment: Text.AlignVCenter
                    //                            anchors.centerIn: parent
                    //                            color: "white"
                    //                            style: Text.Outline
                    //                            styleColor: "black"
                    //                            font.pixelSize: stepper.textSize
                    //                        }
                    //                    }
                }
            }
        ]

        onClosed: {
            //            srfc.effect.visible = false

            stepper.currentIndex = 0;
            //            settingsMenu.close()
            if (dataModel.firstLaunch === true && !__platform.isAccessEnabled()) {
                accessibilityPopup.open();
                openSettingsButton.forceActiveFocus();
            } else {
                launcherLdr.forceActiveFocus();
            }
            dataModel.firstLaunch = false;
        }
    }
    FocusScope {
        id: home

        anchors.fill: parent
        focus: true

        Keys.onPressed: {
            resetInactivity();
        }
        Keys.onReleased: function (event) {
            if (event.key === TeleCommande.back) {
                //                print("home TeleCommande.back detected")
                event.accepted = true;
            }
        }

        BackgroundSurface {
            id: srfc

            anchors.fill: parent
            backgroundType: dataModel.backgroundType
            gradColor1: dataModel.gradColor1
            gradColor2: dataModel.gradColor2
            imageUrl: dataModel.imageUrl
            imgAuthor: dataModel.imgAuthor
            imgSource: dataModel.imgSource
            //            effect.visible: false
        }
        BackgroundManager {
            id: backgroundmanager

            onBackgroundTypeChanged: dataModel.backgroundType = backgroundmanager.backgroundType
            onClosed: head.bgSettings.forceActiveFocus()
            onGradColor1Changed: dataModel.gradColor1 = backgroundmanager.gradColor1
            onGradColor2Changed: dataModel.gradColor2 = backgroundmanager.gradColor2
            onImageUrlChanged: dataModel.imageUrl = backgroundmanager.imageUrl
            onImgAuthorChanged: dataModel.imgAuthor = backgroundmanager.imgAuthor
            onImgSourceChanged: dataModel.imgSource = backgroundmanager.imgSource
        }
        SettingsMenu {
            id: settingsMenu

            height: window.height
        }
        WidgetManager {
            id: widgetManager

            anchors.horizontalCenter: parent.horizontalCenter
            height: parent.height - 200
            layoutPos1: settings.layoutPos1
            layoutPos2: settings.layoutPos2
            layoutPos3: settings.layoutPos3
            layoutPos4: settings.layoutPos4
            layoutPos5: settings.layoutPos5
            layoutPos6: settings.layoutPos6
            width: parent.width - 20
            y: 10

            layoutPopup.onClosed: head.widgets.forceActiveFocus()
        }
        HeaderController {
            id: head

            anchors.right: parent.right
            anchors.rightMargin: window.height * 0.03
            anchors.top: parent.top
            anchors.topMargin: window.height * 0.02

            Rectangle {
                anchors.fill: parent
                // anchors.rightMargin: 12
                color: "black"
                opacity: 0.15
                radius: 8
                z: -3
            }
        }
        Loader {
            id: launcherLdr

            anchors.bottom: parent.bottom
            anchors.bottomMargin: window.height * 0.03
            anchors.left: parent.left
            anchors.leftMargin: window.width * 0.04
            asynchronous: true
            focus: true
            height: 400
            opacity: widgetManager.layoutPopup.opened ? .2 : 1
            width: 600

            sourceComponent: Launcher {
                drawerHeight: window.height

                onButtonPressed: {
                    //                    print("________");
                    window.resetInactivity();
                }
            }

            Keys.onUpPressed: {
                //                launcherLdr.item.addingListOpened ? print("addingList opened") : head.appSettings.forceActiveFocus(); //head.forceActiveFocus() //head.appSettings.forceActiveFocus()
                head.appSettings.forceActiveFocus();
                window.resetInactivity();
            }
        }
    }

    //    onActiveFocusItemChanged: print("---------------------------------------------",activeFocusItem)

    Timer {
        id: inactivityTimer

        interval: 60000//3 * 60 * 1000 //  minutes

        onTriggered: {
            if ((launcherLdr.activeFocus || head.setDefault.activeFocus || head.bgSettings.activeFocus || head.widgets.activeFocus || head.appSettings.activeFocus)) {
                launcherLdr.opacity = 0.2;
                head.opacity = 0.2;
            }
        }
    }
}
