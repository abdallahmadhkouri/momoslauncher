import QtQuick
import QtCore

Item {
    id: launcherModelData

    property var allAppsModel
    property var appsModel
    property string datastore: ""
    property var fakeAllApps: [{
            "applicationName": "Fake App 1",
            "packageName": "com.example.fakeapp1"
        }, {
            "applicationName": "Fake App 2",
            "packageName": "com.example.fakeapp2"
        }, {
            "applicationName": "Fake App 3",
            "packageName": "com.example.fakeapp2"
        }, {
            "applicationName": "Fake App 4",
            "packageName": "com.example.fakeapp2"
        }, {
            "applicationName": "Fake App 5",
            "packageName": "com.example.fakeapp2"
        }, {
            "applicationName": "Fake App 6",
            "packageName": "com.example.fakeapp2"
        },]

    function array_move(arr, old_index, new_index) {
        if (new_index >= arr.length) {
            var k = new_index - arr.length + 1;
            while (k--) {
                arr.push(undefined);
            }
        }
        arr.splice(new_index, 0, arr.splice(old_index, 1)[0]);
        return arr;
    }
    function fetchApplicationList() {
        return __platform.applicationList();
    }
    function generateFakeApps() {
        let fakeApps = [{
                "applicationName": "Fake App 1",
                "packageName": "com.example.fakeapp1"
            }, {
                "applicationName": "Fake App 2",
                "packageName": "com.example.fakeapp2"
            }, {
                "applicationName": "Fake App 3",
                "packageName": "com.example.fakeapp2"
            }, {
                "applicationName": "Fake App 4",
                "packageName": "com.example.fakeapp2"
            }, {
                "applicationName": "Add application",
                "packageName": "plus"
            }
            // Add more fake apps as needed
            ,];
        appsModel = fakeApps;
        save();
        list.model = appsModel;
    }
    function loadModels() {
        let plus = {
            "applicationName": "Add application",
            "packageName": "plus"
        };
        if (datastore) {
            try {
                appsModel = JSON.parse(datastore);
            } catch (e) {
                appsModel = [plus];
            }
        } else {
            appsModel = [plus];
            //            appsModel.splice(appsModel.length - 1, 0, {
            //                                 "applicationName": "Play Store",
            //                                 "packageName": "com.android.vending"
            //                             })
            allAppsModel = fetchApplicationList();
            for (let j = 0; j < 3; j++) {
                appsModel.splice(appsModel.length - 1, 0, {
                        "applicationName": allAppsModel[j].applicationName,
                        "packageName": allAppsModel[j].packageName
                    });
            }
            //            appsModel = fetchApplicationList()
            //            appsModel.splice(appsModel.length , 0, plus)
        }
        allAppsModel = fetchApplicationList();
    }
    function save() {
        datastore = JSON.stringify(appsModel);
    }
    function validateAppsModel() {
        let appsToRemove = [];
        for (let i = 0; i < appsModel.length; i++) {
            let app = appsModel[i];
            let appExists = false;
            for (let j = 0; j < allAppsModel.length; j++) {
                if (app.packageName === allAppsModel[j].packageName) {
                    appExists = true;
                    break;
                }
            }
            if (!appExists && appsModel[i].packageName !== "plus") {
                appsToRemove.push(i);
            }
        }
        for (let i = appsToRemove.length - 1; i >= 0; i--) {
            appsModel.splice(appsToRemove[i], 1);
        }
        save();
        list.model = appsModel;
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

    Connections {
        function onPackagesChanged(packageName) {
            for (let i = 0; i < appsModel.length; i++) {
                if (appsModel[i].packageName === packageName) {
                    appsModel.splice(i, 1);
                    save();
                    list.model = appsModel;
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
