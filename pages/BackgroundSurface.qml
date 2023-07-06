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

    //    onGradColor1Changed: imgfadeInAnim.start()
    onGradColor2Changed: imgfadeInAnim.start()
    onImgSourceChanged: imgfadeInAnim.start()

    Loader {
        id: backgroundLoader
        anchors.fill: parent
        sourceComponent: surface.backgroundType === 0 ? colorComponent :
                                                        surface.backgroundType === 1 ? imageComponent :
                                                                                       surface.backgroundType === 2 ? shaderComponent : colorComponent
    }

    // Color component
    Component {
        id: colorComponent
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
        }
    }

    // Image component
    Component {
        id: imageComponent
        Image {
            id: img
            anchors.fill: parent
            source: surface.imageUrl
            fillMode: Image.PreserveAspectCrop
        }
    }

    // Shader component
    Component {
        id: shaderComponent
        Item {
            anchors.fill: parent

            ShaderEffect {
                anchors.fill: parent
                property color color1: dynamicBackground.color1
                property color color2: dynamicBackground.color2
                fragmentShader: dynamicBackground.shaderEffectSource
            }
        }
    }

    NumberAnimation {
        id: imgfadeInAnim
        target: backgroundLoader
        property: "opacity"
        from: 0
        to: 1
        duration: 600
        easing.type: Easing.InOutQuad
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
