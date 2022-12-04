import QtQuick
import QtQuick.Controls

Window {
    id: window
    width: Qt.platform.os.toString() === "android" ? Screen.width : 900
    height: Qt.platform.os.toString() === "android" ? Screen.height : 600
    visible: true
    color: "steelblue"
    title: qsTr("ATV Launcher")
}
