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
}
