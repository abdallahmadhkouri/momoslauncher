import QtQuick
import QtQuick.Controls

Window {
    id: window
    width: Screen.width
    height: Screen.height
    visible: true
    title: qsTr("Hello World")

    Loader{
        anchors.top: parent.top
        source: "digitalClock/digitalClock.qml"
        anchors.topMargin: 20
        anchors.horizontalCenter: parent.horizontalCenter
    }

    Loader{
        anchors.right: parent.right
        anchors.rightMargin: 30
        anchors.top: parent.top
        anchors.topMargin: 70
        source: "prayerTimes/prayerTimes.qml"
    }


    Loader{
        anchors.left: parent.left
        anchors.leftMargin: 30
        anchors.top: parent.top
        anchors.topMargin: 70
        source: "simpleWeather/simpleWeather.qml"
    }
}
