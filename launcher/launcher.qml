import QtQuick 2.0
import QtQuick.Controls
import QtQuick.Layouts
import Qt.labs.settings

//TODO
//an impression that there is other elements in the list
//bug: elements in larger list (close button decaled)
Item {
    id: root
    width: 600; height: 400

    //property var appsModel: [{"applicationName":"YouTube","packageName":"com.google.android.youtube.tv"},{"applicationName":"Jellyfin","packageName":"org.jellyfin.androidtv"},{"applicationName":"Downloader","packageName":"com.esaba.downloader"},{"applicationName":"appmomosLauncher","packageName":"com.momoslab.momosLauncher"},{"applicationName":"Play Store","packageName":"com.android.vending"},{"applicationName":"Plex","packageName":"com.plexapp.android"},{"applicationName":"Android TV Remote Service","packageName":"com.google.android.tv.remote.service"}]
    property var appsModel //: [{"applicationName":"","packageName":"plus"}]
    property var allAppsModel
    property var datastore

    Settings {
        property alias datastore: root.datastore
    }

    Component.onCompleted:
    {
        if (datastore) {
            print("------", datastore)
            print(JSON.parse(datastore))
            //appsModel = datastore
            appsModel = JSON.parse(datastore)
            __platform.applicationList()
            //            for (var i = 0; i < appsModel.length; ++i) //dataModel.append(datamodel[i])
            //                __platform.applicationList()
            //for (var i = 0; i < datamodel.length; ++i) dataModel.append(datamodel[i])
        }
        else{
            appsModel = [{"applicationName":"","packageName":"plus"}]
        }
        //        print("__platform.applicationList()",JSON.stringify(__platform.applicationList()))
        //        print("Screen.height",Screen.height)
        //        print("Screen.width",Screen.width)
        //        list.model = appsModel//__platform.applicationList()

    }

    ListView{
        id: list
        height: parent.height * 0.2
        width: parent.width
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        model: appsModel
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
        property bool returnPressed: false

        Timer {
            id: timer
            interval: 1200; running: false; repeat: false
            onTriggered:
            {
                print("long Press deteced! ")
                //                if (appsModel[currentIndex].packageName !== "plus")
                //                {
                deleteButton.focus = true
                //                }
            }
        }

        Keys.onReleased:
            (event)=>{
                print("released: ", event.key)
                                switch(event.key)
                                {
                                    case 16777221:
//                if(returnPressed === true)
//                {
//                    returnPressed = false
                    print("stopping timer")
                    timer.stop()

                    if (appsModel[currentIndex].packageName === "plus")
                    {
                        allAppsModel = __platform.applicationList()
                        addingList.model = allAppsModel
                        addingList.visible = true
                        addingList.focus = true
                    }
                    else
                    {
                        if(deleteButton.focus === true)
                        {
                            print("deleteButton.focus === true")
                            //appsModel.splice(appsModel.length -1, 0, {"applicationName":allAppsModel[currentIndex].applicationName,"packageName":allAppsModel[currentIndex].packageName})
                            appsModel.splice(appsModel[currentIndex],1)
                            datastore = JSON.stringify(appsModel)
                            deleteButton.focus = false
                        }
                        else
                        {
                            __platform.launchApplication(appsModel[currentIndex].packageName)
                        }
                    }
                    event.accepted = true
                    break

                }
            }
        Keys.onPressed:
            //print(__platform.is24HourFormat())
            (event)=>{
                print("pressed: ", event.key)
                switch(event.key)
                {
                    case Qt.Key_Enter:
                    case Qt.Key_Return:
                    if(deleteButton.focus === false){
                        timer.start()
                        returnPressed = true
                    }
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
            //id : appDelegate
            property bool isCurrent: ListView.isCurrentItem

            Rectangle{
                id: appBanner
                anchors.horizontalCenter: parent.horizontalCenter
                //radius: 20
                height: list.height * 0.65
                width: height * 1.7
                color: "grey"
                Text{
                    anchors.centerIn: parent
                    text: modelData.packageName === "plus"? "+" : modelData.applicationName
                    font.pixelSize: modelData.packageName === "plus"? 80 : 10
                    wrapMode: Text.Wrap
                }
                Image {
                    anchors.fill: parent
                    source: modelData.packageName === "plus" ? ""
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
        x: list.currentItem.x
        y: list.currentItem.y
        //highlightRangeMode: ListView.ApplyRange
        preferredHighlightBegin:root.height/2 -40 //root.height/2 - appBanner2.height/2 //
        preferredHighlightEnd: root.height/2 +40 //root.height/2 + appBanner2.height/2 //
        highlightRangeMode: ListView.StrictlyEnforceRange
        anchors.verticalCenter: list.verticalCenter
        //anchors.horizontalCenter: list.horizontalCenter
        //anchors.right: parent.right
        //anchors.bottom: parent.bottom
        height: root.height
        width: root.width /5.5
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

        Keys.onReleased:
            (event)=>{
                print(event.key)
                switch(event.key)
                {
                    case Qt.Key_Enter:
                    case Qt.Key_Return:
                    //list.model.push({"applicationName":"+","packageName":"plus"})
                    appsModel.splice(appsModel.length -1, 0, {"applicationName":allAppsModel[currentIndex].applicationName,"packageName":allAppsModel[currentIndex].packageName})
                    //appsModel.push({"applicationName":"+","packageName":"plus"})
                    list.model = appsModel
                    //save the model on disk
                    datastore = JSON.stringify(appsModel)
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

    MouseArea{
        id: deleteButton
        x : list.currentItem.x + list.height * 0.9
        y : list.currentItem.y + list.height * 3.8
        width: 23
        height: 23
        visible: focus
        focus: false
        property bool firstRelease: true

        onFocusChanged: firstRelease = true

        Keys.onReleased:
            (event)=>{
                print("MouseArea : ",event.key)
                if (event.key === 16777221 & firstRelease === false)// Qt.Key_Return)
                {
                    print("onReleased inside", appsModel[list.currentIndex])
                    print("onReleased inside", list.currentIndex)
                    appsModel.splice(list.currentIndex,1)
                    list.model = appsModel
                    list.focus = true
                    deleteButton.focus = false
                }
                firstRelease = false
                event.accepted = true
            }


        Rectangle{
            anchors.fill: parent
            color: "red"
            radius: 23
            Text {
                anchors.centerIn: parent
                text: "x"
                font.pixelSize: 16
            }
        }
    }


}
