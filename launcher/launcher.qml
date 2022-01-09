import QtQuick 2.0
import QtQuick.Controls
import QtQuick.Layouts

//TODO
//an impression that there is other elements in the list
Item {
    width: 600; height: 100

    Component.onCompleted:
    {
        print("__platform.applicationList()",JSON.stringify(__platform.applicationList()))
        print("Screen.height",Screen.height)
        print("Screen.width",Screen.width)
        list.model = __platform.applicationList()

    }
    //    Connections
    //        {
    //            target: __platform
    //            onPackagesChanged: list.model = __platform.applicationList()
    //        }

    ListModel {
        id: appsModel
        property string language: "en"
        ListElement {
            name: "Apple"
            cost: 2.45
        }
        ListElement {
            name: "Orange"
            cost: 3.25
        }
        ListElement {
            name: "Banana"
            cost: 1.95
        }
    }

    ListView{
        id: list
        anchors.fill: parent
//        anchors.verticalCenter: parent.verticalCenter
//        anchors.verticalCenterOffset: parent.height/4
//        anchors.horizontalCenterOffset: -parent.width/20
//        anchors.horizontalCenter: parent.horizontalCenter
        focus: true
        clip: true
        spacing: 15
        orientation: ListView.Horizontal
        highlight: Rectangle
        {
            color: "#cc000000"
            border.width: 1
            border.color: "#cc666666"
            //radius: 20
        }
        highlightMoveDuration: 50

        Keys.onPressed:
            //print(__platform.is24HourFormat())
            (event)=>{
                switch(event.key)
                {
                    case Qt.Key_Enter:
                    case Qt.Key_Return:
                    //Qt.openUrlExternally("http://www.stackoverflow.com/");
                    //Qt.openUrlExternally("com.google.android.youtube.tv");

                    //__platform.launchApplication("com.google.android.youtube.tv")
                    __platform.launchApplication(model[currentIndex].packageName)
                    print(model[currentIndex].packageName)
                    print("Key_Return")//__platform.launchApplication(model[currentIndex].packageName)
                    event.accepted = true
                    break

                    case Qt.Key_Menu:
                    case Qt.Key_Back:
                    print("Key_Back")//__platform.pickWallpaper()
                    event.accepted = true
                    break
                }
            }

        delegate:
            Column {
            property bool isCurrent: ListView.isCurrentItem
            Rectangle{
                id: appBanner
                anchors.horizontalCenter: parent.horizontalCenter
                //radius: 20
                height: list.height * 0.8
                width: height * 1.7
                color: "grey"
                Text{
                    anchors.fill: parent
                    text: modelData.applicationName
                    wrapMode: Text.Wrap
                }
                Image {
                    anchors.fill: parent
                    source: "image://icon/" + modelData.packageName
                }
            }
            Text {
                visible: isCurrent? true: false
                horizontalAlignment: Text.AlignHCenter
                //verticalAlignment: Text.AlignVCenter
                anchors.horizontalCenter: parent.horizontalCenter
                width : appBanner.width
                height : list.height * 0.2
                text: modelData.applicationName
                font.pixelSize: width / 9
                color:"white"; style: Text.Outline
                styleColor: "black"
                wrapMode: Text.Wrap
            }
        }
    }

}
