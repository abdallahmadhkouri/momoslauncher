import QtQuick
import QtQuick.Controls.Material

Button {
    id: momosButton

    property int textSize: 15

    Material.elevation: {
        if (momosButton.pressed)
            return Material.LowElevation;
        if (momosButton.activeFocus)
            return Material.MediumElevation;
        else
            return Material.FlatElevation;
    }
    highlighted: activeFocus

    //    background: Rectangle {
    //        color: {
    //            if (!parent.enabled) return "#D3D3D3";
    //            return parent.activeFocus ? "#447788" : "#778877";
    //        }
    //        border.color: "darkslategray"
    //        border.width: momosButton.activeFocus ? 2 : 0
    //        radius: 25

    //        SequentialAnimation on color {
    //            loops: Animation.Infinite
    //            running: momosButton.activeFocus

    //            ColorAnimation {
    //                from: "#447788"
    //                to: "#778877"
    //                duration: 1000
    //            }
    //            ColorAnimation {
    //                from: "#778877"
    //                to: "#447788"
    //                duration: 1000
    //            }
    //        }
    //    }

    contentItem: Text {
        id: txt

        color: {
            if (!parent.enabled)
                return "#808080";
            else
                return Material.primaryTextColor;
            //            return parent.activeFocus ? "white" : "black";
        }
        font.pixelSize: parent.textSize
        //        font.bold: true
        horizontalAlignment: Text.AlignHCenter
        text: parent.text
        verticalAlignment: Text.AlignVCenter
    }
}
