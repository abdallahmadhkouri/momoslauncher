import QtQuick
import QtQuick.Controls

Button {
    id: momosButton
    property int textSize : 15

    background: Rectangle {
        color: {
            if (!parent.enabled) return "#D3D3D3";
            return parent.activeFocus ? "#447788" : "#778877";
        }
        border.color: "darkslategray"
        border.width: momosButton.activeFocus ? 2 : 0
        radius: 10

        SequentialAnimation on color {
            loops: Animation.Infinite
            running: momosButton.activeFocus

            ColorAnimation {
                from: "#447788"
                to: "#778877"
                duration: 1000
            }
            ColorAnimation {
                from: "#778877"
                to: "#447788"
                duration: 1000
            }
        }
    }
    contentItem: Text {
        id: txt
        color: {
            if (!parent.enabled) return "#808080";
            return parent.activeFocus ? "white" : "black";
        }
        text: parent.text
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.pixelSize: parent.textSize
//        font.bold: true
    }
}
