import QtQuick

Rectangle {
    color: focus ? "white" : "transparent"
    radius: 4
    opacity: focus ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 200
                easing.type: Easing.InOutQuad
            }
        }
}
