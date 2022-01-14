import QtQuick 2.0
import QtQuick.Controls
import QtQml

Item {
    id: digitalClock
    width: 400
    height: 200
//    anchors.right: parent.right
//    anchors.top: parent.top
//    anchors.rightMargin: 200
//    anchors.topMargin: 100

    Text {
        id: timeText
        text: "time"
        font.pixelSize: 25
        color: "white"
        style: Text.Outline; styleColor: "black";
    }

    Text {
        id: dateText
        text: "date"
        anchors.top: timeText.bottom
        font.pixelSize: 14
        color: "white"
        style: Text.Outline; styleColor: "black";
        anchors.horizontalCenter: timeText.horizontalCenter
    }

    Timer {
        id: timeUpdater
        interval: 1000
        running: true
        repeat: true
        property var locale: Qt.locale()
        property date currentDate: new Date()
        property string timeString
        property string dateString

        onTriggered: {
            currentDate = new Date()
            timeString = currentDate.toLocaleTimeString(locale, Locale.ShortFormat);
            dateString = currentDate.toLocaleDateString();
            //                    print(Date.fromLocaleTimeString(locale, timeString, Locale.ShortFormat));
            //                    print(Date.fromLocaleDateString(dateString));
            timeText.text = timeString
            dateText.text = dateString
            //dateTimeTxt = Date.fromLocaleTimeString(locale, timeString, Locale.ShortFormat) + "----" + Date.fromLocaleDateString(dateString)
        }
    }
}
