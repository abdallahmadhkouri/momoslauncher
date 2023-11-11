import QtQuick

Rectangle {
    color: focus ? "white" : "transparent"
    opacity: focus ? 1 : 0
    radius: 4

    Behavior on opacity {
        NumberAnimation {
            duration: 200
            easing.type: Easing.InOutQuad
        }
    }
}
