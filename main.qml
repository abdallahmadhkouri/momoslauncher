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

    BackgroundSurface{
        anchors.fill: parent
        backgroundType : dataModel.backgroundType
        gradColor1 : dataModel.gradColor1
        gradColor2 : dataModel.gradColor2
        imageUrl : dataModel.imageUrl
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
//        selectedCountryIndex : 5
    }

    Component.onCompleted: dataModel.fetchData()

}
