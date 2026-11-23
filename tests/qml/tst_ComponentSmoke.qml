// MomosLauncher — smoke tests for the live-tiles components.
//
// Why this file exists: a QML *runtime* type error is invisible to the compiler and to
// qmllint. `Settings is not a type` in ChannelPicker.qml (a missing `import QtCore`)
// compiled, linted, and took the WHOLE launcher down on the box — QQmlApplicationEngine
// answered "failed to load component / Type ChannelPicker unavailable" and the process
// died. These tests instantiate the components offscreen so that class of defect fails
// here in a second instead of on a television.
//
// Run: tests/run-unit-app.sh tests/qml/tst_ComponentSmoke.qml

import QtQuick
import QtTest
import launcher

TestCase {
    name: "ComponentSmoke"

    Component {
        id: pickerComponent
        ChannelPicker {}
    }
    Component {
        id: menuComponent
        LauncherAppMenu {}
    }

    // A missing import surfaces here as a null object plus an engine error.
    function test_channel_picker_instantiates() {
        var o = createTemporaryObject(pickerComponent, null)
        verify(o !== null, "ChannelPicker could not be created — check its imports")
        compare(o.mode, "live")
        compare(o.liveMode, true)
        o.mode = "channel"
        compare(o.liveMode, false)
    }

    function test_app_menu_instantiates() {
        var o = createTemporaryObject(menuComponent, null)
        verify(o !== null, "LauncherAppMenu could not be created")
        compare(o.showRefresh, false, "Refresh is hidden unless a live tile asks for it")
        o.showRefresh = true
        compare(o.showRefresh, true)
    }

    // The two singletons the feature is built on must be reachable from the module.
    function test_singletons_are_reachable() {
        compare(YouTubeParse.watchUrl("gCNeDWCI0vo"),
                "https://www.youtube.com/watch?v=gCNeDWCI0vo")
        compare(YouTubeParse.channelUrl("aljazeeraenglish"),
                "https://www.youtube.com/@aljazeeraenglish")
        // The harness stub reports a player as installed; the real one asks Android.
        compare(LiveTiles.playerInstalled(), true)
        compare(LiveTiles.isChannelEntry({ "kind": "live" }), true)
        compare(LiveTiles.isChannelEntry({ "packageName": "com.test.a" }), false)
    }

    // A channel entry must never be pressed through launchApplication: there is no
    // package to launch. LiveTiles.press() answers true for a channel entry even when
    // the model has no such index, so the delegates' branch is exercised here.
    function test_press_refuses_non_channel_entries() {
        compare(LiveTiles.press(0, { get: function () { return { "packageName": "com.test.a" }; } }), false)
    }
}
