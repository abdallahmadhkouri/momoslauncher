import QtQuick
import QtCore

Item {
    id: launcherModelData

    property alias allAppsModel: allAppsModel
    property alias appsModel: appsModel
    property string datastore: ""

    function fetchApplicationList() {
        allAppsModel.clear();
        var appList = __platform.applicationList();

        // This should return a list of objects
        for (var i = 0; i < appList.length; ++i) {
            allAppsModel.append(appList[i]);
        }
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
                // Valid JSON is not the same as a usable app list. An object, a number or an
                // empty array all parse and all leave the home screen with no "plus" tile -
                // a launcher you cannot add anything to. Only a non-empty array is a list.
                if (Array.isArray(storedApps) && storedApps.length > 0) {
                    for (var i = 0; i < storedApps.length; ++i) {
                        appsModel.append(storedApps[i]);
                    }
                    // Rows that lost the sentinel (a hand-edited or migrated store) keep their
                    // apps and get the way back.
                    let hasPlus = false;
                    for (let k = 0; k < appsModel.count; ++k) {
                        if (appsModel.get(k).packageName === "plus")
                            hasPlus = true;
                    }
                    if (!hasPlus)
                        appsModel.append(plus);
                } else {
                    appsModel.append(plus);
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
    // Channel tiles live in the same list as the apps, so they survive a reboot with
    // them — but they are not installed packages, and the prune below must not treat
    // them as uninstalled apps and delete them on the next start.
    function isChannelEntry(entry) {
        return entry && (entry.kind === "live" || entry.kind === "channel");
    }
    function addChannel(record) {
        appsModel.insert(Math.max(0, appsModel.count - 1), record);
        save();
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
            if (isChannelEntry(app))
                continue; // not a package: nothing to validate it against
            let appExists = false;
            for (let j = 0; j < allAppsModel.count; j++) {
                //                print("---- ", app.packageName, " : ", allAppsModel.get(j).packageName, "-----");
                if (app.packageName === allAppsModel.get(j).packageName) {
                    appExists = true;
                    break;
                }
            }
            if (!appExists && appsModel.get(i).packageName !== "plus"
                    && appsModel.get(i).packageName !== "yt_live"
                    && appsModel.get(i).packageName !== "yt_channel") {
                appsToRemove.push(i);
            }
        }
        for (let i = appsToRemove.length - 1; i >= 0; i--) {
            appsModel.remove(appsToRemove[i], 1);
        }
        save();
    }

    Component.onCompleted: {
        loadModels();
        validateAppsModel();
    }

    ListModel {
        id: allAppsModel

    }
    ListModel {
        id: appsModel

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
