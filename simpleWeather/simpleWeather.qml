import QtQuick 2.0
import QtQuick.Controls
import QtQml
import "restService.js" as Service

Item {
    id: digitalClock
//    width: 400
//    height: 200
    property string city : "montigny-le-bretonneux"

    Text {
        id: weatherTemp
        text: "-"
        font.pixelSize: 50
        anchors.centerIn: parent
        color:"white"; style: Text.Outline; styleColor: "black";
    }
    Text {
        id: weatherDescription
        anchors.top: weatherTemp.bottom
        anchors.horizontalCenter: weatherTemp.horizontalCenter
        anchors.horizontalCenterOffset: -14
        text: "-"
        font.pixelSize: 18
        color:"white"; style: Text.Outline; styleColor: "black";

        //anchors.verticalCenter: parent.verticalCenter
    }
    Image {
        id: img
        anchors.left: weatherDescription.right
        anchors.verticalCenter: weatherDescription.verticalCenter
        width:50
        height:50
    }

    Component.onCompleted:
    Service.requestWeather(city, function(response) {
        //print('handle weather response:' + JSON.stringify(response))
        weatherTemp.text = parseInt(response["main"]["temp"]) + "°c"
        weatherDescription.text = response["weather"][0]["description"]
        img.source = "http://openweathermap.org/img/w/" + response["weather"][0]["icon"] + ".png"        
    })

}
