// MomosLauncher — the datastore is the user's data, and it must survive an app update.
//
// tst_LauncherDataModel.qml covers the happy paths (load, save, prune, the "plus" sentinel).
// This file covers the promise that keeps users: whatever is already on the device, the model
// must load it without throwing, must not silently drop rows, and must keep the sentinel that
// makes the home screen usable. Those are the properties a rewrite has to keep, not the format.
//
// Run: tests/run-unit-app.sh tst_DatastoreCompat.qml

import QtQuick
import QtTest
import launcher

TestCase {
    id: testCase
    name: "DatastoreCompat"

    Component { id: modelComponent; LauncherDataModel {} }

    function makeModel(datastore) {
        var obj = createTemporaryObject(modelComponent, null)
        obj.datastore = datastore
        obj.loadModels()
        return obj
    }

    function packages(model) {
        var out = []
        for (var i = 0; i < model.appsModel.count; ++i)
            out.push(model.appsModel.get(i).packageName)
        return out
    }

    function names(model) {
        var out = []
        for (var i = 0; i < model.appsModel.count; ++i)
            out.push(model.appsModel.get(i).applicationName)
        return out
    }

    // ---- a row written by a newer version ----------------------------------
    // Forward compatibility: if a later build adds a field and the user rolls back, the old
    // build must keep the row and its two known fields. Dropping unknown keys is fine;
    // dropping the row is not.
    function test_unknown_row_fields_do_not_lose_the_row() {
        var store = JSON.stringify([
            { "applicationName": "App A", "packageName": "com.test.a", "badge": 3, "colour": "#fff" },
            { "applicationName": "plus", "packageName": "plus" }
        ])
        var obj = makeModel(store)
        compare(packages(obj).join(","), "com.test.a,plus")
        compare(names(obj)[0], "App A")

        obj.save()
        var saved = JSON.parse(obj.datastore)
        compare(saved.length, 2)
        compare(saved[0].packageName, "com.test.a")
    }

    // ---- a half-written row -------------------------------------------------
    // The datastore is written by the app itself; a kill during a write must not make the
    // home screen unloadable forever.
    function test_row_without_a_name_does_not_break_the_model() {
        var store = JSON.stringify([
            { "packageName": "com.test.b" },
            { "applicationName": "plus", "packageName": "plus" }
        ])
        var obj = makeModel(store)
        verify(packages(obj).indexOf("plus") !== -1, "the sentinel must survive a nameless row")
    }

    // ---- an empty list is not a corrupt list --------------------------------
    function test_empty_array_reseeds_the_defaults() {
        var obj = makeModel("[]")
        verify(packages(obj).join(",").indexOf("plus") !== -1, "an empty store must re-seed")
    }

    // ---- the whole list, not just three ------------------------------------
    // The dock shows three, the drawer shows all. A silently truncated store would look
    // fine on the home screen and lose apps where nobody looks.
    function test_two_hundred_rows_survive_a_round_trip() {
        var rows = []
        for (var i = 0; i < 200; ++i)
            rows.push({ "applicationName": "App " + i, "packageName": "com.bulk.p" + i })
        rows.push({ "applicationName": "plus", "packageName": "plus" })

        var obj = makeModel(JSON.stringify(rows))
        compare(obj.appsModel.count, 201)

        obj.save()
        var obj2 = makeModel(obj.datastore)
        compare(obj2.appsModel.count, 201)
        compare(obj2.appsModel.get(0).packageName, "com.bulk.p0")
        compare(obj2.appsModel.get(200).packageName, "plus")
    }

    // ---- a store that is not a list at all ---------------------------------
    function test_object_instead_of_array_does_not_throw() {
        var obj = makeModel("{\"apps\": []}")
        verify(packages(obj).join(",").indexOf("plus") !== -1, "must fall back, not throw")
    }
}
