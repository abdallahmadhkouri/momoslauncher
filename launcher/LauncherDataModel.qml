import QtQuick
import QtCore

Item {
    id: launcherModelData

    property alias allAppsModel: allAppsModel
    property alias appsModel: appsModel
    property string datastore: ""

    function array_move(model, old_index, new_index) {
        model.move(old_index, new_index, 1);
    }
    function fetchApplicationList() {
        allAppsModel.clear();
        var appList = __platform.applicationList();

        // This should return a list of objects
        for (var i = 0; i < appList.length; ++i) {
            allAppsModel.append(appList[i]);
        }
    }
    function generateFakeApps() {
        appsModel.clear();
        appsModel.append({
                applicationName: "Fake App 1",
                packageName: "com.example.fakeapp1"
            });
        appsModel.append({
                applicationName: "Fake App 2",
                packageName: "com.example.fakeapp2"
            });
        appsModel.append({
                applicationName: "Fake App 3",
                packageName: "com.example.fakeapp3"
            });
        appsModel.append({
                applicationName: "Fake App 4",
                packageName: "com.example.fakeapp4"
            });
        appsModel.append({
                applicationName: "Fake App 5",
                packageName: "com.example.fakeapp4"
            });
        appsModel.append({
                applicationName: "Add application",
                packageName: "plus"
            });
        save();
    }
    function loadModels() {
        let plus = {
            "applicationName": "Add application",
            "packageName": "plus"
        };
        appsModel.clear();
        if (datastore) {
            try {
                var storedApps = JSON.parse(datastore);
                for (var i = 0; i < storedApps.length; ++i) {
                    appsModel.append(storedApps[i]);
                }
            } catch (e) {
                appsModel.append(plus);
            }
        } else {
            appsModel.append(plus);
            fetchApplicationList();
            for (let j = 0; j < 3; j++) {
                appsModel.insert(appsModel.count - 1, allAppsModel.get(j));
            }
        }
        fetchApplicationList();
    }
    function save() {
        var appsArray = [];
        for (var i = 0; i < appsModel.count; ++i) {
            appsArray.push(appsModel.get(i));
        }
        datastore = JSON.stringify(appsArray);
    }
    function validateAppsModel() {
        let appsToRemove = [];
        for (let i = 0; i < appsModel.count; i++) {
            let app = appsModel.get(i);
            let appExists = false;
            for (let j = 0; j < allAppsModel.count; j++) {
                //                print("---- ", app.packageName, " : ", allAppsModel.get(j).packageName, "-----");
                if (app.packageName === allAppsModel.get(j).packageName) {
                    appExists = true;
                    break;
                }
            }
            if (!appExists && appsModel.get(i).packageName !== "plus") {
                appsToRemove.push(i);
            }
        }
        for (let i = appsToRemove.length - 1; i >= 0; i--) {
            appsModel.remove(appsToRemove[i], 1);
        }
        save();
    }

    Component.onCompleted: {
        if (Qt.platform.os === "android") {
            loadModels();
            validateAppsModel();
        } else {
            // Generate fake applications for testing
            generateFakeApps();
        }
    }

    ListModel {
        id: allAppsModel

    }
    ListModel {
        id: appsModel

    }
    ListModel {
        id: fakeAllApps

        ListElement {
            applicationName: "Fake App 1"
            packageName: "com.example.fakeapp1"
        }
        ListElement {
            applicationName: "Fake App 2"
            packageName: "com.example.fakeapp2"
        }
        ListElement {
            applicationName: "Fake App 3"
            packageName: "com.example.fakeapp3"
        }
        ListElement {
            applicationName: "Fake App 4"
            packageName: "com.example.fakeapp4"
        }
        ListElement {
            applicationName: "Fake App 5"
            packageName: "com.example.fakeapp5"
        }
        ListElement {
            applicationName: "Fake App 6"
            packageName: "com.example.fakeapp6"
        }
    }
    Connections {
        function onPackagesChanged(packageName) {
            for (let i = 0; i < appsModel.count; i++) {
                if (appsModel.get(i).packageName === packageName) {
                    appsModel.remove(i, 1);
                    save();
                    break;
                }
            }
        }

        target: __platform
    }
    Settings {
        property alias datastore: launcherModelData.datastore
    }
}
