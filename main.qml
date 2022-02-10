import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Particles
import widgets.digitalClock
import widgets.simpleWeather
import widgets.prayerTimes
import widgets.launcher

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

//    Item {
//        id: environment
//        width: parent.width; height: parent.height

//        // Let's draw the sky...
//        Rectangle {
//            anchors { left: parent.left; top: parent.top; right: parent.right; bottom: parent.verticalCenter }
//            //! [0]
//            gradient: Gradient {
//                GradientStop {
//                    position: 0.0
//                    SequentialAnimation on color {
//                        loops: Animation.Infinite
//                        ColorAnimation { from: "#14148c"; to: "#0E1533"; duration: 5000 }
//                        ColorAnimation { from: "#0E1533"; to: "#14148c"; duration: 5000 }
//                    }
//                }
//                GradientStop {
//                    position: 1.0
//                    SequentialAnimation on color {
//                        loops: Animation.Infinite
//                        ColorAnimation { from: "#14aaff"; to: "#437284"; duration: 5000 }
//                        ColorAnimation { from: "#437284"; to: "#14aaff"; duration: 5000 }
//                    }
//                }
//            }
//            //! [0]
//        }

//        // the sun, moon, and stars
//        Item {
//            width: parent.width; height: 2 * parent.height
//            NumberAnimation on rotation { from: 0; to: 360; duration: 10000; loops: Animation.Infinite }
//            Image {
//                source: "images/sun.png"; y: 10; anchors.horizontalCenter: parent.horizontalCenter
//                rotation: -3 * parent.rotation
//            }
//            Image {
//                source: "images/moon.png"; y: parent.height - 74; anchors.horizontalCenter: parent.horizontalCenter
//                rotation: -parent.rotation
//            }
//            ParticleSystem {
//                id: particlesystem
//                x: 0; y: parent.height/2
//                width: parent.width; height: parent.height/2
//                ImageParticle {
//                    source: "images/star.png"
//                    groups: ["star"]
//                    color: "#00333333"
//                    SequentialAnimation on opacity {
//                        loops: Animation.Infinite
//                        NumberAnimation { from: 0; to: 1; duration: 5000 }
//                        NumberAnimation { from: 1; to: 0; duration: 5000 }
//                    }
//                }
//                Emitter {
//                    group: "star"
//                    anchors.fill: parent
//                    emitRate: parent.width / 50
//                    lifeSpan: 5000
//                }
//            }
//        }

//        // ...and the ground.
//        Rectangle {
//            anchors { left: parent.left; top: parent.verticalCenter; right: parent.right; bottom: parent.bottom }
//            gradient: Gradient {
//                GradientStop {
//                    position: 0.0
//                    SequentialAnimation on color {
//                        loops: Animation.Infinite
//                        ColorAnimation { from: "#80c342"; to: "#001600"; duration: 5000 }
//                        ColorAnimation { from: "#001600"; to: "#80c342"; duration: 5000 }
//                    }
//                }
//                GradientStop { position: 1.0; color: "#006325" }
//            }
//        }
//    }

    Loader{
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
        anchors.right: parent.right
        anchors.rightMargin: 70
        anchors.top: parent.top
        anchors.topMargin: 95
//        source: "prayerTimes/prayerTimes.qml"
        source: "../widgets/prayerTimes/prayerTimes.qml"
        asynchronous: true
        visible: status == Loader.Ready
    }

    Loader{
        anchors.left: parent.left
        anchors.leftMargin: 85
        anchors.top: parent.top
        anchors.topMargin: 110
//        source: "simpleWeather/simpleWeather.qml"
        source: "../widgets/simpleWeather/simpleWeather.qml"
        asynchronous: true
        visible: status == Loader.Ready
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
