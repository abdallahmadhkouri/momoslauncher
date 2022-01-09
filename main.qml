import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

//Cleaner code (to sha
//
Window {
    id: window
    width: Screen.width
    height: Screen.height
    visible: true
    title: qsTr("Hello World")
    Image {
        id: background
        anchors.fill: parent
        source: "images/background.jpg"
    }

    Loader{
        anchors.top: parent.top
        source: "digitalClock/digitalClock.qml"
        anchors.topMargin: 20
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: 130
        asynchronous: true
        visible: status == Loader.Ready
    }

    Loader{
        anchors.right: parent.right
        anchors.rightMargin: 5
        anchors.top: parent.top
        anchors.topMargin: 110
        source: "prayerTimes/prayerTimes.qml"
        asynchronous: true
        visible: status == Loader.Ready
    }

    Loader{
        anchors.left: parent.left
        anchors.leftMargin: 100
        anchors.top: parent.top
        anchors.topMargin: 130
        source: "simpleWeather/simpleWeather.qml"
        asynchronous: true
        visible: status == Loader.Ready
    }

//    Loader{
//        anchors.left: parent.left
//        anchors.leftMargin: 60
//        anchors.bottom: parent.bottom
//        anchors.bottomMargin: 50
//        height: 70
//        width: 350
//        source: "launcher/launcher.qml"
//        focus: true
//        asynchronous: true
//        visible: status == Loader.Ready
//    }

}

/*##^##
Designer {
    D{i:0;formeditorZoom:0.25}D{i:1}
}
##^##*/
