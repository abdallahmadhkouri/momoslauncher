import QtQuick 2.0
import QtQuick.Controls
import QtQml
import QtCore

import momos
import momos.services
import momos.utils
Item {
    id: surface
    property int backgroundType
    property color backgroundColor
    property color gradColor1 : "black"
    property color gradColor2 : "black"
    property url imageUrl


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
            id: name
            anchors.fill: parent
            source: surface.imageUrl
            visible: surface.backgroundType == 1
        }
    }


}
