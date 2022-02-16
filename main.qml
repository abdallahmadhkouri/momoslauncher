import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Particles
import widgets.digitalClock
import widgets.simpleWeather
import widgets.prayerTimes
import widgets.launcher

//TODO
//an impression that there is other elements in the list
//bug: elements in larger list (close button decaled)

//Cleaner code (to sha
//
Window {
    id: window
    width: Screen.width
    height: Screen.height
    visible: true
    title: qsTr("Hello World")

    property string city : "montigny-le-bretonneux"
    property string country : "france"

    Image {
        id: background
        anchors.fill: parent
        source: "images/background.jpg"
    }

    Text{
        text: city
        anchors.top: parent.top
        anchors.topMargin: 70
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: -6
        font.pixelSize: 17
        color: "white"
        style: Text.Outline; styleColor: "black";
    }

    Loader{
        id: digitalClockLdr
        anchors.top: parent.top
//        source: "digitalClock/digitalClock.qml"
        source: "../widgets/digitalClock/digitalClock.qml"
        anchors.topMargin: 12
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.horizontalCenterOffset: 145
        asynchronous: true
        visible: status == Loader.Ready
    }

    Loader{
        id: prayerTimesLdr
        anchors.right: parent.right
        anchors.rightMargin: 70
        anchors.top: parent.top
        anchors.topMargin: 95
        //        source: "prayerTimes/prayerTimes.qml"
        source: "../widgets/prayerTimes/prayerTimes.qml"
        asynchronous: true
        visible: status == Loader.Ready
        onLoaded: {
            if (prayerTimesLdr.status == Loader.Ready)
            {
                prayerTimesLdr.item.city = city
                prayerTimesLdr.item.country = country
            }
        }
    }

    Loader{
        id: simpleWeatherLdr
        anchors.left: parent.left
        anchors.leftMargin: 85
        anchors.top: parent.top
        anchors.topMargin: 110
//        source: "simpleWeather/simpleWeather.qml"
        source: "../widgets/simpleWeather/simpleWeather.qml"
        asynchronous: true
        visible: status == Loader.Ready
        onLoaded: {
            if (simpleWeatherLdr.status == Loader.Ready)
            {
                simpleWeatherLdr.item.city = city
            }
        }
    }

//    Loader{
//        anchors.left: parent.left
//        anchors.leftMargin: 85
//        anchors.top: parent.top
//        anchors.topMargin: 110
//        source: "weekWeather/weekWeather.qml"
//        asynchronous: true
//        visible: status == Loader.Ready
//    }


    Loader{
        anchors.left: parent.left
        anchors.leftMargin: 60
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 50
        width: 600; height: 400
//        source: Qt.platform.os === "android"? "launcher/launcher.qml" : ""
        source: Qt.platform.os === "android"? "../widgets/launcher/launcher.qml" : ""
        focus: true
        asynchronous: true
        visible: status == Loader.Ready
    }


}

/*##^##
Designer {
    D{i:0;formeditorZoom:0.25}D{i:1}
}
##^##*/
