pragma Singleton
import QtQuick

// LiveTiles — launch, refresh and resolve for channel tiles.
//
// Everything that leaves the device lives here, in one place, so the rules are testable
// and reviewable:
//
//   launch   the URL is handed to __platform.openYouTubeUrl(), which resolves the app
//            that claims it on THIS device and pins the intent to it (measured: a bare
//            https URL opens the "Open with" chooser, a pinned one plays).
//   probe    youtube.com/oembed — 819 bytes, 40 ms. Answers 400 for an id that is gone.
//   resolve  the live search for the channel's own name, matched back by handle or
//            channel id. NOT the channel's /live page: its nearest videoId is a related
//            video (measured: HCHe6JltUQM for a stream whose id is gCNeDWCI0vo).
//
// Cost model (measured): probe 0.8 KB, resolve ~1.2 MB. A probe every 15 min for 5 tiles
// is ~200 KB/day; the 1.2 MB is paid only when a probe says the cached id is dead.
QtObject {
    id: lt

    // The player the feature was designed against. Only used to warn the user — the
    // launch itself never names a package.
    readonly property string smartTubePackage: "org.smarttube.stable"

    signal noPlayer()
    signal notLive(string title)
    signal refreshStarted(int index)
    signal refreshDone(int index, bool ok, string detail)

    function playerInstalled() {
        return __platform.isPackageInstalled(smartTubePackage);
    }

    function isChannelEntry(entry) {
        return entry && (entry.kind === "live" || entry.kind === "channel");
    }

    // --- launching -------------------------------------------------------------

    // The only place that asks the platform to play a live stream.
    function launchLive(videoId) {
        if (!videoId)
            return false;
        if (!__platform.openYouTubeUrl(YouTubeParse.watchUrl(videoId))) {
            noPlayer();
            return false;
        }
        return true;
    }

    // One press on a tile. Everything that actually opens something goes through
    // openCached(), so there is exactly one launch path in the feature.
    function press(index, model) {
        var e = model.get(index);
        if (!isChannelEntry(e))
            return false;

        if (e.kind === "channel") {
            openCached(e);
            return true;
        }

        // live: NEVER block the press on the network. With a cached id the stream opens
        // immediately and the refresh happens quietly afterwards; only a tile with no id
        // at all has to resolve first. (First version waited for the probe — on the box
        // that read as "nothing happens when I press it", measured.)
        if (e.videoId) {
            openCached(e);
            if (YouTubeParse.isStale(e.resolvedAt))
                refresh(index, model, false);
            return true;
        }
        refresh(index, model, true);
        return true;
    }

    // Opens the URL a stored entry already knows. False = nothing on the device claimed
    // it (the caller shows the reason), or the entry has no id yet.
    function openCached(entry) {
        if (!isChannelEntry(entry))
            return false;
        if (entry.kind === "live")
            return launchLive(entry.videoId);
        var url = YouTubeParse.channelOpenUrl(entry.handle, entry.channelId);
        if (!url)
            return false;
        if (!__platform.openYouTubeUrl(url)) {
            noPlayer();
            return false;
        }
        return true;
    }

    // --- probe -----------------------------------------------------------------

    function probe(videoId, cb) {
        if (!videoId) {
            cb(false);
            return;
        }
        var xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            cb(xhr.status === 200);
        };
        xhr.open("GET", YouTubeParse.oembedUrl(videoId));
        xhr.timeout = 8000;
        xhr.ontimeout = function () { cb(false); };
        xhr.send();
    }

    // --- resolve ---------------------------------------------------------------

    function resolve(entry, cb) {
        var q = entry.title || entry.handle || "";
        if (!q) {
            cb(null);
            return;
        }
        var xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            if (xhr.status !== 200) {
                cb(null);
                return;
            }
            var rows = YouTubeParse.parseLiveSearch(xhr.responseText);
            cb(YouTubeParse.findChannelLive(rows, entry.handle, entry.channelId));
        };
        xhr.open("GET", YouTubeParse.searchUrl(q, true));
        xhr.setRequestHeader("User-Agent", YouTubeParse.userAgent);
        xhr.setRequestHeader("Accept-Language", YouTubeParse.acceptLanguage);
        xhr.timeout = 20000;
        xhr.ontimeout = function () { cb(null); };
        xhr.send();
    }

    // --- refresh (the tile menu's entry, and a stale press) ---------------------

    function refresh(index, model, andLaunch) {
        var entry = model.get(index);
        if (!isChannelEntry(entry) || entry.kind !== "live")
            return;

        refreshStarted(index);

        function applyRow(row) {
            if (!row) {
                // No live stream right now: keep the cached id (it may come back) but say so.
                model.setProperty(index, "state", "offline");
                refreshDone(index, false, "offline");
                if (andLaunch)
                    notLive(entry.title || entry.handle || "");
                return;
            }
            model.setProperty(index, "videoId", row.videoId);
            model.setProperty(index, "resolvedAt", new Date().toISOString());
            model.setProperty(index, "handle", row.handle || entry.handle);
            model.setProperty(index, "channelId", row.channelId || entry.channelId);
            if (row.thumbUrl)
                model.setProperty(index, "avatarUrl", row.thumbUrl);
            model.setProperty(index, "state", "live");
            refreshDone(index, true, "live");
            if (andLaunch)
                launchLive(row.videoId);
        }

        probe(entry.videoId, function (alive) {
            if (alive) {
                model.setProperty(index, "resolvedAt", new Date().toISOString());
                model.setProperty(index, "state", "live");
                refreshDone(index, true, "fresh");
                if (andLaunch)
                    launchLive(entry.videoId);
                return;
            }
            resolve(entry, applyRow);
        });
    }
}
