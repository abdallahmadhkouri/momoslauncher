import QtQuick 2.0
import QtQuick.Controls.Material
import QtQml
import QtCore

//import QtQuick.Effects

Item {
    id: surface

    property int backgroundType
    property color gradColor1
    property color gradColor2
    property url imageUrl
    property string imgAuthor
    property string imgSource

    // Living scene (backgroundType 3) — the procedural landscape. Coordinates come from the
    // launcher's chosen city, so sunset is the user's sunset, not the server's.
    property real sceneLat: 35.0
    property real sceneLon: 9.0
    property string sceneConditions: "clear"
    property int sceneQuality: 1

    //    onGradColor1Changed: imgfadeInAnim.start()
    onGradColor2Changed: imgfadeInAnim.start()
    onImgSourceChanged: imgfadeInAnim.start()

    Loader {
        id: backgroundLoader

        anchors.fill: parent
        sourceComponent: surface.backgroundType === 0 ? colorComponent
                       : surface.backgroundType === 1 ? imageComponent
                       : surface.backgroundType === 2 ? shaderComponent
                       : surface.backgroundType === 3 ? livingComponent
                       : colorComponent
    }

    // Color component
    Component {
        id: colorComponent

        Rectangle {
            anchors.fill: parent

            gradient: Gradient {
                GradientStop {
                    color: surface.gradColor1
                    position: 0.0
                }
                GradientStop {
                    color: surface.gradColor2
                    position: 1.0
                }
            }
        }
    }

    // Image component
    Component {
        id: imageComponent

        Image {
            id: img

            anchors.fill: parent
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            source: surface.imageUrl
        }
    }

    // Shader component
    Component {
        id: shaderComponent

        Item {
            anchors.fill: parent

            ShaderEffect {
                property color color1: dynamicBackground.color1
                property color color2: dynamicBackground.color2

                anchors.fill: parent
                fragmentShader: dynamicBackground.shaderEffectSource
            }
        }
    }
    // Living landscape
    Component {
        id: livingComponent

        LivingScene {
            anchors.fill: parent
            conditions: surface.sceneConditions
            lat: surface.sceneLat
            lon: surface.sceneLon
            quality: surface.sceneQuality
        }
    }

    NumberAnimation {
        id: imgfadeInAnim

        duration: 600
        easing.type: Easing.InOutQuad
        from: 0
        property: "opacity"
        target: backgroundLoader
        to: 1
    }

    //        //        MultiEffect {
    //        //            id: effect
    //        //            visible: false //stepper.opened()? true: false
    //        //            source: img
    //        //            anchors.fill: img
    //        //            //        saturation: -1.0
    //        ////            brightness: 0.4
    //        //            saturation: 0.2
    //        //            blurEnabled: true
    //        //            blurMax: 64
    //        //            blur: 1.0
    //        //        }
    //    }
}
