// MomosLauncher — deterministic unit tests for the launcher's app-list persistence.
//
// LauncherDataModel owns the user's home-screen app list: it loads it from the JSON
// datastore, seeds a first-run default, saves changes back, and prunes apps that are
// no longer installed while always keeping the "plus" sentinel.
//
// That is pure data logic in QML — exactly the kind of code that breaks quietly —
// so it runs here offscreen, with a stubbed __platform, no device and no network.
//
// Run: tests/run-unit-app.sh

import QtQuick
import QtTest
import launcher

TestCase {
    id: testCase
    name: "LauncherDataModel"

    readonly property string validStore: JSON.stringify([
        { "applicationName": "App A", "packageName": "com.test.a" },
        { "applicationName": "App B", "packageName": "com.test.b" },
        { "applicationName": "plus", "packageName": "plus" }
    ])

    Component {
        id: modelComponent
        LauncherDataModel {}
    }

    // A fresh instance; its onCompleted already ran with whatever the datastore held.
    // Every test then pins the datastore it needs and re-loads, so cases are order-free.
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

    // ---- loading -----------------------------------------------------------

    function test_empty_store_seeds_plus_and_first_three_apps() {
        var obj = makeModel("")
        // First run: "plus" followed by the first three installed apps.
        compare(packages(obj).join(","), "com.test.a,com.test.b,com.test.c,plus")
    }

    function test_malformed_store_falls_back_to_plus_only() {
        var obj = makeModel("{ this is not json")
        compare(packages(obj).join(","), "plus")
    }

    function test_valid_store_loads_rows_in_order() {
        var obj = makeModel(validStore)
        compare(packages(obj).join(","), "com.test.a,com.test.b,plus")
    }

    // ---- saving ------------------------------------------------------------

    function test_save_serialises_the_visible_model() {
        var obj = makeModel("")
        obj.appsModel.remove(0, 1)          // drop "App A"
        obj.save()
        var stored = JSON.parse(obj.datastore)
        compare(stored.length, 3)
        compare(stored[0].packageName, "com.test.b")
        compare(stored[2].packageName, "plus")
    }

    function test_save_load_round_trip_preserves_rows() {
        var obj = makeModel("")
        obj.save()
        var first = obj.datastore

        var obj2 = makeModel(first)
        compare(packages(obj2).join(","), packages(obj).join(","))
    }

    // ---- validation ----------------------------------------------------------

    function test_validate_prunes_uninstalled_apps() {
        var obj = makeModel("")
        obj.appsModel.clear()
        obj.appsModel.append({ "applicationName": "App A", "packageName": "com.test.a" })
        obj.appsModel.append({ "applicationName": "Ghost", "packageName": "com.gone" })
        obj.appsModel.append({ "applicationName": "plus", "packageName": "plus" })
        obj.validateAppsModel()
        // com.gone is not in the platform's list → pruned; "plus" is never pruned.
        compare(packages(obj).join(","), "com.test.a,plus")
    }

    function test_validate_never_removes_plus_alone() {
        var obj = makeModel("")
        obj.appsModel.clear()
        obj.appsModel.append({ "applicationName": "plus", "packageName": "plus" })
        obj.validateAppsModel()
        compare(packages(obj).join(","), "plus")
    }

    // ---- persistence across instances ---------------------------------------

    function test_saved_list_survives_a_new_instance() {
        var obj = makeModel("")
        obj.appsModel.remove(0, 1)
        obj.save()                          // writes through to Settings

        var obj2 = createTemporaryObject(modelComponent, null)
        // onCompleted → loadModels() reads the persisted datastore.
        compare(packages(obj2).join(","), "com.test.b,com.test.c,plus")

        obj2.datastore = ""                 // leave no trace for other tests
    }

    // ---- channel tiles (live streams / channel shortcuts) --------------------

    // A channel tile is not an installed package. Before the guard in validateAppsModel,
    // every reboot deleted every channel the user had added, because the prune only knew
    // how to compare package names against the platform's app list.
    property var liveRecord: ({
        "kind": "live",
        "packageName": "channel:UCNye-wNBqNL5ZzHSJj3l8Bg",
        "applicationName": "Al Jazeera English",
        "channelId": "UCNye-wNBqNL5ZzHSJj3l8Bg",
        "handle": "@aljazeeraenglish",
        "title": "Al Jazeera English",
        "avatarUrl": "https://i.ytimg.com/vi/gCNeDWCI0vo/hqdefault.jpg",
        "videoId": "gCNeDWCI0vo",
        "resolvedAt": "2026-11-22T09:00:00Z",
        "addedAt": "2026-11-22T09:00:00Z"
    })

    function test_validate_keeps_live_entries() {
        var obj = makeModel("")
        obj.appsModel.clear()
        obj.appsModel.append({ "applicationName": "App A", "packageName": "com.test.a" })
        obj.appsModel.append(testCase.liveRecord)
        obj.appsModel.append({ "applicationName": "Ghost", "packageName": "com.gone" })
        obj.appsModel.append({ "applicationName": "plus", "packageName": "plus" })
        obj.validateAppsModel()
        compare(packages(obj).join(","),
                "com.test.a,channel:UCNye-wNBqNL5ZzHSJj3l8Bg,plus")
    }

    function test_add_channel_lands_before_plus_and_saves() {
        var obj = makeModel(validStore)
        obj.addChannel(testCase.liveRecord)
        compare(packages(obj).join(","),
                "com.test.a,com.test.b,channel:UCNye-wNBqNL5ZzHSJj3l8Bg,plus")
        var stored = JSON.parse(obj.datastore)
        var found = null
        for (var i = 0; i < stored.length; ++i)
            if (stored[i].kind === "live")
                found = stored[i]
        verify(found !== null, "the live entry reached the datastore")
        compare(found.videoId, "gCNeDWCI0vo")
        compare(found.resolvedAt, "2026-11-22T09:00:00Z")
    }

    function test_channel_entry_survives_a_reload() {
        var obj = makeModel(validStore)
        obj.addChannel(testCase.liveRecord)
        var saved = obj.datastore

        var obj2 = makeModel(saved)
        compare(obj2.appsModel.count, 4)
        var e = obj2.appsModel.get(2)
        compare(e.kind, "live")
        compare(e.handle, "@aljazeeraenglish")
        compare(e.applicationName, "Al Jazeera English")
        verify(e.avatarUrl.indexOf("https://i.ytimg.com/") === 0, "tile picture kept")
    }

    function test_channel_entries_do_not_disturb_app_pruning() {
        var obj = makeModel("")
        obj.appsModel.clear()
        obj.appsModel.append(testCase.liveRecord)
        obj.appsModel.append({ "applicationName": "plus", "packageName": "plus" })
        obj.validateAppsModel()
        compare(packages(obj).join(","), "channel:UCNye-wNBqNL5ZzHSJj3l8Bg,plus")
    }
}
