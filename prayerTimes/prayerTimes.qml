import QtQuick 2.0
import QtQuick.Controls
import QtQml
import QtQuick.Layouts
import "restService.js" as Service

//TODO: bug : minutes -1 in case of 04:0-1:01

Item {
    id: prayerTimes
    width: 150
    height: 200

    property string city : "montigny-le-bretonneux"
    property string country : "france"
    property var times: ["01:00", "02:00", "04:00", "05:00", "06:00", "07:00", "08:00"]

    property int fontSize : 15
    property int rowSpacing: width/11

    Column{
        spacing: -4
        anchors.fill: parent
        Row{
            spacing: rowSpacing
            Text {
                id: nextPrayerTime
                text: " "
                font.pixelSize: 23
                color:"white"; style: Text.Outline; styleColor: "black";
            }
            Text {
                id: nextPrayerTxt
                font.pixelSize: 23
                color:"white"; style: Text.Outline; styleColor: "black";
            }
        }

        Row{
            spacing: rowSpacing
            Text {
                id: fajrTime
                text: ":" //times[0]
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
                text:  ":" //times[1]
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
            calculateNextPrayer()
            //   checkAladhan()
        }
    }


    Component.onCompleted:
    {
        checkAladhan()
    }

    function calculateNextPrayer(){
//        var locale =  Qt.locale()
//        var dateTimeString = "22:25:00"
//        var  currentDate = Date.fromLocaleTimeString(locale, dateTimeString, "hh:mm:ss")
//        print("currentDate ::::: ", currentDate)
        //var currentDate = new Date()
        //var currentDate = nowDate.getHours() + ":" + nowDate.getMinutes() + ":" + nowDate.getSeconds()

        var currentDate = new Date()
        var i = 0
        for(i=0; i<times.length; i++){
            var paryerTimeHours = parseInt(times[i].split(":")[0])
            var paryerTimeMinutes = parseInt(times[i].split(":")[1])
            if( (paryerTimeHours*60)+paryerTimeMinutes > (currentDate.getHours()*60)+currentDate.getMinutes() )
                break;
        }

        var paryerTimeSeconds = 0
        if(i === 7) {
            i = 6
            paryerTimeSeconds = parseInt(times[i].split(":")[0]) * 60 * 60 + parseInt(times[i].split(":")[1]) * 60 + 60
            paryerTimeSeconds += 24 * 60 * 60

        } else {
            paryerTimeSeconds = parseInt(times[i].split(":")[0]) * 60 * 60 + parseInt(times[i].split(":")[1]) * 60 + 60
        }

        var nowSeconds = currentDate.getHours() * 60 * 60 + currentDate.getMinutes() * 60 + currentDate.getSeconds()

        var remainingHours = Math.floor((paryerTimeSeconds - nowSeconds)/60/60) % 24
        var remainingMinutes = (Math.floor((paryerTimeSeconds - nowSeconds)/60) % 60) -1
        var remainingSeconds = (paryerTimeSeconds - nowSeconds) % 60

        if(i === 6) {
            nextPrayerTime.text  = ""
        }
        else{
            nextPrayerTime.text = (remainingHours < 10 ? "0" : "") + remainingHours + ":"
                    + (remainingMinutes < 10 ? "0" : "") + remainingMinutes + ":"
                    + (remainingSeconds < 10 ? "0" : "") + remainingSeconds
        }



        //temporary, until we add tomorrow times feature
//        if(i === 6) {
//            print("lllllllll")
//            nextPrayerTxt.text = "aaaa"
//        }
//        else{
//            print("lllllllll")
            nextPrayerTxt.text = getVakitName(i)
//        }

    }

    function getVakitName(i){
        if (i === 0 ){
            return qsTr("الفجر بعد")
        } else if (i === 6){
            return qsTr("")
        } else if (i === 1){
            return qsTr("الشروق بعد")
        } else if (i === 2){
            return qsTr("الظهر بعد")
        } else if (i === 3){
            return qsTr("العصر بعد")
        } else if (i === 4){
            return qsTr("المغرب بعد")
        } else if (i === 5){
            return qsTr("العشاء بعد")
        }
    }

    function checkAladhan(){
        Service.aladhanRequest(city, country, function(response) {
            //print('handle Aladhan response:' + JSON.stringify(response))
            times[0] = response["data"]["timings"]["Fajr"]
            times[1] = response["data"]["timings"]["Sunrise"]
            times[2] = response["data"]["timings"]["Dhuhr"]
            times[3] = response["data"]["timings"]["Asr"]
            times[4] = response["data"]["timings"]["Maghrib"]
            times[5] = response["data"]["timings"]["Isha"]

            fajrTime.text = times[0] //response["data"]["timings"]["Fajr"]
            sunriseTime.text = times[1] //response["data"]["timings"]["Sunrise"]
            dhuhrTime.text = times[2]//response["data"]["timings"]["Dhuhr"]
            asrTime.text = times[3]//response["data"]["timings"]["Asr"]
            maghribTime.text = times[4]//response["data"]["timings"]["Maghrib"]
            ishaTime.text = times[5]//response["data"]["timings"]["Isha"]
            //message.text = response.value
        })
    }

    function checkPrayertimes(){
        Service.prayertimesRequest(city, function(response) {
            //print('handle prayertimesToday response:' + JSON.stringify(response))
            times[0] = response["results"]["datetime"][0]["times"]["Fajr"]
            times[1] = response["results"]["datetime"][0]["times"]["Sunrise"]
            times[2] = response["results"]["datetime"][0]["times"]["Dhuhr"]
            times[3] = response["results"]["datetime"][0]["times"]["Asr"]
            times[4] = response["results"]["datetime"][0]["times"]["Maghrib"]
            times[5] = response["results"]["datetime"][0]["times"]["Isha"]

            fajrTime.text = times[0] //response["results"]["datetime"][0]["times"]["Fajr"]
            sunriseTime.text = times[1] //response["results"]["datetime"][0]["times"]["Sunrise"]
            dhuhrTime.text = times[2]//response["results"]["datetime"][0]["times"]["Dhuhr"]
            asrTime.text = times[3]//response["results"]["datetime"][0]["times"]["Asr"]
            maghribTime.text = times[4]//response["results"]["datetime"][0]["times"]["Maghrib"]
            ishaTime.text = times[5]//response["results"]["datetime"][0]["times"]["Isha"]
            //message.text = response.value
        })
    }
}
