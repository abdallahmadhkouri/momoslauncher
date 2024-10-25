import QtQuick
import QtQuick.Controls.Material
import QtQuick.Effects

Rectangle {
    id: root

    property color iconColor
    property string iconTxt
    property url iconUrl
    property int labelsSize: 16

    // color: focus ? "white" : "transparent"
    color: "transparent"

    // Text {
    //     id: settingsIcon

    //     anchors.centerIn: parent
    //     color: _appSettings.focus ? "black" : "lightgrey"
    //     font.family: Mdi.mdiFont.name
    //     font.pixelSize: 30
    //     style: _appSettings.focus ? Text.Normal : Text.Outline
    //     styleColor: "black"
    //     text: Mdi.tune
    //     textFormat: Text.RichText
    // }
    onFocusChanged: txt.opacity = focus ? 1 : 0

    // MultiEffect {
    //     id: effct

    //     anchors.fill: icn
    //     shadowBlur: 0.5 // Change this to the amount of blur you want for the shadow
    //     shadowColor: "black" // Change this to the color you want for the shadow
    //     shadowEnabled: true
    //     shadowHorizontalOffset: 2 // Change this to the horizontal offset you want for the shadow
    //     shadowOpacity: 0.9 // Change this to the opacity you want for the shadow

    //     shadowVerticalOffset: 2 // Change this to the vertical offset you want for the shadow
    //     source: icn
    //     // visible: icn.color !== "#000000"
    // }
    // IconImage {
    //     id: icn

    //     anchors.centerIn: parent
    //     asynchronous: true
    //     color: root.iconColor //parent.focus ? "black" : "lightgrey"//Material.primaryTextColor
    //     source: root.iconUrl
    // }
    Text {
        id: txt

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom
        anchors.topMargin: 5
        color: "white"
        font.pixelSize: root.labelsSize
        opacity: 0
        style: Text.Outline
        styleColor: "black"
        text: root.iconTxt

        Behavior on opacity {
            NumberAnimation {
                duration: 200
                easing.type: Easing.InOutQuad
            }
        }

        Component.onCompleted: opacity = root.focus ? 1 : 0
    }
    Rectangle {
        anchors.fill: parent
        color: "white"
        opacity: parent.focus ? 0.4 : 0
        radius: 8
        scale: parent.focus ? 1.2 : 1
        z: -2

        Behavior on opacity {
            NumberAnimation {
                duration: 200
                easing.type: Easing.InOutQuad
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 200
                easing.type: Easing.InOutQuad
            }
        }
    }
}
