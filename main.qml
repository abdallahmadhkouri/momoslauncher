import QtQuick
import QtQuick.Controls
import launcher
import QtQuick.Layouts
import Qt.labs.qmlmodels

//import Qt.labs.settings

//TODO: BUG: BackgourndManager, you can't change color background when there is a bckground picture (at the first time after run)

Window {
    id: window
    width: Qt.platform.os.toString() === "android" ? Screen.width : 900
    height: Qt.platform.os.toString() === "android" ? Screen.height : 600
    visible: true
    color: "steelBlue"
    title: qsTr("ATV Launcher")

    Connections {
        target: Qt.application//Qt.applicat
        function onStateChanged(){
            settingsMenu.close()
            if (Qt.application.state === Qt.ApplicationActive)
            {
                //                console.log("-----Qt.ApplicationActive-----", Qt.application.state)
                if(!__platform.isAccessEnabled())
                {
                    dataModel.homeBinding = false
                }
                else if (__platform.isAccessEnabled() && dataModel.askedForAccessibility === true)
                {
                    dataModel.homeBinding = true
                    dataModel.manuallyDisabledAccessibility = false
                    dataModel.askedForAccessibility = false
                    dataModel.manuallyDisabledAccessibility = false
                }
                else if (__platform.isAccessEnabled() && dataModel.manuallyDisabledAccessibility === false)
                {
                    dataModel.homeBinding = true
                }

            }
        }
    }

    BackgroundSurface{
        anchors.fill: parent
        backgroundType : dataModel.backgroundType
        gradColor1 : dataModel.gradColor1
        gradColor2 : dataModel.gradColor2
        imageUrl : dataModel.imageUrl
        imgAuthor: dataModel.imgAuthor
        imgSource: dataModel.imgSource
    }

    SettingsMenu{
        id: settingsMenu
        height: window.height
    }

    Home {
        id: home
        anchors.fill: parent
    }

    BackgroundManager {
        id: backgroundmanager
        onClosed: home.forceActiveFocus()
        backgroundType : 1
        gradColor1 : "#1e213a"
        gradColor2 : "#3b4262"
        imageUrl : "https://momoslauncher.web.app/pexels-asad-photo-maldives-3601453.jpg"
        imgAuthor: "Asad Photo Maldives"
        imgSource: "Pexels"
    }

    Popup {
        id: accessibilityPopup
        width: 400
        height: 300
        anchors.centerIn: parent
        modal: true
        focus: true
        closePolicy: Popup.NoAutoClose

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 20
            Text {
                id: popupTxt
                text: "To use this app, you need to enable the accessibility service. Please follow these steps:\n\n1. Open 'Settings'\n2. Go to 'Accessibility'\n3. Find and enable 'Your App Name'"
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }
            Button {
                id: openSettingsButton
                text: "Open Accessibility Settings"
                focus: true
                background: Rectangle {
                    id: buttonBackground
                    color: openSettingsButton.pressed ? "#3a9" : (openSettingsButton.activeFocus ? "#6a9" : "#9a9")
                    radius: 10

                    SequentialAnimation on color {
                        id: blinkingAnimation
                        loops: Animation.Infinite
                        running: openSettingsButton.activeFocus

                        ColorAnimation {
                            from: "#6a9"
                            to: "#9a9"
                            duration: 1000
                        }
                        ColorAnimation {
                            from: "#9a9"
                            to: "#6a9"
                            duration: 1000
                        }
                    }
                }
                contentItem: Text {
                    text: openSettingsButton.text
                    color: "white"
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    font.pixelSize: 20
                }
                Keys.onPressed:function (event) {
                    if (event.key === TeleCommande.ok || event.key === Qt.Key_Return)
                    {
                        dataModel.askedForAccessibility = true
                        accessibilityPopup.close()
                        home.forceActiveFocus()
                        __platform.launchAccessibilitySettings()
                    }
                    if (event.key === TeleCommande.back /*|| event.key === TeleCommande.right*/)
                    {
                        accessibilityPopup.close()
                        home.forceActiveFocus()
                    }
                }
            }
        }
    }

    onClosing: function(close) {
        home.closing(close)
    }

    DataModel{
        id: dataModel
        backgroundType : backgroundmanager.backgroundType
        gradColor1 : backgroundmanager.gradColor1
        gradColor2 : backgroundmanager.gradColor2
        imageUrl : backgroundmanager.imageUrl
        imgAuthor: backgroundmanager.imgAuthor
        imgSource: backgroundmanager.imgSource
    }

    Component.onCompleted: {
        if (dataModel.firstLaunch === true && !__platform.isAccessEnabled())
        {
            accessibilityPopup.open()
            openSettingsButton.forceActiveFocus()

        }
        dataModel.firstLaunch = false
        dataModel.fetchData()}
}
