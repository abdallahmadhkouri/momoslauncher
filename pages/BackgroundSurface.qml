import QtQuick 2.0
import QtQuick.Controls
import QtQml
import QtCore
//import QtQuick.Effects


Item {
    id: surface
    property int backgroundType
    property color backgroundColor
    property color gradColor1
    property color gradColor2
    property url imageUrl
    property string imgAuthor
    property string imgSource
//    property alias effect : effect
    onGradColor1Changed: imgfadeInAnim.start()
    onGradColor2Changed: imgfadeInAnim.start()

    Rectangle {
        id:  rec
        anchors.fill: parent
        gradient: Gradient {
            GradientStop {
                position: 0.0
                color: surface.gradColor1
            }
            GradientStop {
                position: 1.0
                color: surface.gradColor2
            }
        }

        Image {
            id: img
            anchors.fill: parent
            source: surface.imageUrl
            visible: surface.backgroundType === 1
//            Component.onCompleted: print("--------------source--", source,"--")
            onSourceChanged: imgfadeInAnim.start()

            Text {
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                text: "@Author: " + imgSource + "/" + imgAuthor
                font.pixelSize: 7
                color: "grey"
                style: Text.Outline
                styleColor: "black"
            }
        }

        NumberAnimation {
            id: imgfadeInAnim
            target: rec
            property: "opacity"
            from: 0
            to: 1
            duration: 600
            easing.type: Easing.InOutQuad
        }

//        MultiEffect {
//            id: effect
//            visible: false //stepper.opened()? true: false
//            source: img
//            anchors.fill: img
//            //        saturation: -1.0
////            brightness: 0.4
//            saturation: 0.2
//            blurEnabled: true
//            blurMax: 64
//            blur: 1.0
//        }
    }
}
