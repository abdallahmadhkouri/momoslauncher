import QtQuick 2.0
import QtQuick.Controls
import QtQml
import "restService.js" as Service

Item {
    id: prayerTimes
    width: 400
    height: 200

    property string city : "montigny-le-bretonneux"
    property string country : "france"
    property int fontSize : 28

    ListModel {
        id: model
    }

    Row{
        spacing: 44
        Column{
            Text {
                id: fajrTxt
                text: "Fajr"
                font.pixelSize: fontSize
            }
            Text {
                id: sunriseTxt
                text: "Sunrise"
                font.pixelSize: fontSize
            }
            Text {
                id: dhuhrTxt
                text: "Dhuhr"
                font.pixelSize: fontSize
            }
            Text {
                id: asrTxt
                text: "Asr"
                font.pixelSize: fontSize
            }
            Text {
                id: maghribTxt
                text: "Maghrib"
                font.pixelSize: fontSize
            }
            Text {
                id: ishaTxt
                text: "Isha"
                font.pixelSize: fontSize
            }
        }
        Column{
            Text {
                id: fajrTime
                text: "10:00"
                font.pixelSize: fontSize
                //horizontalAlignment: Text.AlignRight
            }
            Text {
                id: sunriseTime
                text: "10:00"
                font.pixelSize: fontSize
                //horizontalAlignment: Text.AlignRight
            }
            Text {
                id: dhuhrTime
                text: ":"
                font.pixelSize: fontSize
            }
            Text {
                id: asrTime
                text: ":"
                font.pixelSize: fontSize
            }
            Text {
                id: maghribTime
                text: ":"
                font.pixelSize: fontSize
            }
            Text {
                id: ishaTime
                text: ":"
                font.pixelSize: fontSize
            }
        }
    }



    Timer {
        id: timeUpdater
        interval: 1000
        running: true
        repeat: true

        onTriggered: {
            checkAladhan()
        }
    }


    Component.onCompleted:
    {
        checkAladhan()
    }

    function checkAladhan(){
        Service.aladhanRequest(city, country, function(response) {
            print('handle Aladhan response:' + JSON.stringify(response))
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
            print('handle prayertimesToday response:' + JSON.stringify(response))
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
