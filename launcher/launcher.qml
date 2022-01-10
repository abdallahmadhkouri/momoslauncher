import QtQuick 2.0
import QtQuick.Controls
import QtQuick.Layouts

//TODO
//an impression that there is other elements in the list
Item {
    id: root
    width: 600; height: 400

    //property var appsModel: [{"applicationName":"YouTube","packageName":"com.google.android.youtube.tv"},{"applicationName":"Jellyfin","packageName":"org.jellyfin.androidtv"},{"applicationName":"Downloader","packageName":"com.esaba.downloader"},{"applicationName":"appmomosLauncher","packageName":"com.momoslab.momosLauncher"},{"applicationName":"Play Store","packageName":"com.android.vending"},{"applicationName":"Plex","packageName":"com.plexapp.android"},{"applicationName":"Android TV Remote Service","packageName":"com.google.android.tv.remote.service"}]
    property var appsModel:[{"applicationName":"","packageName":"plus"}]
    property var allAppsModel

    Component.onCompleted:
    {
        print("__platform.applicationList()",JSON.stringify(__platform.applicationList()))
        print("Screen.height",Screen.height)
        print("Screen.width",Screen.width)
        //list.model = appsModel//__platform.applicationList()

    }
    //    Connections
    //        {
    //            target: __platform
    //            onPackagesChanged: list.model = __platform.applicationList()
    //        }



    //    ListModel {
    //        id: appsModel
    //        property string language: "en"
    //        ListElement {
    //            applicationName: "Jellyfin"
    //            packageName: "org.jellyfin.androidtv"
    //        }
    //        ListElement {
    //            applicationName: "Downloader"
    //            packageName: "com.esaba.downloader"
    //        }
    //        ListElement {
    //            applicationName: "Play Store"
    //            packageName: "com.android.vending"
    //        }
    //    }



//    Column {
//        id : appDelegate
//        property bool isCurrent: ListView.isCurrentItem
//        width: root.width/5
//        height: root.height/5
//        Rectangle{
//            id: appBanner2
//            anchors.horizontalCenter: parent.horizontalCenter
//            //radius: 20
//            height:  parent.height//root.height * 0.2
//            width: height * 1.7
//            color: "grey"
//            Text{
//                anchors.fill: parent
//                text: modelData.applicationName
//                wrapMode: Text.Wrap
//            }
//            Image {
//                anchors.fill: parent
//                source: "image://icon/" + modelData.packageName
//            }
//        }
//        Text {
//            visible: isCurrent? true: false
//            horizontalAlignment: Text.AlignHCenter
//            //verticalAlignment: Text.AlignVCenter
//            anchors.horizontalCenter: parent.horizontalCenter
//            width : appBanner2.width
//            height : list.height * 0.2
//            text: modelData.applicationName
//            font.pixelSize: width / 9
//            color:"white"; style: Text.Outline
//            styleColor: "black"
//            wrapMode: Text.Wrap
//        }
//    }

    ListView{
        id: list
        //anchors.fill: parent
        height: parent.height * 0.2
        width: parent.width
        anchors.left: parent.left
        anchors.bottom: parent.bottom

        model: appsModel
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
                    print(appsModel[currentIndex].packageName)
                    if (appsModel[currentIndex].packageName === "plus")
                    {
                        allAppsModel = __platform.applicationList()
                        addingList.model = allAppsModel
                        addingList.visible = true
                        addingList.focus = true
                        event.accepted = true
                    }
                    else
                    {
                        __platform.launchApplication(appsModel[currentIndex].packageName)
                        event.accepted = true
                    }

                    break

                    case Qt.Key_Menu:
                    case Qt.Key_Back:
                    print("Key_Back")//__platform.pickWallpaper()
                    event.accepted = true
                    break
                }
            }

        delegate:     Column {
            //id : appDelegate
            property bool isCurrent: ListView.isCurrentItem
            Rectangle{
                id: appBanner
                anchors.horizontalCenter: parent.horizontalCenter
                //radius: 20
                height: list.height * 0.8
                width: height * 1.7
                color: "grey"
                Text{
                    anchors.centerIn: parent
                    text: modelData.packageName === "plus"? "+" : modelData.applicationName
                    font.pixelSize: modelData.packageName === "plus"? 80 : 10
//                    horizontalAlignment : Text.AlignHCente
//                    verticalAlignment :

                    wrapMode: Text.Wrap
                }
                Image {
                    anchors.fill: parent
                    source: modelData.packageName === "plus" ? "images/plus.png"
                                                             : "image://icon/" + modelData.packageName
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



    ListView{
        id: addingList
        visible: false
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: root.height
        width: root.width /6
        //model: __platform.applicationList()
        focus: false
        clip: true
        spacing: 15
        orientation: ListView.Vertical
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
                    //list.model.push({"applicationName":"+","packageName":"plus"})
                    appsModel.splice(appsModel.length -1, 0, {"applicationName":allAppsModel[currentIndex].applicationName,"packageName":allAppsModel[currentIndex].packageName})
                    //appsModel.push({"applicationName":"+","packageName":"plus"})
                    list.model = appsModel
                    addingList.focus = false
                    addingList.visible = false
                    list.focus = true
                    //                    appsModel.pop({"applicationName":"+","packageName":"plus"})
                    //                    list.model.append({"applicationName":"+","packageName":"plus"})

                    event.accepted = true
                    break

                    case Qt.Key_Menu:
                    case Qt.Key_Back:
                    print("Key_Back")//__platform.pickWallpaper()
                    event.accepted = true
                    break
                }
            }

        delegate: //appDelegate
                    Column {
                    property bool isCurrent: ListView.isCurrentItem
                    Rectangle{
                        id: appBanner2
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: addingList.width
                        height: width * 0.6//addingList.height * 0.8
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
                        width : appBanner2.width
                        height : appBanner2.height * 0.2
                        text: modelData.applicationName
                        font.pixelSize: width / 9
                        color:"white"; style: Text.Outline
                        styleColor: "black"
                        wrapMode: Text.Wrap
                    }
                }
    }

}
