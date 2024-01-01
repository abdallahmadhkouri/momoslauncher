import QtQuick
import QtQuick.Controls.Material

Rectangle {
    id: appHighlight

    property bool hasFocus: false

    color: hasFocus ? Material.primaryColor : Material.secondaryTextColor
    opacity: 0.5
    z: -1

    states: [
        State {
            name: "focused"
            when: appHighlight.hasFocus

            PropertyChanges {
                opacity: 1.0
                scale: 1.1
                target: appHighlight
            }
        },
        State {
            name: "unfocused"
            when: !appHighlight.hasFocus

            PropertyChanges {
                opacity: 0.5
                scale: 1.0
                target: appHighlight
            }
        }
    ]
    transitions: [
        Transition {
            from: "focused"
            reversible: true
            to: "unfocused"

            NumberAnimation {
                duration: 250
                easing.type: Easing.InOutQuad
                properties: "opacity, scale"
            }
        }
    ]
}
