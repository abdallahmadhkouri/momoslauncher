import QtQuick
import QtQuick.Controls.Material

Rectangle {
    id: appHighlight
    z : -1
    color: hasFocus?  Material.primaryColor : Material.secondaryTextColor
    opacity: 0.5
    property bool hasFocus: false

    states: [
        State {
            name: "focused"
            when: hasFocus
            PropertyChanges {
                target: appHighlight
                opacity: 1.0
                scale: 1.1
            }
        },
        State {
            name: "unfocused"
            when: !hasFocus
            PropertyChanges {
                target: appHighlight
                opacity: 0.5
                scale: 1.0
            }
        }
    ]
    transitions: [
        Transition {
            from: "focused"
            to: "unfocused"
            reversible: true
            NumberAnimation {
                properties: "opacity, scale"
                duration: 250
                easing.type: Easing.InOutQuad
            }
        }
    ]
}
