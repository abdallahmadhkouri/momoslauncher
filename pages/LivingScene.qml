// LivingScene.qml — a procedural, time- and weather-aware living landscape.
//
// The product's origin idea: a cosy nature scene with a small cabin whose windows light up at dusk
// and whose chimney smokes. Drawn entirely with Qt Quick primitives — no image assets, no network,
// no shaders — so it ships inside the existing QML module and renders identically on desktop,
// emulator and TV box.
//
// Driven by the SUN, not the clock: the palette is interpolated from the real solar elevation at the
// user's coordinates, so sunset at 17:10 in December and 21:40 in June both look right, latitude and
// daylight saving included.
//
// A background must never take part in navigation: `enabled: false` on the root guarantees no child
// can hold focus, swallow a key or react to a click. It is scenery, exactly like a wallpaper.
//
// quality: 1 = animated · 0 = one settled still frame (the FEATURE-MAP kill rule: below 30 fps on
// the box, the scene degrades to a still frame plus a time-of-day grade).

import QtQuick

Item {
    id: root

    // ---- inputs -----------------------------------------------------------
    property real lat: 35.0
    property real lon: 9.0
    property real hourOverride: -1        // <0 = live clock · 0..24 = frozen hour (preview/tests)
    property string conditions: "clear"   // clear · cloudy · rain · snow · fog
    property int quality: 1

    // ---- solar state ------------------------------------------------------
    property real elevation: 20            // sun elevation above the horizon, degrees
    property real azimuth: 180             // sun azimuth from north, degrees
    property real night: 0                 // 0 = day, 1 = full night
    property real stars: 0
    property real lights: 0                // cabin windows
    property real cloudCover: 0.25

    // ---- palette ----------------------------------------------------------
    property color skyTop: "#3d7fd0"
    property color skyMid: "#8fc8ee"
    property color skyHorizon: "#e8f2ff"
    property color ink: "#36503a"
    property color sunColor: "#fff6d8"

    property real horizonY: height * 0.60
    property real anim: 0                   // slow driver: twinkle, fireflies, smoke, drifting
    property real animFast: 0               // fast driver: wings, bobbing
    property real drift: 0                  // 0..1, 300 s: one driver moves every cloud
    property var ridgeFar: []
    property var ridgeMid: []

    // ---- navigation safety ------------------------------------------------
    enabled: false                          // scenery only: no focus, no keys, no clicks — ever
    clip: true

    // ---- keyframes on solar elevation -------------------------------------
    readonly property var stops: [
        { e: -18, top: "#050a18", mid: "#0a1230", hor: "#131c40", ink: "#05080f", sun: "#cfe0ff" },
        { e: -10, top: "#071030", mid: "#102050", hor: "#2a2a6a", ink: "#060a16", sun: "#cfe0ff" },
        { e: -4,  top: "#14205a", mid: "#2f3b7a", hor: "#7a4a7a", ink: "#0a0e1e", sun: "#ffd0b0" },
        { e: 0,   top: "#23306e", mid: "#6a4a86", hor: "#ff7a6a", ink: "#141026", sun: "#ffb27a" },
        { e: 3,   top: "#36407e", mid: "#a05a7a", hor: "#ff9a4a", ink: "#1c1524", sun: "#ffb07a" },
        { e: 8,   top: "#4a6aa8", mid: "#b08aa8", hor: "#ffc27a", ink: "#2a2a28", sun: "#fff0c0" },
        { e: 15,  top: "#3d7fd0", mid: "#8fc8ee", hor: "#e8f2ff", ink: "#2f4a35", sun: "#fff6d8" },
        { e: 40,  top: "#2f6fdc", mid: "#7fbcff", hor: "#d8ecff", ink: "#37543a", sun: "#ffffff" },
        { e: 75,  top: "#2568d8", mid: "#78b4ff", hor: "#d0eaff", ink: "#3a5a3c", sun: "#ffffff" }
    ]

    // ---- lifecycle --------------------------------------------------------
    Component.onCompleted: {
        ridgeFar = ridgeParams(11);
        ridgeMid = ridgeParams(29);
        updateSky();
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.quality === 1
        triggeredOnStart: true
        onTriggered: root.updateSky()
    }

    // Two slow drivers only — dozens of per-item animations cost more than the whole scene.
    NumberAnimation on anim {
        running: root.quality === 1
        from: 0
        to: Math.PI * 2
        duration: 11000
        loops: Animation.Infinite
    }
    NumberAnimation on animFast {
        running: root.quality === 1
        from: 0
        to: Math.PI * 2
        duration: 700
        loops: Animation.Infinite
    }
    NumberAnimation on drift {
        running: root.quality === 1
        from: 0
        to: 1
        duration: 300000
        loops: Animation.Infinite
    }

    // The painted layers re-read the palette on a slow grain; per-frame repaint would hitch a TV box.
    Timer {
        interval: 15000
        repeat: true
        running: root.quality === 1
        onTriggered: {
            land.requestPaint();
            cloudA.requestPaint();
            cloudB.requestPaint();
            cloudC.requestPaint();
            cloudD.requestPaint();
        }
    }

    // ======================================================================
    // Solar position — low-precision NOAA-style algorithm, ±0.1°, no tables
    // ======================================================================
    function sunPosition(date, latDeg, lonDeg) {
        var jd = date.getTime() / 86400000 + 2440587.5;
        var n = jd - 2451545.0;
        var rad = Math.PI / 180, deg = 180 / Math.PI;
        var L = (280.460 + 0.9856474 * n) % 360;
        var g = (357.528 + 0.9856003 * n) % 360;
        var lambda = L + 1.915 * Math.sin(g * rad) + 0.020 * Math.sin(2 * g * rad);
        var eps = 23.439 - 0.0000004 * n;
        var ra = Math.atan2(Math.cos(eps * rad) * Math.sin(lambda * rad), Math.cos(lambda * rad));
        var dec = Math.asin(Math.sin(eps * rad) * Math.sin(lambda * rad));
        var gmst = (18.697374558 + 24.06570982441908 * n) % 24;
        var ha = (gmst * 15 + lonDeg) * rad - ra;
        var el = Math.asin(Math.sin(latDeg * rad) * Math.sin(dec)
                           + Math.cos(latDeg * rad) * Math.cos(dec) * Math.cos(ha)) * deg;
        var az = Math.atan2(-Math.sin(ha),
                            Math.tan(dec) * Math.cos(latDeg * rad)
                            - Math.sin(latDeg * rad) * Math.cos(ha)) * deg;
        return { elevation: el, azimuth: (az + 360) % 360 };
    }

    function updateSky() {
        var d;
        if (hourOverride >= 0) {
            d = new Date();
            var hh = Math.floor(hourOverride);
            d.setHours(hh, Math.round((hourOverride - hh) * 60), 0, 0);
        } else {
            d = new Date();
        }
        var p = sunPosition(d, lat, lon);
        elevation = p.elevation;
        azimuth = p.azimuth;

        // astronomy → aesthetics
        stars = smooth(-2, -13, elevation);
        night = smooth(1, -12, elevation);
        lights = smooth(9, 2, elevation);
        cloudCover = conditions === "clear" ? 0.22
                   : conditions === "cloudy" ? 0.75
                   : (conditions === "rain" || conditions === "snow") ? 0.9 : 0.55;

        var k = keyAt(elevation);
        skyTop = mixHex(k.a.top, k.b.top, k.t);
        skyMid = mixHex(k.a.mid, k.b.mid, k.t);
        skyHorizon = mixHex(k.a.hor, k.b.hor, k.t);
        ink = mixHex(k.a.ink, k.b.ink, k.t);
        sunColor = mixHex(k.a.sun, k.b.sun, k.t);
    }

    function keyAt(e) {
        var s = stops;
        if (e <= s[0].e) return { a: s[0], b: s[0], t: 0 };
        for (var i = 1; i < s.length; i++) {
            if (e <= s[i].e) {
                var t = (e - s[i - 1].e) / (s[i].e - s[i - 1].e);
                return { a: s[i - 1], b: s[i], t: t * t * (3 - 2 * t) };
            }
        }
        return { a: s[s.length - 1], b: s[s.length - 1], t: 0 };
    }

    // ---- colour + geometry helpers ---------------------------------------
    function hexRGB(h) {
        return { r: parseInt(h.substr(1, 2), 16) / 255,
                 g: parseInt(h.substr(3, 2), 16) / 255,
                 b: parseInt(h.substr(5, 2), 16) / 255 };
    }
    function hexToColor(h) {
        var o = hexRGB(h);
        return Qt.rgba(o.r, o.g, o.b, 1);
    }
    function mixHex(a, b, t) {
        var p = hexRGB(a), q = hexRGB(b);
        return Qt.rgba(p.r + (q.r - p.r) * t, p.g + (q.g - p.g) * t, p.b + (q.b - p.b) * t, 1);
    }
    function mixC(c1, c2, t) {
        return Qt.rgba(c1.r + (c2.r - c1.r) * t,
                       c1.g + (c2.g - c1.g) * t,
                       c1.b + (c2.b - c1.b) * t, 1);
    }
    function css(c) {
        var a = c.a === undefined ? 1 : c.a;
        return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + ","
             + Math.round(c.b * 255) + "," + a.toFixed(3) + ")";
    }
    function rgbOf(c, a) {
        return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + ","
             + Math.round(c.b * 255) + "," + a + ")";
    }
    function clamp01(v) { return Math.max(0, Math.min(1, v)); }
    function smooth(e0, e1, x) {
        var t = clamp01((x - e0) / (e1 - e0));
        return t * t * (3 - 2 * t);
    }
    function lcg(seed) {
        var s = seed % 2147483647;
        if (s <= 0) s += 2147483646;
        return function () { s = (s * 16807) % 2147483647; return (s - 1) / 2147483646; };
    }
    function ridgeParams(seed) {
        var r = lcg(seed), arr = [];
        for (var i = 0; i < 5; i++)
            arr.push({ f: 0.7 + r() * 2.6, p: r() * Math.PI * 2, a: 1 / (i + 1) });
        return arr;
    }
    function ridgeVal(arr, t) {
        var v = 0, w = 0;
        for (var i = 0; i < arr.length; i++) { v += arr[i].a * Math.sin(t * 6.283 * arr[i].f + arr[i].p); w += arr[i].a; }
        return v / w;
    }
    function sunScreenX() {
        var d = ((azimuth - 180) + 540) % 360 - 180;
        return width * 0.5 + (d / 90) * width * 0.30;
    }
    // One geometry source: the canvas painting and the item layer both call these.
    function cabW() { return Math.min(width * 0.135, height * 0.175); }
    function cabX() { return width * 0.655; }
    function cabBase() { return height * 0.800; }

    // ======================================================================
    // Sky
    // ======================================================================
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: root.skyTop }
            GradientStop { position: 0.40; color: root.skyMid }
            GradientStop { position: 0.59; color: root.skyHorizon }
            GradientStop { position: 0.63; color: root.mixC(root.skyHorizon, root.hexToColor("#7a7a66"), 0.35) }
            GradientStop { position: 1.0; color: root.mixC(root.skyHorizon, root.hexToColor("#15150f"), 0.72) }
        }
    }

    // Sunset afterglow — the horizon bloom that makes dusk read as dusk.
    Item {
        readonly property real glow: root.smooth(12, 0, root.elevation) * (1 - 0.35 * root.cloudCover)
        x: root.sunScreenX() - width / 2
        y: root.horizonY - height * 0.55
        width: root.width * 1.1
        height: root.height * 0.55
        opacity: glow * 0.9

        Canvas {
            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                ctx.save();
                ctx.translate(width / 2, height * 0.62);
                ctx.scale(1, 0.30);
                var r = width * 0.42;
                var g = ctx.createRadialGradient(0, 0, r * 0.02, 0, 0, r);
                var c = root.sunColor;
                g.addColorStop(0, root.rgbOf(c, 0.55));
                g.addColorStop(0.35, root.rgbOf(c, 0.22));
                g.addColorStop(1, root.rgbOf(c, 0));
                ctx.fillStyle = g;
                ctx.beginPath();
                ctx.arc(0, 0, r, 0, Math.PI * 2);
                ctx.fill();
                ctx.restore();
            }
        }
    }

    // ======================================================================
    // Stars — one driver property, per-star phase
    // ======================================================================
    Repeater {
        model: 140
        delegate: Rectangle {
            readonly property real sx: (Math.sin(index * 12.9898) * 43758.5453 % 1 + 1) % 1
            readonly property real sy: (Math.sin(index * 78.233) * 12543.7891 % 1 + 1) % 1
            readonly property real sz: 0.9 + ((index * 37) % 7) / 7 * 2.2
            x: sx * root.width
            y: sy * root.horizonY * 0.94
            width: sz
            height: sz
            radius: sz / 2
            color: index % 9 === 0 ? "#ffe9c4" : (index % 5 === 0 ? "#cfe4ff" : "#ffffff")
            opacity: root.stars * (0.30 + 0.70 * (0.5 + 0.5 * Math.sin(root.anim * (1 + (index % 5) * 0.4) + index)))
            visible: root.stars > 0.01
        }
    }

    // A shooting star, now and then, deep night only.
    Item {
        id: shooting

        width: 3
        height: 3
        opacity: 0
        visible: root.stars > 0.6 && root.quality === 1

        SequentialAnimation {
            running: shooting.visible
            loops: Animation.Infinite
            PauseAnimation { duration: 16000 }
            NumberAnimation { target: shooting; property: "opacity"; from: 0; to: 0.95; duration: 180 }
            ParallelAnimation {
                NumberAnimation { target: shooting; property: "x"; from: root.width * 0.66; to: root.width * 0.38; duration: 850; easing.type: Easing.InQuad }
                NumberAnimation { target: shooting; property: "y"; from: root.height * 0.08; to: root.height * 0.24; duration: 850; easing.type: Easing.InQuad }
            }
            NumberAnimation { target: shooting; property: "opacity"; to: 0; duration: 320 }
            PauseAnimation { duration: 19000 }
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 52
            height: 1.6
            radius: 1
            rotation: -16
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 1; color: "#ffffff" }
            }
        }
    }

    // ======================================================================
    // Sun
    // ======================================================================
    Item {
        x: root.sunScreenX() - width / 2
        y: root.horizonY - (root.elevation / 90) * root.horizonY * 0.92 - height / 2
        width: Math.min(root.width, root.height) * 0.38
        height: width
        opacity: root.elevation > -2
                 ? root.smooth(-2, 2, root.elevation) * (1 - 0.45 * root.cloudCover) : 0

        Canvas {
            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var r = width / 2;
                var c = root.sunColor;
                var g = ctx.createRadialGradient(r, r, r * 0.02, r, r, r);
                g.addColorStop(0, root.rgbOf(c, 0.98));
                g.addColorStop(0.13, root.rgbOf(c, 0.62));
                g.addColorStop(0.34, root.rgbOf(c, 0.16));
                g.addColorStop(1, root.rgbOf(c, 0));
                ctx.fillStyle = g;
                ctx.beginPath();
                ctx.arc(r, r, r, 0, Math.PI * 2);
                ctx.fill();
            }
        }
    }

    // ======================================================================
    // Moon
    // ======================================================================
    Item {
        readonly property real el: Math.max(-6, -root.elevation * 0.75 + 8)
        x: root.width - root.sunScreenX() - width / 2
        y: root.horizonY - (el / 90) * root.horizonY * 0.92 - height / 2
        width: Math.min(root.width, root.height) * 0.26
        height: width
        opacity: root.smooth(2, -6, root.elevation)

        Canvas {
            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var r = width / 2;
                var g = ctx.createRadialGradient(r, r, r * 0.04, r, r, r);
                g.addColorStop(0, "rgba(240,246,255,0.60)");
                g.addColorStop(0.30, "rgba(200,220,255,0.18)");
                g.addColorStop(1, "rgba(180,200,255,0)");
                ctx.fillStyle = g;
                ctx.beginPath();
                ctx.arc(r, r, r, 0, Math.PI * 2);
                ctx.fill();

                var d = r * 0.32;
                var mg = ctx.createRadialGradient(r - d * 0.3, r - d * 0.3, d * 0.1, r, r, d);
                mg.addColorStop(0, "rgba(255,253,245,1)");
                mg.addColorStop(1, "rgba(228,234,246,0.94)");
                ctx.fillStyle = mg;
                ctx.beginPath();
                ctx.arc(r, r, d, 0, Math.PI * 2);
                ctx.fill();

                ctx.fillStyle = "rgba(198,205,222,0.45)";
                ctx.beginPath(); ctx.arc(r - d * 0.26, r - d * 0.08, d * 0.20, 0, 6.283); ctx.fill();
                ctx.beginPath(); ctx.arc(r + d * 0.28, r + d * 0.26, d * 0.13, 0, 6.283); ctx.fill();
                ctx.beginPath(); ctx.arc(r + d * 0.05, r + d * 0.45, d * 0.09, 0, 6.283); ctx.fill();
            }
        }
    }

    // ======================================================================
    // Clouds — puffy, drifting all day, tinted by the sky
    // ======================================================================
    function paintCloud(ctx, W, H, seed, alpha) {
        ctx.reset();
        var r = lcg(seed);
        var puffs = 7;
        var base = H * 0.78;
        var tint = mixC(skyHorizon, hexToColor("#ffffff"), 0.88);
        var shade = mixC(tint, ink, 0.45);
        for (var i = 0; i < puffs; i++) {
            var u = (i + 0.5) / puffs;
            var radius = H * (0.30 + r() * 0.22) * (1 - Math.abs(u - 0.5) * 0.55);
            var cx = W * (0.10 + 0.80 * u);
            var cy = base - radius * 0.85;
            var g = ctx.createRadialGradient(cx, cy - radius * 0.25, radius * 0.05, cx, cy, radius);
            g.addColorStop(0, root.rgbOf(tint, alpha));
            g.addColorStop(0.70, root.rgbOf(tint, alpha * 0.92));
            g.addColorStop(1, root.rgbOf(shade, 0));
            ctx.fillStyle = g;
            ctx.beginPath();
            ctx.arc(cx, cy, radius, 0, Math.PI * 2);
            ctx.fill();
        }
    }

    Item {
        id: cumulusA

        width: root.width * 0.30
        height: width * 0.46
        y: root.horizonY * (0.06 + 0.02 * Math.sin(root.anim * 0.30))

        Canvas {
            id: cloudA
            anchors.fill: parent
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: root.paintCloud(getContext("2d"), width, height, 3, 0.95)
        }
        x: -width + (((root.drift * 1.0 + 0.02) % 1) * (root.width + width))
    }

    Item {
        id: cumulusB

        width: root.width * 0.22
        height: width * 0.48
        y: root.horizonY * (0.20 + 0.03 * Math.sin(root.anim * 0.22 + 1))

        Canvas {
            id: cloudB
            anchors.fill: parent
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: root.paintCloud(getContext("2d"), width, height, 17, 0.85)
        }
        x: -width + (((root.drift * 0.72 + 0.38) % 1) * (root.width + width))
    }

    Item {
        id: cumulusC

        width: root.width * 0.40
        height: width * 0.40
        y: root.horizonY * (0.02 + 0.02 * Math.sin(root.anim * 0.18 + 2.4))

        Canvas {
            id: cloudC
            anchors.fill: parent
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: root.paintCloud(getContext("2d"), width, height, 41, 0.75)
        }
        x: -width + (((root.drift * 1.28 + 0.61) % 1) * (root.width + width))
    }

    Item {
        id: cumulusD

        width: root.width * 0.16
        height: width * 0.50
        y: root.horizonY * (0.30 + 0.02 * Math.sin(root.anim * 0.26 + 4))

        Canvas {
            id: cloudD
            anchors.fill: parent
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onPaint: root.paintCloud(getContext("2d"), width, height, 61, 0.70)
        }
        x: -width + (((root.drift * 0.55 + 0.84) % 1) * (root.width + width))
    }

    // ======================================================================
    // Birds — a flock crosses the valley, wings flapping
    // ======================================================================
    Item {
        id: flock

        width: root.width * 0.5
        height: root.height * 0.18
        opacity: root.smooth(-1, 6, root.elevation)
        visible: root.quality === 1 && root.elevation > -1

        SequentialAnimation on x {
            running: flock.visible
            loops: Animation.Infinite
            PauseAnimation { duration: 9000 }
            NumberAnimation { from: -flock.width; to: root.width * 1.05; duration: 26000; easing.type: Easing.InOutSine }
            PauseAnimation { duration: 14000 }
        }
        NumberAnimation on y {
            running: flock.visible
            from: root.horizonY * 0.16
            to: root.horizonY * 0.26
            duration: 9000
            loops: Animation.Infinite
            easing.type: Easing.InOutSine
        }

        Repeater {
            model: 7
            delegate: Item {
                readonly property real sc: 0.7 + 0.3 * ((index * 5) % 3) / 3
                x: (index % 4) * 26 + (index > 3 ? 14 : 0)
                y: Math.abs(index - 3) * 13 + (index > 4 ? 18 : 0) + Math.sin(root.anim * 0.9 + index) * 3
                width: 22 * sc
                height: 10 * sc

                Rectangle {
                    x: 0
                    y: parent.height * 0.5
                    width: parent.width * 0.5
                    height: Math.max(1.4, parent.height * 0.16)
                    color: root.mixC(root.ink, root.hexToColor("#000000"), 0.35)
                    transformOrigin: Item.Right
                    rotation: -18 + 16 * Math.sin(root.animFast)
                }
                Rectangle {
                    x: parent.width * 0.5
                    y: parent.height * 0.5
                    width: parent.width * 0.5
                    height: Math.max(1.4, parent.height * 0.16)
                    color: root.mixC(root.ink, root.hexToColor("#000000"), 0.35)
                    transformOrigin: Item.Left
                    rotation: 18 - 16 * Math.sin(root.animFast)
                }
            }
        }
    }

    // ======================================================================
    // Landscape — painted once, repainted on a 15 s grain
    // ======================================================================
    Canvas {
        id: land

        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: root.paintLandscape(getContext("2d"), width, height)
    }

    function paintLandscape(ctx, W, H) {
        ctx.reset();
        var hz = H * 0.60;
        var far = mixC(ink, skyHorizon, 0.52);
        var mid = mixC(mixC(ink, hexToColor("#3f8a52"), 0.45), skyHorizon, 0.20);
        var near = mixC(mixC(ink, hexToColor("#3f8a3f"), 0.55), hexToColor("#000000"), 0.35 * night);

        // --- far range -------------------------------------------------------
        ctx.beginPath();
        ctx.moveTo(0, hz);
        for (var x = 0; x <= W; x += 3) {
            var y1 = hz - H * 0.05 - (0.10 + 0.30 * (0.5 + 0.5 * ridgeVal(ridgeFar, x / W))) * H * 0.22;
            ctx.lineTo(x, y1);
        }
        ctx.lineTo(W, hz);
        ctx.closePath();
        ctx.fillStyle = css(far);
        ctx.fill();

        // haze at the foot of the far range
        var hg = ctx.createLinearGradient(0, hz - H * 0.20, 0, hz);
        hg.addColorStop(0, rgbOf(skyHorizon, 0));
        hg.addColorStop(1, rgbOf(mixC(skyHorizon, hexToColor("#ffffff"), 0.18), 0.80));
        ctx.fillStyle = hg;
        ctx.fillRect(0, hz - H * 0.20, W, H * 0.20);

        // --- mid range -------------------------------------------------------
        ctx.beginPath();
        ctx.moveTo(0, hz + 2);
        for (var x2 = 0; x2 <= W; x2 += 3) {
            var y2 = hz - (0.02 + 0.17 * (0.5 + 0.5 * ridgeVal(ridgeMid, x2 / W + 0.13))) * H;
            ctx.lineTo(x2, y2);
        }
        ctx.lineTo(W, hz + H * 0.02);
        ctx.closePath();
        ctx.fillStyle = css(mid);
        ctx.fill();

        // --- lake ------------------------------------------------------------
        var lakeTop = hz + H * 0.010, lakeBot = H * 0.735;
        var lg = ctx.createLinearGradient(0, lakeTop, 0, lakeBot);
        lg.addColorStop(0, css(mixC(skyHorizon, ink, 0.22)));
        lg.addColorStop(0.35, css(mixC(skyHorizon, ink, 0.55)));
        lg.addColorStop(1, css(mixC(ink, hexToColor("#000000"), 0.10)));
        ctx.fillStyle = lg;
        // a wavy shore, never a ruler-straight edge: a hard horizontal line behind the cabin
        // reads as a stray line painted across the facade
        ctx.beginPath();
        ctx.moveTo(0, lakeBot);
        for (var sh = 0; sh <= W; sh += 6)
            ctx.lineTo(sh, lakeTop + Math.sin(sh / W * 7.3) * H * 0.007 + Math.sin(sh / W * 17.0) * H * 0.003);
        ctx.lineTo(W, lakeBot);
        ctx.closePath();
        ctx.fill();
        // haze on the far shore so the transition is atmospheric, not a seam
        var shg = ctx.createLinearGradient(0, lakeTop - H * 0.030, 0, lakeTop + H * 0.030);
        shg.addColorStop(0, rgbOf(skyHorizon, 0.28));
        shg.addColorStop(0.5, rgbOf(skyHorizon, 0.10));
        shg.addColorStop(1, rgbOf(skyHorizon, 0));
        ctx.fillStyle = shg;
        ctx.fillRect(0, lakeTop - H * 0.030, W, H * 0.060);

        // soft sun path on the water
        var sx = sunScreenX();
        ctx.save();
        ctx.beginPath();
        ctx.rect(0, lakeTop, W, lakeBot - lakeTop);
        ctx.clip();
        ctx.translate(sx, lakeTop);
        ctx.scale(0.22, 1);
        var gr = (lakeBot - lakeTop) * 1.1;
        var glint = ctx.createRadialGradient(0, 0, 1, 0, 0, gr);
        glint.addColorStop(0, rgbOf(sunColor, 0.55 * (1 - night) * (1 - 0.4 * cloudCover)));
        glint.addColorStop(0.45, rgbOf(sunColor, 0.14 * (1 - night)));
        glint.addColorStop(1, rgbOf(sunColor, 0));
        ctx.fillStyle = glint;
        ctx.beginPath();
        ctx.arc(0, 0, gr, 0, Math.PI * 2);
        ctx.fill();
        ctx.restore();

        // ripples
        for (var rp = 0; rp < 30; rp++) {
            var ry = lakeTop + (lakeBot - lakeTop) * Math.pow((rp % 15) / 15, 0.9) + (rp > 14 ? 4 : 0);
            var rw = W * (0.04 + 0.17 * ((rp * 37) % 11) / 11);
            var rx = W * 0.5 + (((rp * 13) % 9) - 4) * W * 0.057;
            ctx.strokeStyle = rgbOf(mixC(skyHorizon, hexToColor("#ffffff"), 0.5), 0.09 + 0.05 * ((rp * 7) % 5) / 5);
            ctx.lineWidth = Math.max(1, H * 0.0018);
            ctx.beginPath();
            ctx.moveTo(rx - rw / 2, ry);
            ctx.lineTo(rx + rw / 2, ry);
            ctx.stroke();
        }

        // --- foreground bank --------------------------------------------------
        ctx.beginPath();
        ctx.moveTo(0, H);
        ctx.lineTo(0, H * 0.730);
        for (var x3 = 0; x3 <= W; x3 += 6) {
            var y3 = H * 0.730 - Math.sin(x3 / W * 2.2 + 0.6) * H * 0.016 - Math.sin(x3 / W * 5.5) * H * 0.006;
            ctx.lineTo(x3, y3);
        }
        ctx.lineTo(W, H);
        ctx.closePath();
        ctx.fillStyle = css(near);
        ctx.fill();

        // warm reflection of the cabin windows on the lake
        if (lights > 0.05) {
            ctx.save();
            ctx.translate(W * 0.72, lakeTop);
            ctx.scale(0.10, 1);
            var rr = (lakeBot - lakeTop) * 0.9;
            var rgr = ctx.createRadialGradient(0, 0, 1, 0, 0, rr);
            rgr.addColorStop(0, "rgba(255,186,110," + (0.34 * lights) + ")");
            rgr.addColorStop(0.5, "rgba(255,170,90," + (0.09 * lights) + ")");
            rgr.addColorStop(1, "rgba(255,160,80,0)");
            ctx.fillStyle = rgr;
            ctx.beginPath();
            ctx.arc(0, 0, rr, 0, Math.PI * 2);
            ctx.fill();
            ctx.restore();
        }

        // --- the path to the door ---------------------------------------------
        var cw = cabW() * 1.20;
        var cxc = cabX() + cw * 0.50;
        var pg = ctx.createLinearGradient(0, H * 0.80, 0, H);
        pg.addColorStop(0, css(mixC(mixC(ink, hexToColor("#000000"), 0.1), hexToColor("#c8a878"), 0.24)));
        pg.addColorStop(1, css(mixC(mixC(ink, hexToColor("#000000"), 0.25), hexToColor("#c8a878"), 0.12)));
        ctx.fillStyle = pg;
        ctx.beginPath();
        ctx.moveTo(cxc - cw * 0.09, H * 0.800);
        ctx.quadraticCurveTo(cxc - cw * 0.10, H * 0.90, cxc - W * 0.075, H);
        ctx.lineTo(cxc + W * 0.085, H);
        ctx.quadraticCurveTo(cxc + cw * 0.13, H * 0.90, cxc + cw * 0.11, H * 0.800);
        ctx.closePath();
        ctx.fill();

        // --- fence along the path ---------------------------------------------
        ctx.strokeStyle = css(mixC(ink, hexToColor("#000000"), 0.30));
        ctx.lineWidth = Math.max(1.2, H * 0.0035);
        for (var f = 0; f < 7; f++) {
            var fx = cxc - cw * (0.70 + f * 0.20);
            var fy = H * (0.86 + f * 0.018);
            ctx.beginPath();
            ctx.moveTo(fx, fy);
            ctx.lineTo(fx + W * 0.004, fy - H * 0.035);
            ctx.stroke();
        }

        // --- flowers on the bank ----------------------------------------------
        var petalColors = ["#ffd166", "#ff8fab", "#c8b6ff", "#ffffff", "#ffb703"];
        for (var fl = 0; fl < 46; fl++) {
            var fx2 = W * (((fl * 0.6180339) % 1));
            var fy2 = H * (0.83 + 0.16 * ((fl * 0.381966) % 1));
            var fh = H * (0.012 + 0.010 * ((fl * 11) % 5) / 5);
            ctx.strokeStyle = css(mixC(ink, hexToColor("#2a4a2a"), 0.35));
            ctx.lineWidth = Math.max(1, H * 0.0016);
            ctx.beginPath();
            ctx.moveTo(fx2, fy2);
            ctx.lineTo(fx2, fy2 - fh);
            ctx.stroke();
            var pr = Math.max(1.6, H * 0.0042);
            ctx.fillStyle = petalColors[fl % petalColors.length];
            ctx.globalAlpha = 0.65 + 0.30 * (1 - night);
            for (var pt = 0; pt < 5; pt++) {
                var pa = pt * 1.2566;
                ctx.beginPath();
                ctx.arc(fx2 + Math.cos(pa) * pr, fy2 - fh + Math.sin(pa) * pr, pr * 0.78, 0, Math.PI * 2);
                ctx.fill();
            }
            ctx.globalAlpha = 1;
            ctx.fillStyle = css(mixC(hexToColor("#ffe066"), ink, 0.05));
            ctx.beginPath();
            ctx.arc(fx2, fy2 - fh, pr * 0.62, 0, Math.PI * 2);
            ctx.fill();
        }

        // --- grass tufts -------------------------------------------------------
        ctx.strokeStyle = css(mixC(ink, hexToColor("#000000"), 0.02));
        ctx.lineWidth = Math.max(1, H * 0.002);
        for (var g = 0; g < 130; g++) {
            var gx = W * (((g * 0.6180339) % 1));
            var gy = H * (0.87 + 0.13 * ((g * 0.381966) % 1));
            var gh = H * (0.006 + 0.013 * ((g * 13) % 7) / 7);
            ctx.beginPath();
            ctx.moveTo(gx, gy);
            ctx.quadraticCurveTo(gx + gh * 0.25, gy - gh * 0.7, gx + gh * 0.55, gy - gh);
            ctx.stroke();
        }

        // --- tree line ----------------------------------------------------------
        ctx.fillStyle = css(mixC(ink, hexToColor("#000000"), 0.42));
        var clusters = [[0.02, 0.20, 9], [0.29, 0.43, 7], [0.54, 0.71, 8], [0.87, 0.99, 5]];
        for (var c = 0; c < clusters.length; c++) {
            var c0 = clusters[c][0], c1 = clusters[c][1], n = clusters[c][2];
            for (var i = 0; i < n; i++) {
                var u = (i + 0.5) / n;
                var tx = W * (c0 + (c1 - c0) * u + (i % 3 - 1) * 0.006);
                var th = H * (0.016 + 0.020 * ((i * 7 + c * 3) % 5) / 5);
                pine(ctx, tx, hz + H * 0.004 + (i % 2) * H * 0.002, th, ((i % 5) - 2) * 0.02);
            }
        }
        var nearTrees = [0.030, 0.068, 0.104, 0.150, 0.196, 0.238, 0.290, 0.335, 0.385, 0.440, 0.492,
                         0.858, 0.902, 0.950];
        for (var j = 0; j < nearTrees.length; j++) {
            var base = H * (0.808 + 0.012 * ((j * 7) % 3) / 3);
            var hh = H * (0.115 + 0.080 * ((j * 13) % 7) / 7);
            var lean = (((j * 17) % 7) - 3) * 0.012;
            if (j % 5 === 2)
                leafy(ctx, W * nearTrees[j], base, hh * 0.82);
            else
                pine(ctx, W * nearTrees[j], base, hh, lean);
        }
    }

    function pine(ctx, cx, baseY, h, lean) {
        var w = h * 0.32;
        var tip = cx + h * (lean || 0);
        ctx.beginPath();
        ctx.moveTo(tip, baseY - h);
        ctx.lineTo(tip + w * 0.55, baseY - h * 0.55);
        ctx.lineTo(tip + w * 0.34, baseY - h * 0.55);
        ctx.lineTo(tip + w * 0.82, baseY - h * 0.24);
        ctx.lineTo(tip + w * 0.50, baseY - h * 0.24);
        ctx.lineTo(cx + w, baseY);
        ctx.lineTo(cx - w, baseY);
        ctx.lineTo(tip - w * 0.50, baseY - h * 0.24);
        ctx.lineTo(tip - w * 0.82, baseY - h * 0.24);
        ctx.lineTo(tip - w * 0.34, baseY - h * 0.55);
        ctx.lineTo(tip - w * 0.55, baseY - h * 0.55);
        ctx.closePath();
        ctx.fill();
    }

    function leafy(ctx, cx, baseY, h) {
        ctx.beginPath();
        ctx.moveTo(cx - h * 0.045, baseY);
        ctx.lineTo(cx - h * 0.022, baseY - h * 0.45);
        ctx.lineTo(cx + h * 0.022, baseY - h * 0.45);
        ctx.lineTo(cx + h * 0.045, baseY);
        ctx.closePath();
        ctx.fill();
        var r = h * 0.27;
        ctx.beginPath(); ctx.arc(cx, baseY - h * 0.62, r, 0, Math.PI * 2); ctx.fill();
        ctx.beginPath(); ctx.arc(cx - r * 0.66, baseY - h * 0.50, r * 0.74, 0, Math.PI * 2); ctx.fill();
        ctx.beginPath(); ctx.arc(cx + r * 0.66, baseY - h * 0.52, r * 0.70, 0, Math.PI * 2); ctx.fill();
    }

    // ======================================================================
    // Boat on the lake — hull, mast, a small sail, a lantern at night
    // ======================================================================
    Item {
        id: boat

        readonly property real bw: root.width * 0.062
        width: bw
        height: bw * 0.95
        x: root.width * 0.560 + Math.sin(root.anim * 0.05) * root.width * 0.008
        y: root.height * 0.652 + Math.sin(root.anim * 0.35) * 2
        rotation: Math.sin(root.anim * 0.35) * 1.4

        Canvas {
            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var W = width, H = height;

                // waterline shadow, so the hull sits *in* the water
                ctx.fillStyle = root.css(root.mixC(root.hexToColor("#2a3440"), root.ink, 0.30));
                ctx.globalAlpha = 0.35;
                ctx.beginPath();
                ctx.save();
                ctx.translate(W * 0.5, H * 0.86);
                ctx.scale(W * 0.52, H * 0.06);
                ctx.arc(0, 0, 1, 0, Math.PI * 2);
                ctx.restore();
                ctx.fill();
                ctx.globalAlpha = 1;

                // mast
                ctx.strokeStyle = root.css(root.mixC(root.hexToColor("#6a4a2c"), root.ink, 0.25));
                ctx.lineWidth = Math.max(1.2, W * 0.045);
                ctx.beginPath();
                ctx.moveTo(W * 0.42, H * 0.78);
                ctx.lineTo(W * 0.42, H * 0.06);
                ctx.stroke();

                // sail
                ctx.fillStyle = root.css(root.mixC(root.hexToColor("#f6efe0"), root.sunColor, 0.22));
                ctx.beginPath();
                ctx.moveTo(W * 0.44, H * 0.10);
                ctx.lineTo(W * 0.86, H * 0.66);
                ctx.lineTo(W * 0.44, H * 0.72);
                ctx.closePath();
                ctx.fill();

                // hull
                ctx.fillStyle = root.css(root.mixC(root.hexToColor("#8a5a33"), root.ink, 0.20));
                ctx.beginPath();
                ctx.moveTo(W * 0.05, H * 0.74);
                ctx.quadraticCurveTo(W * 0.48, H * 1.02, W * 0.95, H * 0.74);
                ctx.lineTo(W * 0.86, H * 0.64);
                ctx.quadraticCurveTo(W * 0.48, H * 0.86, W * 0.14, H * 0.64);
                ctx.closePath();
                ctx.fill();
            }
        }
        // lantern at the stern
        Rectangle {
            visible: root.lights > 0.1
            x: parent.width * 0.14
            y: parent.height * 0.56
            width: parent.width * 0.11
            height: width
            radius: width / 2
            color: "#ffca7a"
            opacity: root.lights * (0.7 + 0.3 * Math.sin(root.anim * 2))
        }
    }

    // ======================================================================
    // Butterflies — day only, near the flowers
    // ======================================================================
    Repeater {
        model: 3
        delegate: Item {
            readonly property real ph: index * 2.1
            readonly property real fs: root.height * 0.012
            width: fs
            height: fs
            visible: root.quality === 1 && root.elevation > 6
            opacity: root.smooth(6, 12, root.elevation)
            x: root.width * (0.12 + 0.22 * index) + Math.sin(root.anim * 0.9 + ph) * root.width * 0.05
            y: root.height * 0.80 + Math.cos(root.anim * 1.1 + ph) * root.height * 0.05

            Rectangle {
                x: 0
                y: 0
                width: parent.width * 0.55
                height: parent.height * 0.8
                radius: width / 2
                color: index % 2 === 0 ? "#ffd166" : "#ff9ec4"
                transformOrigin: Item.Right
                rotation: -30 * Math.sin(root.animFast * 1.6 + ph)
            }
            Rectangle {
                x: parent.width * 0.45
                y: 0
                width: parent.width * 0.55
                height: parent.height * 0.8
                radius: width / 2
                color: index % 2 === 0 ? "#ffd166" : "#ff9ec4"
                transformOrigin: Item.Left
                rotation: 30 * Math.sin(root.animFast * 1.6 + ph)
            }
        }
    }

    // ======================================================================
    // Cabin — clean gable, chimney through the roof, lit windows, lantern
    // ======================================================================
    Item {
        id: cabin

        readonly property real w: root.cabW() * 1.20
        readonly property real eaveY: height * 0.40
        width: w
        height: w * 1.48
        x: root.cabX()
        y: root.cabBase() - height

        // chimney sits BEHIND the roof body, so its base is hidden inside the roof volume
        Rectangle {
            x: parent.width * 0.60
            y: parent.height * 0.012
            width: parent.width * 0.085
            height: parent.height * 0.30
            color: root.mixC(root.hexToColor("#5a4636"), root.ink, 0.28)

            Rectangle {
                x: -parent.width * 0.16
                y: 0
                width: parent.width * 1.32
                height: parent.height * 0.10
                color: root.mixC(root.hexToColor("#3d2f24"), root.ink, 0.20)
            }
        }

        // body
        Rectangle {
            x: parent.width * 0.08
            y: parent.eaveY
            width: parent.width * 0.84
            height: parent.height - parent.eaveY
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: root.mixC(root.hexToColor("#8a6a4c"), root.ink, 0.18) }
                GradientStop { position: 0.55; color: root.mixC(root.hexToColor("#6b5038"), root.ink, 0.26) }
                GradientStop { position: 1; color: root.mixC(root.hexToColor("#3f2f22"), root.ink, 0.34) }
            }
        }

        // plank joints: two verticals and two low horizontals, clear of the windows
        Repeater {
            model: 2
            delegate: Rectangle {
                x: cabin.width * (index === 0 ? 0.335 : 0.665)
                y: cabin.height * 0.43
                width: Math.max(1, cabin.width * 0.008)
                height: cabin.height * 0.55
                color: root.mixC(root.hexToColor("#000000"), root.ink, 0.25)
                opacity: 0.16
            }
        }
        Repeater {
            model: 2
            delegate: Rectangle {
                x: cabin.width * 0.11
                y: cabin.height * (index === 0 ? 0.905 : 0.955)
                width: cabin.width * 0.78
                height: Math.max(1, cabin.height * 0.004)
                color: root.mixC(root.hexToColor("#000000"), root.ink, 0.25)
                opacity: 0.16
            }
        }

        // gable end wall — the triangle under the roof, filled like the rest of the cabin
        Canvas {
            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var W = width, H = height;
                var apex = H * 0.02, eave = H * 0.40;
                ctx.beginPath();
                ctx.moveTo(W * 0.08, eave + H * 0.01);
                ctx.lineTo(W * 0.5, apex + H * 0.06);
                ctx.lineTo(W * 0.92, eave + H * 0.01);
                ctx.closePath();
                var gg = ctx.createLinearGradient(0, apex, 0, eave);
                gg.addColorStop(0, root.css(root.mixC(root.hexToColor("#7d5f42"), root.ink, 0.20)));
                gg.addColorStop(1, root.css(root.mixC(root.hexToColor("#5d4530"), root.ink, 0.28)));
                ctx.fillStyle = gg;
                ctx.fill();
                // trim plank under the ridge
                ctx.strokeStyle = root.css(root.mixC(root.hexToColor("#3f2f22"), root.ink, 0.25));
                ctx.lineWidth = Math.max(1, H * 0.006);
                ctx.beginPath();
                ctx.moveTo(W * 0.08, eave + H * 0.01);
                ctx.lineTo(W * 0.5, apex + H * 0.06);
                ctx.lineTo(W * 0.92, eave + H * 0.01);
                ctx.stroke();
            }
        }

        // roof — a solid band of tiles overhanging both eaves, apex on the ridge
        Canvas {
            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var W = width, H = height;
                var apex = H * 0.02, eave = H * 0.40, over = W * 0.11;
                var thick = H * 0.085;
                var eaveY = eave + H * 0.02;

                ctx.beginPath();
                ctx.moveTo(W * 0.5, apex);
                ctx.lineTo(W + over, eaveY);
                ctx.lineTo(W + over, eaveY + thick);
                ctx.lineTo(W * 0.5, apex + thick);
                ctx.lineTo(-over, eaveY + thick);
                ctx.lineTo(-over, eaveY);
                ctx.closePath();
                ctx.fillStyle = root.css(root.mixC(root.hexToColor("#7a4630"), root.ink, 0.18));
                ctx.fill();

                // tile courses, drawn along the slope
                var rows = 3;
                for (var r = 1; r <= rows; r++) {
                    var t = r / (rows + 1);
                    ctx.strokeStyle = root.css(root.mixC(root.hexToColor("#2e1e14"), root.ink, 0.22));
                    ctx.lineWidth = Math.max(1, H * 0.004);
                    ctx.globalAlpha = 0.35;
                    ctx.beginPath();
                    ctx.moveTo(W * 0.5 - (W * 0.5 + over) * t, apex + thick * t);
                    ctx.lineTo(W * 0.5 + (W * 0.5 + over) * t, apex + thick * t);
                    ctx.stroke();
                    ctx.globalAlpha = 1;
                }

                // fascia edge and a ridge highlight that catches the sky
                ctx.strokeStyle = root.css(root.mixC(root.hexToColor("#c09070"), root.skyHorizon, 0.35));
                ctx.lineWidth = Math.max(1, H * 0.007);
                ctx.beginPath();
                ctx.moveTo(-over, eaveY);
                ctx.lineTo(W * 0.5, apex);
                ctx.lineTo(W + over, eaveY);
                ctx.stroke();
                // eave shadow, drawn as a soft gradient inside the wall — not a hard stroke that
                // runs past the roof line (a crisp line there reads as a render artefact)
                var sg = ctx.createLinearGradient(0, eaveY + thick, 0, eaveY + thick + H * 0.05);
                sg.addColorStop(0, root.css(root.mixC(root.hexToColor("#000000"), root.ink, 0.2)));
                sg.addColorStop(1, "rgba(0,0,0,0)");
                ctx.fillStyle = sg;
                ctx.fillRect(W * 0.06, eaveY + thick, W * 0.88, H * 0.05);
            }
        }

        // window: left
        Item {
            id: winL

            x: parent.width * 0.16
            y: parent.height * 0.52
            width: parent.width * 0.22
            height: width

            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: 1
                color: root.mixHex("#241c14", "#ffc06a", root.lights)
                opacity: 0.55 + 0.45 * root.lights
            }
            Rectangle {
                anchors.fill: parent
                color: "transparent"
                border.color: root.mixC(root.hexToColor("#241a12"), root.hexToColor("#000000"), 0.3)
                border.width: Math.max(1, width * 0.06)
            }
            Rectangle {
                anchors.centerIn: parent
                width: Math.max(1, parent.width * 0.06)
                height: parent.height
                color: root.mixC(root.hexToColor("#241a12"), root.hexToColor("#000000"), 0.3)
            }
            Rectangle {
                anchors.centerIn: parent
                width: parent.width
                height: Math.max(1, parent.height * 0.06)
                color: root.mixC(root.hexToColor("#241a12"), root.hexToColor("#000000"), 0.3)
            }
        }

        // window: right
        Item {
            id: winR

            x: parent.width * 0.66
            y: parent.height * 0.52
            width: parent.width * 0.18
            height: width

            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: 1
                color: root.mixHex("#241c14", "#ffc06a", root.lights)
                opacity: 0.55 + 0.45 * root.lights
            }
            Rectangle {
                anchors.fill: parent
                color: "transparent"
                border.color: root.mixC(root.hexToColor("#241a12"), root.hexToColor("#000000"), 0.3)
                border.width: Math.max(1, width * 0.06)
            }
            Rectangle {
                anchors.centerIn: parent
                width: Math.max(1, parent.width * 0.06)
                height: parent.height
                color: root.mixC(root.hexToColor("#241a12"), root.hexToColor("#000000"), 0.3)
            }
            Rectangle {
                anchors.centerIn: parent
                width: parent.width
                height: Math.max(1, parent.height * 0.06)
                color: root.mixC(root.hexToColor("#241a12"), root.hexToColor("#000000"), 0.3)
            }
        }

        // door: dark timber, brass knob, warm seam, stone step
        Rectangle {
            x: parent.width * 0.435
            y: parent.height * 0.655
            width: parent.width * 0.18
            height: parent.height * 0.345
            color: root.mixC(root.hexToColor("#160f0a"), root.hexToColor("#000000"), 0.2)
            border.color: root.mixC(root.hexToColor("#6a5038"), root.ink, 0.25)
            border.width: Math.max(1, width * 0.07)
            radius: 1
        }
        Rectangle {
            x: parent.width * 0.492
            y: parent.height * 0.812
            width: parent.width * 0.028
            height: width
            radius: width / 2
            color: "#d8b070"
            opacity: 0.85
        }
        Rectangle {
            x: parent.width * 0.445
            y: parent.height * 0.978
            width: parent.width * 0.16
            height: parent.height * 0.012
            color: "#ffb86a"
            opacity: 0.15 + 0.85 * root.lights
        }
        Rectangle {
            x: parent.width * 0.415
            y: parent.height * 0.992
            width: parent.width * 0.22
            height: parent.height * 0.018
            radius: 1
            color: root.mixC(root.hexToColor("#4a4a40"), root.ink, 0.30)
        }

        // porch lantern — hung low, clear of the window and the door frame
        Item {
            x: parent.width * 0.383
            y: parent.height * 0.700
            width: parent.width * 0.045
            height: width * 1.35

            Rectangle {
                anchors.fill: parent
                radius: 1
                color: root.mixHex("#3a2c1e", "#ffd08a", root.lights)
                opacity: 0.7 + 0.3 * root.lights
            }
            Rectangle {
                anchors.centerIn: parent
                width: parent.width * 0.5
                height: parent.height * 0.5
                color: "#fff0c0"
                opacity: root.lights
            }
        }

        // warm halo at night
        Canvas {
            anchors.centerIn: parent
            width: cabin.width * 3.6
            height: cabin.height * 3.2
            opacity: root.lights * 0.55
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var r = width / 2;
                var g = ctx.createRadialGradient(r, height * 0.62, r * 0.04, r, height * 0.62, r);
                g.addColorStop(0, "rgba(255,190,110,0.32)");
                g.addColorStop(0.45, "rgba(255,170,90,0.10)");
                g.addColorStop(1, "rgba(255,150,80,0)");
                ctx.fillStyle = g;
                ctx.beginPath();
                ctx.arc(r, height * 0.62, r, 0, Math.PI * 2);
                ctx.fill();
            }
        }

        // chimney smoke — three soft plumes on a stagger, so it never looks like bubbles
        Repeater {
            model: 3
            delegate: Item {
                id: plume

                readonly property real ph: index
                readonly property real baseY: -height * 0.98
                width: cabin.width * (0.40 + 0.10 * index)
                height: cabin.height * (0.46 + 0.08 * index)
                x: cabin.width * 0.6425 - width * 0.42
                y: baseY
                opacity: 0

                Canvas {
                    anchors.fill: parent
                    onPaint: {
                        var ctx = getContext("2d");
                        ctx.reset();
                        var W = width, H = height;
                        var tint = root.mixC(root.hexToColor("#e6ebf2"), root.sunColor, 0.12);
                        for (var i = 0; i < 9; i++) {
                            var t = i / 8;
                            var cx = W * (0.44 + t * 0.26 + Math.sin(i * 1.7) * 0.05);
                            var cy = H * (0.96 - t * 0.88);
                            var r = W * (0.10 + t * 0.20);
                            var g = ctx.createRadialGradient(cx, cy, r * 0.05, cx, cy, r);
                            g.addColorStop(0, root.rgbOf(tint, 0.26 * (1 - t * 0.55)));
                            g.addColorStop(0.55, root.rgbOf(tint, 0.12 * (1 - t * 0.55)));
                            g.addColorStop(1, root.rgbOf(tint, 0));
                            ctx.fillStyle = g;
                            ctx.beginPath();
                            ctx.arc(cx, cy, r, 0, Math.PI * 2);
                            ctx.fill();
                        }
                    }
                }

                SequentialAnimation {
                    running: root.quality === 1
                    loops: Animation.Infinite
                    PauseAnimation { duration: plume.ph * 2400 }
                    NumberAnimation { target: plume; property: "opacity"; from: 0; to: 1; duration: 900 }
                    ParallelAnimation {
                        NumberAnimation { target: plume; property: "y"; from: plume.baseY; to: plume.baseY - cabin.height * 0.26; duration: 7200; easing.type: Easing.InOutSine }
                        NumberAnimation { target: plume; property: "x"; from: cabin.width * 0.6425 - plume.width * 0.42; to: cabin.width * 0.6425 - plume.width * 0.18; duration: 7200 }
                    }
                    NumberAnimation { target: plume; property: "opacity"; to: 0; duration: 900 }
                    PauseAnimation { duration: 0 }
                }
            }
        }
    }

    // ======================================================================
    // Ground light pool
    // ======================================================================
    Canvas {
        x: cabin.x - cabin.width * 1.4
        y: root.height * 0.802 - height * 0.55
        width: cabin.width * 3.8
        height: root.height * 0.13
        opacity: root.lights
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            ctx.save();
            ctx.translate(width / 2, height * 0.62);
            ctx.scale(1, 0.34);
            var r = width * 0.5;
            var g = ctx.createRadialGradient(0, 0, 1, 0, 0, r);
            g.addColorStop(0, "rgba(255,186,110,0.20)");
            g.addColorStop(0.45, "rgba(255,170,90,0.10)");
            g.addColorStop(1, "rgba(255,160,80,0)");
            ctx.fillStyle = g;
            ctx.beginPath();
            ctx.arc(0, 0, r, 0, Math.PI * 2);
            ctx.fill();
            ctx.restore();
        }
    }

    // ======================================================================
    // Swaying foreground trees — painted once, the whole item rotates
    // ======================================================================
    Repeater {
        model: 2
        delegate: Item {
            readonly property real sc: index === 0 ? 1.0 : 0.78
            width: root.width * 0.16 * sc
            height: root.height * 0.62 * sc
            x: index === 0 ? -width * 0.28 : root.width - width * 0.72
            y: root.height - height
            transformOrigin: Item.Bottom
            rotation: Math.sin(root.anim * 0.25 + index * 1.7) * 0.7

            Canvas {
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d");
                    ctx.reset();
                    ctx.fillStyle = root.css(root.mixC(root.ink, root.hexToColor("#123a1c"), 0.5));
                    root.pine(ctx, width * 0.5, height, height, 0.02);
                }
            }
        }
    }

    // ======================================================================
    // Life — a cat on the path, a rabbit in the grass, ducks on the lake
    // ======================================================================
    Item {
        id: cat

        readonly property real cw: root.cabW() * 0.42
        width: cw
        height: cw * 0.72
        x: root.cabX() + root.cabW() * 0.22
        y: root.cabBase() - height * 0.94
        transformOrigin: Item.Bottom

        Canvas {
            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var W = width, H = height;
                // an orange tabby reads against both the dark path and the green grass
                ctx.fillStyle = root.css(root.mixC(root.hexToColor("#d99050"), root.ink, 0.18));
                ctx.strokeStyle = ctx.fillStyle;
                ctx.lineCap = "round";
                // tail
                ctx.lineWidth = Math.max(2, W * 0.13);
                ctx.beginPath();
                ctx.moveTo(W * 0.22, H * 0.82);
                ctx.quadraticCurveTo(W * 0.02, H * 0.55, W * 0.16, H * 0.24);
                ctx.stroke();
                // body
                ctx.beginPath();
                ctx.save();
                ctx.translate(W * 0.52, H * 0.74);
                ctx.scale(W * 0.30, H * 0.24);
                ctx.arc(0, 0, 1, 0, Math.PI * 2);
                ctx.restore();
                ctx.fill();
                // head
                ctx.beginPath();
                ctx.save();
                ctx.translate(W * 0.60, H * 0.44);
                ctx.scale(W * 0.19, W * 0.19);
                ctx.arc(0, 0, 1, 0, Math.PI * 2);
                ctx.restore();
                ctx.fill();
                // ears
                ctx.beginPath();
                ctx.moveTo(W * 0.48, H * 0.32);
                ctx.lineTo(W * 0.46, H * 0.05);
                ctx.lineTo(W * 0.63, H * 0.26);
                ctx.closePath();
                ctx.fill();
                ctx.beginPath();
                ctx.moveTo(W * 0.68, H * 0.26);
                ctx.lineTo(W * 0.80, H * 0.05);
                ctx.lineTo(W * 0.79, H * 0.35);
                ctx.closePath();
                ctx.fill();
            }
        }
        Repeater {
            model: 2
            delegate: Rectangle {
                x: cat.width * (index === 0 ? 0.54 : 0.66)
                y: cat.height * 0.41
                width: Math.max(1.4, cat.width * 0.055)
                height: width
                radius: width / 2
                color: "#2a1e12"
            }
        }
    }

    Item {
        id: rabbit

        readonly property real rh: root.height * 0.052
        width: rh * 0.72
        height: rh
        x: root.width * 0.245 + Math.sin(root.anim * 0.4) * root.width * 0.004
        y: root.height * 0.858 - height
        transformOrigin: Item.Bottom
        rotation: Math.sin(root.anim * 0.8) * 1.2

        Canvas {
            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var W = width, H = height;
                ctx.fillStyle = root.css(root.mixC(root.hexToColor("#c8a882"), root.ink, 0.30));
                // ears, twitching
                ctx.save();
                ctx.translate(W * 0.56, H * 0.30);
                ctx.rotate(Math.sin(root.anim * 1.4) * 0.12);
                ctx.beginPath();
                ctx.save();
                ctx.translate(0, -H * 0.14);
                ctx.scale(W * 0.055, H * 0.16);
                ctx.arc(0, 0, 1, 0, Math.PI * 2);
                ctx.restore();
                ctx.fill();
                ctx.beginPath();
                ctx.save();
                ctx.translate(W * 0.12, -H * 0.12);
                ctx.scale(W * 0.05, H * 0.15);
                ctx.arc(0, 0, 1, 0, Math.PI * 2);
                ctx.restore();
                ctx.fill();
                ctx.restore();
                // body
                ctx.beginPath();
                ctx.save();
                ctx.translate(W * 0.48, H * 0.74);
                ctx.scale(W * 0.32, H * 0.26);
                ctx.arc(0, 0, 1, 0, Math.PI * 2);
                ctx.restore();
                ctx.fill();
                // head
                ctx.beginPath();
                ctx.save();
                ctx.translate(W * 0.60, H * 0.46);
                ctx.scale(W * 0.19, W * 0.19);
                ctx.arc(0, 0, 1, 0, Math.PI * 2);
                ctx.restore();
                ctx.fill();
            }
        }
    }

    Repeater {
        model: 2
        delegate: Item {
            readonly property real dw: root.width * 0.030
            width: dw
            height: dw * 0.62
            x: root.width * (0.545 + index * 0.070) + Math.sin(root.anim * 0.20 + index) * root.width * 0.006
            y: root.height * 0.700 + Math.sin(root.anim * 0.5 + index * 1.4) * 2
            rotation: Math.sin(root.anim * 0.5 + index * 1.4) * 3

            Canvas {
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d");
                    ctx.reset();
                    var W = width, H = height;
                    var body = root.mixC(root.hexToColor("#4a4438"), root.ink, 0.25);
                    ctx.fillStyle = root.css(body);
                    ctx.beginPath();
                    ctx.save();
                    ctx.translate(W * 0.46, H * 0.64);
                    ctx.scale(W * 0.40, H * 0.26);
                    ctx.arc(0, 0, 1, 0, Math.PI * 2);
                    ctx.restore();
                    ctx.fill();
                    ctx.beginPath();
                    ctx.save();
                    ctx.translate(W * 0.82, H * 0.34);
                    ctx.scale(W * 0.17, W * 0.17);
                    ctx.arc(0, 0, 1, 0, Math.PI * 2);
                    ctx.restore();
                    ctx.fill();
                    ctx.fillStyle = root.css(root.mixC(root.hexToColor("#e0a83c"), root.ink, 0.20));
                    ctx.beginPath();
                    ctx.moveTo(W * 0.96, H * 0.32);
                    ctx.lineTo(W * 1.20, H * 0.40);
                    ctx.lineTo(W * 0.96, H * 0.46);
                    ctx.closePath();
                    ctx.fill();
                }
            }
        }
    }

    // ======================================================================
    // Fireflies
    // ======================================================================
    Repeater {
        model: 18
        delegate: Item {
            readonly property real ph: index * 2.399
            readonly property real sp: 0.6 + (index % 5) * 0.16
            readonly property real fs: 4 + (index % 4) * 2.2
            width: fs
            height: fs
            visible: root.night > 0.35 && root.quality === 1
            opacity: root.night * (0.35 + 0.65 * Math.max(0, Math.sin(root.anim * 1.6 + ph)))
            x: root.width * (0.08 + 0.84 * ((index * 0.61803) % 1)) + Math.sin(root.anim * sp + ph) * root.width * 0.03
            y: root.height * (0.74 + 0.18 * ((index * 0.3819) % 1)) + Math.cos(root.anim * sp * 0.8 + ph) * root.height * 0.02
            Rectangle {
                anchors.centerIn: parent
                width: fs * 0.45
                height: fs * 0.45
                radius: width / 2
                color: "#fff3b0"
            }
            Rectangle {
                anchors.centerIn: parent
                width: fs * 1.5
                height: fs * 1.5
                radius: width / 2
                color: "#55ffdd77"
            }
        }
    }

    // ======================================================================
    // Mist
    // ======================================================================
    Repeater {
        model: 2
        delegate: Rectangle {
            y: root.horizonY + root.height * (index === 0 ? 0.055 : 0.115)
            width: root.width * 1.6
            height: root.height * 0.10
            gradient: Gradient {
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.10 + (root.conditions === "fog" ? 0.12 : 0)) }
                GradientStop { position: 1; color: "transparent" }
            }
            SequentialAnimation on x {
                running: root.quality === 1
                loops: Animation.Infinite
                NumberAnimation { from: -root.width * 0.5; to: -root.width * 0.05; duration: index === 0 ? 52000 : 74000; easing.type: Easing.InOutSine }
                NumberAnimation { from: -root.width * 0.05; to: -root.width * 0.5; duration: index === 0 ? 52000 : 74000; easing.type: Easing.InOutSine }
            }
        }
    }

    // ======================================================================
    // Weather
    // ======================================================================
    Repeater {
        model: root.conditions === "rain" ? 70 : 0
        delegate: Rectangle {
            width: 1.4
            height: root.height * (0.02 + 0.02 * ((index * 7) % 3) / 3)
            radius: 1
            color: Qt.rgba(0.85, 0.92, 1.0, 0.35)
            x: ((index * 0.6180339) % 1) * root.width
            SequentialAnimation on y {
                running: root.quality === 1
                loops: Animation.Infinite
                PauseAnimation { duration: (index * 137) % 900 }
                NumberAnimation { from: -root.height * 0.1; to: root.height * 1.05; duration: 700 + (index % 5) * 120; loops: Animation.Infinite }
            }
        }
    }

    Repeater {
        model: root.conditions === "snow" ? 60 : 0
        delegate: Rectangle {
            width: 2 + (index % 3)
            height: width
            radius: width / 2
            color: Qt.rgba(1, 1, 1, 0.7)
            x: ((index * 0.6180339) % 1) * root.width
            SequentialAnimation on y {
                running: root.quality === 1
                loops: Animation.Infinite
                PauseAnimation { duration: (index * 211) % 4000 }
                NumberAnimation { from: -10; to: root.height + 10; duration: 9000 + (index % 7) * 900; loops: Animation.Infinite }
            }
        }
    }

    // ======================================================================
    // Grain (8-bit panels band badly) and vignette
    // ======================================================================
    Canvas {
        anchors.fill: parent
        opacity: 0.5
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: {
            var ctx = getContext("2d");
            ctx.reset();
            var n = Math.min(9000, Math.round(width * height / 900));
            var s2 = 12345;
            for (var i = 0; i < n; i++) {
                s2 = (s2 * 16807) % 2147483647;
                var rx = (s2 / 2147483647) * width;
                s2 = (s2 * 16807) % 2147483647;
                var ry = (s2 / 2147483647) * height;
                s2 = (s2 * 16807) % 2147483647;
                var a = 0.02 + 0.03 * (s2 / 2147483647);
                ctx.fillStyle = "rgba(255,255,255," + a.toFixed(3) + ")";
                ctx.fillRect(rx, ry, 1.5, 1.5);
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.22) }
            GradientStop { position: 0.18; color: "transparent" }
            GradientStop { position: 0.82; color: "transparent" }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.22) }
        }
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.26) }
            GradientStop { position: 0.20; color: "transparent" }
            GradientStop { position: 0.88; color: "transparent" }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.24) }
        }
    }
}
