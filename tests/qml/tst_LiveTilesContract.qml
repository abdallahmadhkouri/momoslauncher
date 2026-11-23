// MomosLauncher — the live-tiles launch contract, as a permanent regression test.
//
// Why this file exists: the expensive bugs in FEAT-01 were not parsing bugs, they were
// *mapping* bugs — a press that opened SmartTube's search screen instead of the stream, a
// channel tile that opened a search box, a press that opened nothing at all because the
// tile had no id yet. Each one looked fine in code and wrong on the TV. These tests pin the
// mapping down so a future change to LiveTiles/YouTubeParse cannot quietly break it.
//
// What is NOT here, on purpose: nothing in this file touches the network. A press on a tile
// that has no id would resolve over HTTP, so that path is asserted through the pure
// functions (YouTubeParse) instead of by pressing.
//
// Run: tests/run-unit-app.sh tests/qml/tst_LiveTilesContract.qml

import QtQuick
import QtTest
import launcher

TestCase {
    name: "LiveTilesContract"

    readonly property string liveId: "gCNeDWCI0vo"
    readonly property string channelId: "UCNye-wNBqNL5ZzHSJj3l8Bg"

    Component {
        id: oneLive

        ListModel {
            ListElement {
                applicationName: "Al Jazeera English"
                avatarUrl: ""
                channelId: "UCNye-wNBqNL5ZzHSJj3l8Bg"
                handle: "@aljazeeraenglish"
                kind: "live"
                packageName: "channel:UCNye-wNBqNL5ZzHSJj3l8Bg"
                resolvedAt: "2026-11-23T12:00:00Z"
                state: "live"
                videoId: "gCNeDWCI0vo"
            }
        }
    }

    Component {
        id: oneChannel

        ListModel {
            ListElement {
                applicationName: "Al Jazeera English"
                avatarUrl: ""
                channelId: "UCNye-wNBqNL5ZzHSJj3l8Bg"
                handle: "@aljazeeraenglish"
                kind: "channel"
                packageName: "channel:UCNye-wNBqNL5ZzHSJj3l8Bg"
                resolvedAt: ""
                state: "live"
                videoId: ""
            }
        }
    }

    Component {
        id: oneApp

        ListModel {
            ListElement {
                applicationName: "App A"
                avatarUrl: ""
                channelId: ""
                handle: ""
                kind: ""
                packageName: "com.test.a"
                resolvedAt: ""
                state: ""
                videoId: ""
            }
        }
    }

    function test_a_live_press_opens_the_plain_watch_url() {
        __platform.resetOpenCalls();
        var m = createTemporaryObject(oneLive, null);
        verify(LiveTiles.press(0, m), "a live tile press is handled by the feature");
        compare(__platform.lastOpenedUrl(),
                "https://www.youtube.com/watch?v=" + liveId,
                "a press must open watch?v=<id> — never a channel URL, never a search string");
    }

    function test_a_channel_press_opens_the_handle_url() {
        __platform.resetOpenCalls();
        var m = createTemporaryObject(oneChannel, null);
        verify(LiveTiles.press(0, m), "a channel tile press is handled by the feature");
        compare(__platform.lastOpenedUrl(),
                "https://www.youtube.com/@aljazeeraenglish",
                "channel tiles use the handle form (SmartTube answers both with search — spec D15)");
    }

    function test_an_app_press_is_not_ours() {
        __platform.resetOpenCalls();
        var m = createTemporaryObject(oneApp, null);
        verify(!LiveTiles.press(0, m), "an app is not a channel entry — the delegate launches it");
        compare(__platform.openCallCount(), 0, "the feature must not launch an app");
    }

    function test_entries_are_recognised_by_kind_only() {
        var live = createTemporaryObject(oneLive, null).get(0);
        var channel = createTemporaryObject(oneChannel, null).get(0);
        var app = createTemporaryObject(oneApp, null).get(0);
        verify(LiveTiles.isChannelEntry(live), "kind=live is a channel entry");
        verify(LiveTiles.isChannelEntry(channel), "kind=channel is a channel entry");
        verify(!LiveTiles.isChannelEntry(app), "an app is not a channel entry");
        verify(!LiveTiles.isChannelEntry(null), "nothing is not a channel entry");
    }

    function test_a_stale_tile_still_opens_from_the_cache() {
        // The rule that took two attempts on the box: a press must never wait for the network.
        // A tile whose id is 30+ minutes old still launches its cached id immediately.
        __platform.resetOpenCalls();
        var m = createTemporaryObject(oneLive, null);
        m.setProperty(0, "resolvedAt", "2020-01-01T00:00:00Z");
        verify(LiveTiles.press(0, m), "handled");
        compare(__platform.lastOpenedUrl(),
                "https://www.youtube.com/watch?v=" + liveId,
                "a stale tile launches the cached id first");
    }

    function test_the_watch_url_is_the_only_form_the_device_plays() {
        // Measured on the Mi Box: watch?v= goes to SmartTube PlaybackActivity; @handle and
        // /channel/UC… land on its search screen. This pins the form in one place.
        compare(YouTubeParse.watchUrl(liveId), "https://www.youtube.com/watch?v=" + liveId);
        verify(YouTubeParse.watchUrl(liveId).indexOf("/channel/") < 0, "no channel path");
        verify(YouTubeParse.watchUrl(liveId).indexOf("@") < 0, "no handle in a watch URL");
    }
}
