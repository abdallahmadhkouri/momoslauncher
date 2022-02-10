import QtQuick 2.0
import QtQuick.Controls
import QtQml
import QtQuick.Layouts
import "restService.js" as Service

Item {
    id: digitalClock
//    width: 400
//    height: 200
    property string city : "montigny-le-bretonneux"

    readonly property var currentWeather: weatherModel[weatherList.currentIndex]
    property var weatherModel: []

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


    Timer {
        id: updateModelTimer
        running: true
        interval: 300
        onTriggered: updateCity(city)
    }
    function updateCity(city) {
         print("saif",weatherModel)
        Service.getForecast(city)
        .then(data => weatherModel = data.list)
        .catch(error => console.error(error.code, error.msg))


    }


            Row {
                Layout.alignment: Qt.AlignHCenter
                spacing: 100

                Column {
                    spacing: 30

                    Label {
                        font.pixelSize: 30
                        //text: currentWeather.weather[0].main
                    }

                    Image {
                        width: 100
                        height: 100
                        smooth: true
                        fillMode: Image.PreserveAspectFit
                        //source: Service.getIconUrl(currentWeather.weather[0].icon)
                    }

                    Label {
                        font.pixelSize: 30
                        //text: SDK.temperatureToString(currentWeather.temp.day)
                    }
                }

                Column {
                    spacing: 30

                    Label {
                        font.pixelSize: 30
                        //text: qsTr("Humidity") + `: ${currentWeather.humidity} %`
                    }

                    Label {
                        font.pixelSize: 30
                        //text: qsTr("Wind") + `: ${currentWeather.speed} km/h`
                    }
                }
            }

        ListView {
            id: weatherList
            Layout.fillWidth: true
            Layout.preferredHeight: contentItem.childrenRect.height

            orientation: Qt.Horizontal

            highlightFollowsCurrentItem: true
            highlightMoveDuration: 250
            highlight: Rectangle { visible: weatherList.activeFocus; color: Material.accent }

            model: weatherModel

            Keys.onUpPressed: { cityList.decrementCurrentIndex(); cityList.focus = true }
            Keys.onDownPressed: { cityList.incrementCurrentIndex(); cityList.focus = true }

            delegate: ColumnLayout {
                readonly property var weather: modelData.weather[0]
                readonly property var temp: modelData.temp
                readonly property int timestamp: modelData.dt

                width: weatherList.width / 7
                spacing: 80

                Label {
                    font.pixelSize: 26
                    text: SDK.timpestampToDay(timestamp)
                    Layout.alignment: Qt.AlignHCenter
                }

                Image {
                    source: Service.getIconUrl(weather.icon)
                    Layout.alignment: Qt.AlignHCenter
                }

                Label {
                    font.pixelSize: 26
                    text: SDK.temperatureToString(temp.day)
                    Layout.alignment: Qt.AlignHCenter
                }
            }
        }
    }
