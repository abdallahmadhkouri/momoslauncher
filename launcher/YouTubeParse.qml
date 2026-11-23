pragma Singleton
import QtQuick

// YouTubeParse — the pure half of the live-tiles feature.
//
// Everything here is a string function: no network, no device, no timers. That is on
// purpose — parsing a 1.2 MB YouTube search page is the part that breaks quietly when
// YouTube changes its shape, so it must be unit-testable offscreen (tests/qml/
// tst_YouTubeParse.qml runs against saved real pages).
//
// Why a window scan instead of JSON.parse: the page embeds renderer objects inside a
// much larger JS payload, and the windows are not always balanced JSON. Scanning a fixed
// window after each marker is what survives a partial/edited payload.
//
// Measured 2026-11-22: a live-filtered search page is ~1.22 MB and yields ~20
// videoRenderers; the channel filter yields ~20 channelRenderers.
QtObject {
    id: yt

    // --- small helpers ---------------------------------------------------------

    function firstMatch(text, re) {
        var m = text.match(re);
        return m ? (m.length > 1 ? m[1] : m[0]) : "";
    }

    function lastMatch(text, re) {
        var m = null;
        var g = new RegExp(re.source, "g");
        var r;
        while ((r = g.exec(text)) !== null) {
            m = r;
            if (r.index === g.lastIndex)
                g.lastIndex++;
        }
        return m ? (m.length > 1 ? m[1] : m[0]) : "";
    }

    // JSON-ish escapes inside the embedded payload: \\" \\u0026 \\n \\/ …
    function jsonUnescape(s) {
        if (!s)
            return "";
        return s.replace(/\\u([0-9a-fA-F]{4})/g, function (_, h) {
            return String.fromCharCode(parseInt(h, 16));
        }).replace(/\\n/g, " ").replace(/\\t/g, " ").replace(/\\"/g, "\"").replace(/\\\\/g, "\\");
    }

    function normAvatar(url) {
        if (!url)
            return "";
        if (url.indexOf("//") === 0)
            return "https:" + url;
        return url;
    }

    // --- URLs ------------------------------------------------------------------

    function watchUrl(videoId) {
        return "https://www.youtube.com/watch?v=" + videoId;
    }

    function channelUrl(handle) {
        if (!handle)
            return "";
        if (handle.charAt(0) !== "@")
            handle = "@" + handle;
        return "https://www.youtube.com/" + handle;
    }

    function channelIdUrl(channelId, handle) {
        if (channelId && channelId.indexOf("UC") === 0)
            return "https://www.youtube.com/channel/" + channelId;
        return channelUrl(handle);
    }

    // What a channel tile would open. Measured on the box (2026-11-22): SmartTube answers
    // BOTH forms with its search screen — /channel/UC… puts "channel" in the search box,
    // /@handle puts the handle there — because its manifest registers http/https/youtube on
    // youtube.com and nothing channel-specific. So neither form opens a channel today; the
    // handle is returned as the least-wrong reference, and channel tiles are out of v1
    // until a form exists that lands on the channel screen.
    function channelOpenUrl(handle, channelId) {
        if (handle)
            return channelUrl(handle);
        return channelIdUrl(channelId, "");
    }

    function livePageUrl(handle) {
        return channelUrl(handle) + "/live";
    }

    // YouTube answers a Qt/Android user-agent with a 521 KB shell that contains NO
    // renderers at all (measured: 0 channelRenderer / 0 videoRenderer, against 1.0 MB and
    // 21 channelRenderers for a desktop UA). The search request must therefore say it is a
    // desktop browser — without this the channel search silently returns nothing.
    readonly property string userAgent: "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"


    // The keyless search endpoints. `liveOnly` uses the page's own "Live" filter, so the
    // results are live streams; the channel mode uses the "Channel" filter.
    function searchUrl(query, liveOnly) {
        var sp = liveOnly ? "EgJAAQ%3D%3D" : "EgIQAg%3D%3D";
        return "https://www.youtube.com/results?search_query=" + encodeURIComponent(query)
                + "&sp=" + sp;
    }

    // Cheap liveness probe: 819 bytes, 40 ms (measured). 400 = the id is dead.
    function oembedUrl(videoId) {
        return "https://www.youtube.com/oembed?url="
                + encodeURIComponent(watchUrl(videoId)) + "&format=json";
    }

    // A live tile's picture. Derived from the id, so it needs no parse at all: the live
    // search page does not carry the channel avatar inside the result window (measured),
    // but i.ytimg.com answers for any id (hqdefault.jpg = 47 KB, 200).
    function thumbUrl(videoId) {
        if (!videoId)
            return "";
        return "https://i.ytimg.com/vi/" + videoId + "/hqdefault.jpg";
    }

    // --- what the user typed ---------------------------------------------------

    // Anything pasted or typed: a watch link, a share link, a /live link, a handle, a
    // channel URL, or a bare 11-character id. Everything else is a search query.
    function normalizeInput(text) {
        var t = (text || "").trim();
        if (t.length === 0)
            return { kind: "empty" };

        var id = firstMatch(t, /(?:v=|youtu\.be\/|\/live\/|\/embed\/|\/shorts\/)([A-Za-z0-9_-]{11})/);
        if (id)
            return { kind: "video", videoId: id, url: watchUrl(id) };

        if (/^[A-Za-z0-9_-]{11}$/.test(t))
            return { kind: "video", videoId: t, url: watchUrl(t) };

        var handle = firstMatch(t, /(?:youtube\.com\/)?(@[A-Za-z0-9_.\-]+)/);
        if (handle)
            return { kind: "channel", handle: handle, url: channelUrl(handle) };

        return { kind: "query", query: t };
    }

    // --- parsing a search page -------------------------------------------------

    // QML object bodies accept properties, not bare `var` declarations.
    readonly property string liveMark: "\"videoRenderer\":{"
    readonly property string channelMark: "\"channelRenderer\":{"

    function parseLiveSearch(html) {
        var out = [];
        if (!html)
            return out;
        var seen = {};
        var i = 0;
        while (true) {
            var at = html.indexOf(liveMark, i);
            if (at < 0)
                break;
            i = at + liveMark.length;
            var w = html.substr(at, 4000);
            var vid = firstMatch(w, /"videoId":"([A-Za-z0-9_-]{11})"/);
            if (!vid || seen[vid])
                continue;
            seen[vid] = true;
            var title = firstMatch(w, /"title":\{"runs":\[\{"text":"((?:[^"\\]|\\.)*)"/);
            if (!title)
                title = firstMatch(w, /"title":\{"simpleText":"((?:[^"\\]|\\.)*)"/);
            var chan = firstMatch(w, /"ownerText":\{"runs":\[\{"text":"((?:[^"\\]|\\.)*)"/);
            var handle = firstMatch(w, /"canonicalBaseUrl":"\/(@[A-Za-z0-9_.\-]+)"/);
            var avatar = firstMatch(w, /(?:https?:)?\/\/yt3\.[A-Za-z0-9_.\-]+\/[A-Za-z0-9_\-=\/]+/);
            // The owner's browse endpoint carries the channel id as well as the handle:
            // that is what lets a stored record be matched again later (resolve/refresh).
            var cid = firstMatch(w, /"browseId":"(UC[A-Za-z0-9_-]{10,})"/);
            var viewers = firstMatch(w, /"viewCountText":\{"runs":\[\{"text":"([^"]+)"\}/);
            out.push({
                          "kind": "live",
                          "videoId": vid,
                          "title": jsonUnescape(title),
                          "channel": jsonUnescape(chan),
                          "channelId": cid,
                          "handle": handle,
                          "avatarUrl": normAvatar(avatar),
                          "thumbUrl": thumbUrl(vid),
                          "viewers": jsonUnescape(viewers),
                          // Informational: the badge comes and goes between page variants, so
                          // nothing may gate a result on it (see findChannelLive).
                          "live": w.indexOf("BADGE_STYLE_TYPE_LIVE_NOW") >= 0,
                          "url": watchUrl(vid)
                      });
        }
        return out;
    }

    function parseChannelSearch(html) {
        var out = [];
        if (!html)
            return out;
        var seen = {};
        var i = 0;
        while (true) {
            var at = html.indexOf(channelMark, i);
            if (at < 0)
                break;
            i = at + channelMark.length;
            var w = html.substr(at, 3000);
            var cid = firstMatch(w, /"channelId":"(UC[A-Za-z0-9_-]{10,})"/);
            if (!cid || seen[cid])
                continue;
            seen[cid] = true;
            var title = firstMatch(w, /"title":\{"simpleText":"((?:[^"\\]|\\.)*)"/);
            var handle = firstMatch(w, /"canonicalBaseUrl":"\/(@[A-Za-z0-9_.\-]+)"/);
            var avatar = firstMatch(w, /(?:https?:)?\/\/yt3\.[A-Za-z0-9_.\-]+\/[A-Za-z0-9_\-=\/]+/);
            out.push({
                          "kind": "channel",
                          "channelId": cid,
                          "title": jsonUnescape(title),
                          "handle": handle,
                          "avatarUrl": normAvatar(avatar),
                          "url": handle ? channelUrl(handle) : ""
                      });
        }
        return out;
    }

    // Resolving a channel's *current* live stream re-uses the live search: search the
    // channel's name, then keep the result that belongs to that channel (handle first,
    // channel id second). Measured reason for not scraping the channel's /live page: its
    // videoId sits among related-video ids and the nearest one is the WRONG video (the
    // page answered HCHe6JltUQM for a stream whose id is gCNeDWCI0vo).
    // Returns "" when the channel has no live stream up.
    // Handles first, channel id second, and NO r.live gate: the LIVE badge is missing from
    // some variants of the page, so requiring it turned a live channel into "offline". The
    // search is already filtered to live streams; if the row turns out not to play, the
    // press reports it, which is better than refusing to look.
    function findChannelLive(results, handle, channelId) {
        var h = (handle || "").toLowerCase();
        for (var i = 0; i < results.length; ++i) {
            var r = results[i];
            if (h && (r.handle || "").toLowerCase() === h)
                return r;
            if (!h && channelId && r.channelId === channelId)
                return r;
        }
        for (var j = 0; j < results.length; ++j) {
            if (channelId && results[j].channelId === channelId)
                return results[j];
        }
        return null;
    }

    // --- ranking ---------------------------------------------------------------

    // The Live filter returns junk that is "always live" (24/7 forex streams): searching
    // "nasdaq" returned 12 of them. A channel whose name matches what was typed wins;
    // after that, keep the page's own order (it is YouTube's relevance).
    function rankLive(results, query) {
        var q = (query || "").toLowerCase().trim();
        if (!q)
            return results.slice();
        var scored = results.map(function (r, idx) {
            var c = (r.channel || "").toLowerCase();
            var t = (r.title || "").toLowerCase();
            var s = idx;
            if (c === q)
                s -= 3000;
            else if (c.indexOf(q) === 0)
                s -= 2000;
            else if (c.indexOf(q) >= 0)
                s -= 1500;
            else if (t.indexOf(q) >= 0)
                s -= 500;
            return { r: r, s: s };
        });
        scored.sort(function (a, b) { return a.s - b.s; });
        return scored.map(function (x) { return x.r; });
    }

    function rankChannels(results, query) {
        return rankLive(results, query);
    }

    // --- the record that gets stored -------------------------------------------

    function liveRecord(r, nowIso) {
        return {
            "kind": "live",
            "packageName": "channel:" + (r.channelId || r.handle || r.videoId),
            "applicationName": r.channel,
            "channelId": r.channelId || "",
            "handle": r.handle || "",
            "title": r.channel,
            "avatarUrl": r.thumbUrl || thumbUrl(r.videoId),
            "videoId": r.videoId,
            "resolvedAt": nowIso || new Date().toISOString(),
            "addedAt": nowIso || new Date().toISOString()
        };
    }

    function channelRecord(r, nowIso) {
        return {
            "kind": "channel",
            "packageName": "channel:" + (r.channelId || r.handle),
            "applicationName": r.title,
            "channelId": r.channelId || "",
            "handle": r.handle || "",
            "title": r.title,
            "avatarUrl": r.avatarUrl || "",
            "videoId": "",
            "resolvedAt": "",
            "addedAt": nowIso || new Date().toISOString()
        };
    }

    // A cached live id older than this is re-checked before it is used.
    readonly property int staleMs: 30 * 60 * 1000

    function isStale(resolvedAt, nowMs) {
        if (!resolvedAt)
            return true;
        var t = Date.parse(resolvedAt);
        if (isNaN(t))
            return true;
        var now = nowMs === undefined ? Date.now() : nowMs;
        return (now - t) > staleMs;
    }
}
