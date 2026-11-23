// MomosLauncher — unit tests for the live-tiles feature's pure half.
//
// YouTubeParse turns a real YouTube search page into records, and decides what a typed
// string means. Both are string logic with no network and no device, so they run here
// offscreen. The fixtures are windows cut from real pages captured 2026-11-22
// (tests/qml/fixtures/), which is the only honest way to test a parser of somebody
// else's HTML: a hand-written sample proves nothing about the real shape.
//
// Run: tests/run-unit-app.sh tests/qml/tst_YouTubeParse.qml

import QtQuick
import QtTest
import launcher

TestCase {
    id: testCase
    name: "YouTubeParse"

    readonly property string liveFixture: load("yt_live_search.html")
    readonly property string channelFixture: load("yt_channel_search.html")

    // The fixtures are compiled into the test binary (see harness/CMakeLists.txt): a
    // file:// XHR relative to the test file answered an empty body from the CI harness
    // (measured), while qrc:/ reads the same bytes everywhere.
    function load(name) {
        var xhr = new XMLHttpRequest();
        // "qrc:/…" and NOT ":/…": the shorthand answers status 0 with an empty body from
        // QML's XHR (measured), which reads exactly like a missing file.
        xhr.open("GET", "qrc:/fixtures/" + name, false); // synchronous: a fixture, not a page
        xhr.send();
        if (xhr.status !== 0 && xhr.status !== 200)
            return "";
        return xhr.responseText;
    }

    // --- the fixtures are really there -----------------------------------------

    function test_fixtures_are_readable() {
        // A missing fixture must fail loudly here, not turn every parse test into "0 rows". 
        verify(liveFixture.length > 5000, "live fixture loaded (" + liveFixture.length + " bytes)");
        verify(channelFixture.length > 5000, "channel fixture loaded (" + channelFixture.length + " bytes)");
        verify(liveFixture.indexOf("videoRenderer") > 0, "fixture has a renderer");
    }

    // --- a live search page ----------------------------------------------------

    function test_parse_live_search() {
        var r = YouTubeParse.parseLiveSearch(liveFixture);
        verify(r.length >= 4, "expected at least 4 live results, got " + r.length);

        var first = r[0];
        compare(first.videoId, "gCNeDWCI0vo");
        compare(first.channel, "Al Jazeera English");
        compare(first.handle, "@aljazeeraenglish");
        compare(first.channelId, "UCNye-wNBqNL5ZzHSJj3l8Bg");
        verify(first.live, "first result is flagged live");
        compare(first.url, "https://www.youtube.com/watch?v=gCNeDWCI0vo");
        compare(first.thumbUrl, "https://i.ytimg.com/vi/gCNeDWCI0vo/hqdefault.jpg");
        verify(first.viewers.length > 0, "viewer count parsed: " + first.viewers);
    }

    function test_live_results_are_unique_and_well_formed() {
        var r = YouTubeParse.parseLiveSearch(liveFixture);
        var seen = {};
        for (var i = 0; i < r.length; ++i) {
            verify(!seen[r[i].videoId], "duplicate videoId " + r[i].videoId);
            seen[r[i].videoId] = true;
            compare(r[i].videoId.length, 11);
            verify(r[i].channel.length > 0, "row " + i + " has no channel name");
        }
    }

    function test_arabic_survives_the_escape() {
        var r = YouTubeParse.parseLiveSearch(liveFixture);
        var found = false;
        for (var i = 0; i < r.length; ++i) {
            if (r[i].channel.indexOf("الجزيرة") >= 0)
                found = true;
        }
        verify(found, "an Arabic channel name survived (\\u escapes unescaped, no mojibake)");
    }

    function test_garbage_in_empty_out() {
        compare(YouTubeParse.parseLiveSearch("").length, 0);
        compare(YouTubeParse.parseLiveSearch("<html>nothing here</html>").length, 0);
        compare(YouTubeParse.parseChannelSearch("").length, 0);
        compare(YouTubeParse.parseLiveSearch("null").length, 0);
    }

    // --- a channel search page -------------------------------------------------

    function test_parse_channel_search() {
        var r = YouTubeParse.parseChannelSearch(channelFixture);
        verify(r.length >= 4, "expected at least 4 channels, got " + r.length);
        var aje = r[0];
        compare(aje.channelId, "UCNye-wNBqNL5ZzHSJj3l8Bg");
        compare(aje.handle, "@aljazeeraenglish");
        compare(aje.title, "Al Jazeera English");
        verify(aje.avatarUrl.indexOf("https://yt3.") === 0, "avatar url normalised: " + aje.avatarUrl);
        compare(aje.url, "https://www.youtube.com/@aljazeeraenglish");
        compare(aje.kind, "channel");
    }

    // --- what the user typed ---------------------------------------------------

    function test_normalize_input() {
        var a = YouTubeParse.normalizeInput("https://www.youtube.com/watch?v=gCNeDWCI0vo");
        compare(a.kind, "video");
        compare(a.videoId, "gCNeDWCI0vo");

        var b = YouTubeParse.normalizeInput("https://youtu.be/gCNeDWCI0vo?t=30");
        compare(b.kind, "video");
        compare(b.videoId, "gCNeDWCI0vo");

        var c = YouTubeParse.normalizeInput("https://www.youtube.com/live/jfKfPfyJRdk");
        compare(c.videoId, "jfKfPfyJRdk");

        var d = YouTubeParse.normalizeInput("https://www.youtube.com/@aljazeeraenglish/live");
        compare(d.kind, "channel");
        compare(d.handle, "@aljazeeraenglish");

        var e = YouTubeParse.normalizeInput("  @LofiGirl  ");
        compare(e.kind, "channel");
        compare(e.handle, "@LofiGirl");

        var f = YouTubeParse.normalizeInput("jfKfPfyJRdk");
        compare(f.kind, "video");

        var g = YouTubeParse.normalizeInput("al jazeera english");
        compare(g.kind, "query");
        compare(g.query, "al jazeera english");

        var h = YouTubeParse.normalizeInput("");
        compare(h.kind, "empty");
    }

    // Measured 2026-11-22: with a Qt/Android user-agent YouTube answers 521 KB that has no
    // renderer in it, so the channel search silently returned nothing on the box. The UA
    // is part of the contract, so it is asserted here.
    function test_search_sends_a_desktop_user_agent() {
        verify(YouTubeParse.userAgent.indexOf("Chrome/") > 0, "a desktop user-agent is required");
        verify(YouTubeParse.userAgent.indexOf("Android") < 0, "an Android UA gets a page with no renderers");
        verify(YouTubeParse.userAgent.length > 40, "the UA must be a full browser string");
    }

    function test_requests_pin_the_language() {
        verify(YouTubeParse.acceptLanguage.indexOf("en") === 0, "the language must be pinned to English");
    }

    function test_search_urls() {
        verify(YouTubeParse.searchUrl("al jazeera", true).indexOf("sp=EgJAAQ%3D%3D") > 0, "live filter");
        verify(YouTubeParse.searchUrl("al jazeera", false).indexOf("sp=EgIQAg%3D%3D") > 0, "channel filter");
        verify(YouTubeParse.searchUrl("al jazeera", true).indexOf("al%20jazeera") > 0, "query encoded");
        // Arabic must survive the encoding.
        verify(YouTubeParse.searchUrl("الجزيرة", true).indexOf("%D8%A7") > 0, "arabic encoded");
    }

    // --- ranking (the junk problem) --------------------------------------------

    function test_rank_live_prefers_the_channel_you_typed() {
        var r = YouTubeParse.parseLiveSearch(liveFixture);
        var ranked = YouTubeParse.rankLive(r, "france 24");
        compare(ranked[0].channel, "FRANCE 24 English", "the typed channel comes first");

        var junk = [
            { channel: "Forex Signals 24/7", title: "NASDAQ LIVE", live: true },
            { channel: "Bloomberg Television", title: "Bloomberg Business News Live", live: true }
        ];
        var rk = YouTubeParse.rankLive(junk, "bloomberg");
        compare(rk[0].channel, "Bloomberg Television");
    }

    // --- resolving a channel's current live stream -----------------------------

    function test_find_channel_live_by_handle() {
        var r = YouTubeParse.parseLiveSearch(liveFixture);
        var hit = YouTubeParse.findChannelLive(r, "@aljazeeraenglish", "UCNye-wNBqNL5ZzHSJj3l8Bg");
        verify(hit !== null, "a live result was found");
        compare(hit.videoId, "gCNeDWCI0vo");
    }

    function test_find_channel_live_absent() {
        var r = YouTubeParse.parseLiveSearch(liveFixture);
        var hit = YouTubeParse.findChannelLive(r, "@nochannelhere", "UCnonexistent000000");
        compare(hit, null, "no live stream -> null, so the tile can report OFFLINE");
    }

    // --- the stored record -----------------------------------------------------

    function test_live_record_shape() {
        var r = YouTubeParse.parseLiveSearch(liveFixture);
        var rec = YouTubeParse.liveRecord(r[0], "2026-11-22T09:00:00Z");
        compare(rec.kind, "live");
        compare(rec.packageName, "channel:UCNye-wNBqNL5ZzHSJj3l8Bg");
        compare(rec.applicationName, "Al Jazeera English");
        compare(rec.videoId, "gCNeDWCI0vo");
        compare(rec.resolvedAt, "2026-11-22T09:00:00Z");
        verify(rec.avatarUrl.indexOf("https://i.ytimg.com/vi/gCNeDWCI0vo/") === 0, "tile picture is the thumb");
    }

    function test_channel_record_shape() {
        var r = YouTubeParse.parseChannelSearch(channelFixture);
        var rec = YouTubeParse.channelRecord(r[0], "2026-11-22T09:00:00Z");
        compare(rec.kind, "channel");
        compare(rec.packageName, "channel:UCNye-wNBqNL5ZzHSJj3l8Bg");
        compare(rec.videoId, "");
        verify(rec.avatarUrl.indexOf("https://yt3.") === 0, "channel tile picture is the avatar");
    }

    // --- staleness -------------------------------------------------------------

    function test_staleness() {
        var now = Date.parse("2026-11-22T10:00:00Z");
        verify(YouTubeParse.isStale("2026-11-22T09:50:00Z", now) === false, "10 min old is fresh");
        verify(YouTubeParse.isStale("2026-11-22T09:20:00Z", now) === true, "40 min old is stale");
        verify(YouTubeParse.isStale("", now) === true, "no timestamp is stale");
        verify(YouTubeParse.isStale("not a date", now) === true, "garbage timestamp is stale");
    }
}
