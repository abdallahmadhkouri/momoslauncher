import QtQuick 2.0
import QtQuick.Controls
import QtQml
import QtQuick.Layouts
import "restService.js" as Service

Item {
    id: prayerTimes
    width: 150
    height: 200

    property string city : "montigny-le-bretonneux"
    property string country : "france"
    property int fontSize : 17
    property int rowSpacing: width/7

    Column{
//        spacing: 9
        anchors.fill: parent

        Row{
            spacing: rowSpacing
            Text {
                id: fajrTime
                text: "10:00"
                font.pixelSize: fontSize
                color:"white"; style: Text.Outline; styleColor: "black";
            }
            Text {
                id: fajrTxt
                text: "الفجر"
                font.pixelSize: fontSize
                color:"white"; style: Text.Outline; styleColor: "black";
            }
        }
        Row{
            spacing: rowSpacing
            Text {
                id: sunriseTime
                text: "10:00"
                font.pixelSize: fontSize
                color:"white"; style: Text.Outline; styleColor: "black";
            }
            Text {
                id: sunriseTxt
                text: "الشروق"
                font.pixelSize: fontSize
                color:"white"; style: Text.Outline; styleColor: "black";
            }
        }
        Row{
            spacing: rowSpacing
            Text {
                id: dhuhrTime
                text: ":"
                font.pixelSize: fontSize
                color:"white"; style: Text.Outline; styleColor: "black";
            }
            Text {
                id: dhuhrTxt
                text: "الظهر"
                font.pixelSize: fontSize
                color:"white"; style: Text.Outline; styleColor: "black";
            }
        }
        Row{
            spacing: rowSpacing
            Text {
                id: asrTime
                text: ":"
                font.pixelSize: fontSize
                color:"white"; style: Text.Outline; styleColor: "black";
            }
            Text {
                id: asrTxt
                text: "العصر"
                font.pixelSize: fontSize
                color:"white"; style: Text.Outline; styleColor: "black";
            }
        }
        Row{
            spacing: rowSpacing
            Text {
                id: maghribTime
                text: ":"
                font.pixelSize: fontSize
                color:"white"; style: Text.Outline; styleColor: "black";
            }
            Text {
                id: maghribTxt
                text: "المغرب"
                font.pixelSize: fontSize
                color:"white"; style: Text.Outline; styleColor: "black";
            }
        }
        Row{
            spacing: rowSpacing
            Text {
                id: ishaTime
                text: ":"
                font.pixelSize: fontSize
                color:"white"; style: Text.Outline; styleColor: "black";
            }
            Text {
                id: ishaTxt
                text: "العشاء"
                font.pixelSize: fontSize
                color:"white"; style: Text.Outline; styleColor: "black";
            }
        }
    }

    Timer {
        id: timeUpdater
        interval: 1000
        running: true
        repeat: true

        onTriggered: {
         //   checkAladhan()
        }
    }


    Component.onCompleted:
    {
        checkAladhan()
    }

    function checkAladhan(){
        Service.aladhanRequest(city, country, function(response) {
            //print('handle Aladhan response:' + JSON.stringify(response))
            fajrTime.text = response["data"]["timings"]["Fajr"]
            sunriseTime.text = response["data"]["timings"]["Sunrise"]
            dhuhrTime.text = response["data"]["timings"]["Dhuhr"]
            asrTime.text = response["data"]["timings"]["Asr"]
            maghribTime.text = response["data"]["timings"]["Maghrib"]
            ishaTime.text = response["data"]["timings"]["Isha"]
            //message.text = response.value
        })
    }

    function checkPrayertimes(){
        Service.prayertimesRequest(city, function(response) {
            //print('handle prayertimesToday response:' + JSON.stringify(response))
            fajrTime.text = response["results"]["datetime"][0]["times"]["Fajr"]
            sunriseTime.text = response["results"]["datetime"][0]["times"]["Sunrise"]
            dhuhrTime.text = response["results"]["datetime"][0]["times"]["Dhuhr"]
            asrTime.text = response["results"]["datetime"][0]["times"]["Asr"]
            maghribTime.text = response["results"]["datetime"][0]["times"]["Maghrib"]
            ishaTime.text = response["results"]["datetime"][0]["times"]["Isha"]
            //message.text = response.value
        })
    }
}
