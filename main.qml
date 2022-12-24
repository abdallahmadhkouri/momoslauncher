import QtQuick
import QtQuick.Controls
import  momos
import QtCore

Window {
    id: window
    width: Qt.platform.os.toString() === "android" ? Screen.width : 900
    height: Qt.platform.os.toString() === "android" ? Screen.height : 600
    visible: true
    color: "steelblue"
    title: qsTr("ATV Launcher")
    BackgroundSurface{
        anchors.fill: parent
        backgroundType : mainSettings.backgroundType
        backgroundColor: mainSettings.backgroundColor
        gradColor1 : mainSettings.gradColor1
        gradColor2 : mainSettings.gradColor2
        imageUrl : mainSettings.imageUrl
    }

    Settings{
        id : mainSettings
        property int backgroundType : backgroundmanager.backgroundType
        property color backgroundColor : backgroundmanager.backgroundColor
        property color gradColor1 : backgroundmanager.gradColor1
        property color gradColor2 : backgroundmanager.gradColor2
        property url imageUrl : backgroundmanager.imageUrl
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
}
