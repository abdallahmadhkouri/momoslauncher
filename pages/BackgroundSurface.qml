import QtQuick 2.0
import QtQuick.Controls
import QtQml
import QtCore

Item {
    id: surface
    property int backgroundType
    property color backgroundColor
    property color gradColor1
    property color gradColor2
    property url imageUrl
    property string imgAuthor
    property string imgSource

    Rectangle {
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
            anchors.fill: parent
            source: surface.imageUrl
            visible: surface.backgroundType === 1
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
    }
}
