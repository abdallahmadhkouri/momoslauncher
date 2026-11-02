// LivingScene.qml — a procedural, weather- and time-aware living landscape.
//
// The product's origin idea: a dreamy nature scene with a small cabin whose windows light up at
// dusk and whose chimney smokes. Everything here is drawn with Qt Quick primitives — no image
// assets, no network, no shaders — so it ships inside the existing QML module and renders on any
// backend (desktop, Android TV, emulator).
//
// Driven by the SUN, not by the clock: the palette is interpolated from the real solar elevation
// computed from the device's coordinates, so sunset at 17:10 in December and at 21:40 in June both
// look right, latitude and daylight-saving included.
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
    property color skyTop: "#3d74b8"
    property color skyMid: "#93bede"
    property color skyHorizon: "#d9ecfb"
    property color ink: "#333a30"
    property color sunColor: "#fff6d8"

    property real horizonY: height * 0.58
    property real anim: 0                   // 0..2π driver for the cheap animated details
    property var ridgeFar: []
    property var ridgeMid: []

    clip: true

    // ---- keyframes on solar elevation -------------------------------------
    readonly property var stops: [
        { e: -18, top: "#04060d", mid: "#070d1a", hor: "#0c1424", ink: "#04070c", sun: "#cfe0ff" },
        { e: -10, top: "#060b18", mid: "#0d1526", hor: "#1a1f38", ink: "#06090f", sun: "#cfe0ff" },
        { e: -4,  top: "#0f1730", mid: "#22304f", hor: "#5b4460", ink: "#0a0e18", sun: "#ffd0b0" },
        { e: 0,   top: "#1b2a52", mid: "#4a3f63", hor: "#c9647a", ink: "#141022", sun: "#ffb27a" },
        { e: 3,   top: "#2b3f6e", mid: "#7a5470", hor: "#ff8f5c", ink: "#1c1520", sun: "#ffb07a" },
        { e: 8,   top: "#3f6595", mid: "#a98da0", hor: "#ffc98e", ink: "#2a2a26", sun: "#fff0c0" },
        { e: 15,  top: "#3d74b8", mid: "#93bede", hor: "#d9ecfb", ink: "#333a30", sun: "#fff6d8" },
        { e: 40,  top: "#2f6dc4", mid: "#82b8ef", hor: "#d3e9ff", ink: "#3a4234", sun: "#ffffff" },
        { e: 75,  top: "#2765bf", mid: "#7ab2ee", hor: "#cfe6ff", ink: "#3c4436", sun: "#ffffff" }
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

    // Slow driver for twinkle / fireflies / smoke — one animation, not dozens.
    NumberAnimation on anim {
        running: root.quality === 1
        from: 0
        to: Math.PI * 2
        duration: 9000
        loops: Animation.Infinite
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
                   : conditions === "cloudy" ? 0.72
                   : (conditions === "rain" || conditions === "snow") ? 0.88 : 0.55;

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

    // ---- colour helpers ---------------------------------------------------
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
    function rgbs(r, g, b, a) { return "rgba(" + r + "," + g + "," + b + "," + a + ")"; }
    function rgbOf(c, a) {
        return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + ","
             + Math.round(c.b * 255) + "," + a + ")";
    }
    function clamp01(v) { return Math.max(0, Math.min(1, v)); }
    // smoothstep that also accepts reversed edges (e0 > e1)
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
        return v / w;                                       // -1..1
    }
    function sunScreenX() {
        var d = ((azimuth - 180) + 540) % 360 - 180;         // signed offset from south
        return width * 0.5 + (d / 90) * width * 0.30;
    }

    // ======================================================================
    // Sky
    // ======================================================================
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: root.skyTop }
            GradientStop { position: 0.42; color: root.skyMid }
            GradientStop { position: 0.575; color: root.skyHorizon }
            GradientStop { position: 0.62; color: root.mixC(root.skyHorizon, root.hexToColor("#7a7a66"), 0.35) }
            GradientStop { position: 1.0; color: root.mixC(root.skyHorizon, root.hexToColor("#15150f"), 0.72) }
        }
    }

    // Sunset afterglow — the horizon bloom that makes dusk read as dusk.
    Item {
        id: afterglow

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
                var c = root.sunColor;
                var g = ctx.createRadialGradient(0, 0, r * 0.02, 0, 0, r);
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

    // Thin clouds — long warm streaks at dusk, pale wisps by day.
    Repeater {
        model: 5
        delegate: Item {
            readonly property real ph: index * 1.7
            readonly property real warmth: root.smooth(14, 2, root.elevation)
            readonly property color tint: root.mixC(root.mixC(root.skyHorizon, root.sunColor, warmth),
                                                   root.hexToColor("#ffffff"), 0.30)
            width: root.width * (0.30 + 0.18 * ((index * 7) % 3) / 3)
            height: root.height * (0.05 + 0.02 * ((index * 5) % 3) / 3)
            y: root.horizonY * (0.10 + 0.115 * index)
            x: root.width * 0.5 + (root.width * 0.5) * Math.sin(root.anim * 0.05 + ph) - width / 2
            opacity: root.quality === 1 ? (0.26 + 0.26 * root.cloudCover) * (1 - 0.45 * root.night) : 0.26

            Canvas {
                anchors.fill: parent
                onPaint: {
                    var ctx = getContext("2d");
                    ctx.reset();
                    ctx.save();
                    ctx.translate(width / 2, height / 2);
                    ctx.scale(1, 0.30);
                    var r = width / 2;
                    var c = parent.tint;
                    var g = ctx.createRadialGradient(0, 0, r * 0.05, 0, 0, r);
                    g.addColorStop(0, root.rgbOf(c, 0.55));
                    g.addColorStop(0.55, root.rgbOf(c, 0.20));
                    g.addColorStop(1, root.rgbOf(c, 0));
                    ctx.fillStyle = g;
                    ctx.beginPath();
                    ctx.arc(0, 0, r, 0, Math.PI * 2);
                    ctx.fill();
                    ctx.restore();
                }
            }
        }
    }

    // ======================================================================
    // Warm/cool grade: the dreamy cast over the whole frame.
    // ======================================================================
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.45; color: "transparent" }
            GradientStop { position: 0.62; color: Qt.rgba(root.sunColor.r, root.sunColor.g, root.sunColor.b, 0.10 * root.lights) }
            GradientStop { position: 1.0; color: Qt.rgba(0.02, 0.03, 0.05, 0.35 * root.night) }
        }
    }

    // ======================================================================
    // Stars — one driver property, per-star phase
    // ======================================================================
    Repeater {
        model: 120
        delegate: Rectangle {
            readonly property real sx: (Math.sin(index * 12.9898) * 43758.5453 % 1 + 1) % 1
            readonly property real sy: (Math.sin(index * 78.233) * 12543.7891 % 1 + 1) % 1
            readonly property real sz: 0.8 + ((index * 37) % 7) / 7 * 1.7
            x: sx * root.width
            y: sy * root.horizonY * 0.92
            width: sz
            height: sz
            radius: sz / 2
            color: index % 9 === 0 ? "#ffe9c4" : "#ffffff"
            opacity: root.stars * (0.35 + 0.65 * (0.5 + 0.5 * Math.sin(root.anim * (1 + (index % 5) * 0.4) + index)))
            visible: root.stars > 0.01
        }
    }

    // Shooting star, now and then, deep night only.
    Item {
        id: shooting

        width: 3
        height: 3
        opacity: 0
        visible: root.stars > 0.6 && root.quality === 1

        SequentialAnimation {
            running: shooting.visible
            loops: Animation.Infinite
            PauseAnimation { duration: 18000 }
            NumberAnimation { target: shooting; property: "opacity"; from: 0; to: 0.9; duration: 200 }
            ParallelAnimation {
                NumberAnimation { target: shooting; property: "x"; from: root.width * 0.62; to: root.width * 0.40; duration: 900; easing.type: Easing.InQuad }
                NumberAnimation { target: shooting; property: "y"; from: root.height * 0.10; to: root.height * 0.22; duration: 900; easing.type: Easing.InQuad }
            }
            NumberAnimation { target: shooting; property: "opacity"; to: 0; duration: 350 }
            PauseAnimation { duration: 22000 }
        }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 46
            height: 1.5
            radius: 1
            rotation: -14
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
        id: sun

        x: root.sunScreenX() - width / 2
        y: root.horizonY - (root.elevation / 90) * root.horizonY * 0.92 - height / 2
        width: Math.min(root.width, root.height) * 0.34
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
                g.addColorStop(0, root.rgbOf(c, 0.95));
                g.addColorStop(0.14, root.rgbOf(c, 0.55));
                g.addColorStop(0.36, root.rgbOf(c, 0.14));
                g.addColorStop(1, root.rgbOf(c, 0));
                ctx.fillStyle = g;
                ctx.beginPath();
                ctx.arc(r, r, r, 0, Math.PI * 2);
                ctx.fill();
            }
        }
    }

    // ======================================================================
    // Moon — opposite the sun, above the horizon whenever the sun is below
    // ======================================================================
    Item {
        id: moon

        readonly property real el: Math.max(-6, -root.elevation * 0.75 + 8)
        x: root.width - root.sunScreenX() - width / 2
        y: root.horizonY - (el / 90) * root.horizonY * 0.92 - height / 2
        width: Math.min(root.width, root.height) * 0.22
        height: width
        opacity: root.smooth(2, -6, root.elevation)

        Canvas {
            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var r = width / 2;
                var g = ctx.createRadialGradient(r, r, r * 0.04, r, r, r);
                g.addColorStop(0, "rgba(240,246,255,0.55)");
                g.addColorStop(0.30, "rgba(200,220,255,0.16)");
                g.addColorStop(1, "rgba(180,200,255,0)");
                ctx.fillStyle = g;
                ctx.beginPath();
                ctx.arc(r, r, r, 0, Math.PI * 2);
                ctx.fill();

                var d = r * 0.30;
                var mg = ctx.createRadialGradient(r - d * 0.3, r - d * 0.3, d * 0.1, r, r, d);
                mg.addColorStop(0, "rgba(255,253,245,1)");
                mg.addColorStop(1, "rgba(226,232,244,0.92)");
                ctx.fillStyle = mg;
                ctx.beginPath();
                ctx.arc(r, r, d, 0, Math.PI * 2);
                ctx.fill();

                ctx.fillStyle = "rgba(200,206,222,0.45)";
                ctx.beginPath(); ctx.arc(r - d * 0.25, r - d * 0.1, d * 0.18, 0, 6.283); ctx.fill();
                ctx.beginPath(); ctx.arc(r + d * 0.3, r + d * 0.28, d * 0.12, 0, 6.283); ctx.fill();
            }
        }
    }

    // ======================================================================
    // Landscape silhouettes — repainted on a slow grain (invisible, cheap)
    // ======================================================================
    Canvas {
        id: land

        anchors.fill: parent
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        onPaint: root.paintLandscape(getContext("2d"), width, height)

        Timer {
            interval: 15000
            repeat: true
            running: root.quality === 1
            onTriggered: land.requestPaint()
        }
    }

    function paintLandscape(ctx, W, H) {
        ctx.reset();
        var hz = H * 0.58;
        var far = mixC(ink, skyHorizon, 0.62);
        var mid = mixC(ink, skyHorizon, 0.34);
        var near = mixC(ink, hexToColor("#000000"), 0.18);

        // --- far range -----------------------------------------------------
        ctx.beginPath();
        ctx.moveTo(0, hz);
        for (var x = 0; x <= W; x += 3) {
            var y1 = hz - H * 0.05 - (0.10 + 0.30 * (0.5 + 0.5 * ridgeVal(ridgeFar, x / W))) * H * 0.20;
            ctx.lineTo(x, y1);
        }
        ctx.lineTo(W, hz);
        ctx.closePath();
        ctx.fillStyle = css(far);
        ctx.fill();

        // haze at the foot of the far range — the dreamy bit
        var hg = ctx.createLinearGradient(0, hz - H * 0.18, 0, hz);
        hg.addColorStop(0, rgbOf(skyHorizon, 0));
        hg.addColorStop(1, rgbOf(mixC(skyHorizon, hexToColor("#ffffff"), 0.15), 0.85));
        ctx.fillStyle = hg;
        ctx.fillRect(0, hz - H * 0.18, W, H * 0.18);

        // --- mid range -----------------------------------------------------
        ctx.beginPath();
        ctx.moveTo(0, hz + 2);
        for (var x2 = 0; x2 <= W; x2 += 3) {
            var y2 = hz - (0.02 + 0.16 * (0.5 + 0.5 * ridgeVal(ridgeMid, x2 / W + 0.13))) * H;
            ctx.lineTo(x2, y2);
        }
        ctx.lineTo(W, hz + H * 0.02);
        ctx.closePath();
        ctx.fillStyle = css(mid);
        ctx.fill();

        // --- lake ----------------------------------------------------------
        var lakeTop = hz + H * 0.012, lakeBot = H * 0.80;
        var lg = ctx.createLinearGradient(0, lakeTop, 0, lakeBot);
        lg.addColorStop(0, css(mixC(skyHorizon, ink, 0.25)));
        lg.addColorStop(0.35, css(mixC(skyHorizon, ink, 0.55)));
        lg.addColorStop(1, css(mixC(ink, hexToColor("#000000"), 0.10)));
        ctx.fillStyle = lg;
        ctx.fillRect(0, lakeTop, W, lakeBot - lakeTop);

        // soft sun/moon path on the water (elliptical, no hard edges)
        var sx = sunScreenX();
        ctx.save();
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

        // ripples: horizontal strokes, densest near the light path
        for (var rp = 0; rp < 26; rp++) {
            var ry = lakeTop + (lakeBot - lakeTop) * Math.pow((rp % 13) / 13, 0.9) + (rp > 12 ? 3 : 0);
            var rw = W * (0.04 + 0.16 * ((rp * 37) % 11) / 11);
            var rx = W * 0.5 + (((rp * 13) % 9) - 4) * W * 0.055;
            ctx.strokeStyle = rgbOf(mixC(skyHorizon, hexToColor("#ffffff"), 0.5), 0.10 + 0.05 * ((rp * 7) % 5) / 5);
            ctx.lineWidth = Math.max(1, H * 0.0018);
            ctx.beginPath();
            ctx.moveTo(rx - rw / 2, ry);
            ctx.lineTo(rx + rw / 2, ry);
            ctx.stroke();
        }

        // --- foreground bank ----------------------------------------------
        ctx.beginPath();
        ctx.moveTo(0, H);
        ctx.lineTo(0, H * 0.795);
        for (var x3 = 0; x3 <= W; x3 += 6) {
            var y3 = H * 0.795 - Math.sin(x3 / W * 2.2 + 0.6) * H * 0.018 - Math.sin(x3 / W * 5.5) * H * 0.007;
            ctx.lineTo(x3, y3);
        }
        ctx.lineTo(W, H);
        ctx.closePath();
        ctx.fillStyle = css(near);
        ctx.fill();

        // soft warm reflection of the cabin windows on the lake
        if (lights > 0.05) {
            ctx.save();
            ctx.translate(W * 0.70, lakeTop);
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

        // --- the path that leads to the door -------------------------------
        var cw = Math.min(W * 0.115, H * 0.155) * 1.18;
        var cxc = W * 0.635 + cw * 0.52;
        var pg = ctx.createLinearGradient(0, H * 0.80, 0, H);
        pg.addColorStop(0, css(mixC(mixC(ink, hexToColor("#000000"), 0.1), hexToColor("#c8a878"), 0.22)));
        pg.addColorStop(1, css(mixC(mixC(ink, hexToColor("#000000"), 0.25), hexToColor("#c8a878"), 0.12)));
        ctx.fillStyle = pg;
        ctx.beginPath();
        ctx.moveTo(cxc - cw * 0.10, H * 0.800);
        ctx.quadraticCurveTo(cxc - cw * 0.10, H * 0.90, cxc - W * 0.075, H);
        ctx.lineTo(cxc + W * 0.085, H);
        ctx.quadraticCurveTo(cxc + cw * 0.14, H * 0.90, cxc + cw * 0.12, H * 0.800);
        ctx.closePath();
        ctx.fill();

        // --- grass tufts, so the foreground is not a black field -----------
        ctx.strokeStyle = css(mixC(ink, hexToColor("#000000"), 0.05));
        ctx.lineWidth = Math.max(1, H * 0.002);
        for (var g = 0; g < 120; g++) {
            var gx = W * (((g * 0.6180339) % 1));
            var gy = H * (0.86 + 0.14 * ((g * 0.381966) % 1));
            var gh = H * (0.006 + 0.012 * ((g * 13) % 7) / 7);
            ctx.beginPath();
            ctx.moveTo(gx, gy);
            ctx.quadraticCurveTo(gx + gh * 0.25, gy - gh * 0.7, gx + gh * 0.55, gy - gh);
            ctx.stroke();
        }

        // --- trees ---------------------------------------------------------
        ctx.fillStyle = css(mixC(ink, hexToColor("#000000"), 0.42));
        // four clusters with a ragged edge — a uniform row reads as a fence
        var clusters = [[0.02, 0.20, 9], [0.30, 0.44, 7], [0.55, 0.72, 8], [0.88, 0.99, 5]];
        for (var c = 0; c < clusters.length; c++) {
            var c0 = clusters[c][0], c1 = clusters[c][1], n = clusters[c][2];
            for (var i = 0; i < n; i++) {
                var u = (i + 0.5) / n;
                var tx = W * (c0 + (c1 - c0) * u + (i % 3 - 1) * 0.006);
                var th = H * (0.016 + 0.020 * ((i * 7 + c * 3) % 5) / 5);
                pine(ctx, tx, hz + H * 0.004 + (i % 2) * H * 0.002, th, ((i % 5) - 2) * 0.02);
            }
        }
        var nearTrees = [0.030, 0.072, 0.108, 0.155, 0.205, 0.245, 0.300, 0.345, 0.395, 0.450, 0.500,
                         0.860, 0.905, 0.955];
        for (var j = 0; j < nearTrees.length; j++) {
            var base = H * (0.808 + 0.012 * ((j * 7) % 3) / 3);
            var hh = H * (0.115 + 0.075 * ((j * 13) % 7) / 7);
            var lean = (((j * 17) % 7) - 3) * 0.012;
            if (j % 5 === 2)
                leafy(ctx, W * nearTrees[j], base, hh * 0.80);
            else
                pine(ctx, W * nearTrees[j], base, hh, lean);
        }
    }

    // A pine: three tapering skirts, one path. Cheap, reads as forest at any size.
    // lean shifts the crown sideways so a row of them is not a comb.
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

    // A broadleaf tree: a trunk and three overlapping crowns. Breaks the pine rhythm.
    function leafy(ctx, cx, baseY, h) {
        ctx.beginPath();
        ctx.moveTo(cx - h * 0.045, baseY);
        ctx.lineTo(cx - h * 0.025, baseY - h * 0.45);
        ctx.lineTo(cx + h * 0.025, baseY - h * 0.45);
        ctx.lineTo(cx + h * 0.045, baseY);
        ctx.closePath();
        ctx.fill();
        var r = h * 0.26;
        ctx.beginPath();
        ctx.arc(cx, baseY - h * 0.62, r, 0, Math.PI * 2);
        ctx.fill();
        ctx.beginPath();
        ctx.arc(cx - r * 0.62, baseY - h * 0.50, r * 0.72, 0, Math.PI * 2);
        ctx.fill();
        ctx.beginPath();
        ctx.arc(cx + r * 0.62, baseY - h * 0.52, r * 0.68, 0, Math.PI * 2);
        ctx.fill();
    }

    // ======================================================================
    // Cabin — items on top of the painted landscape
    // ======================================================================
    Item {
        id: cabin

        readonly property real w: Math.min(root.width * 0.115, root.height * 0.155)
        width: w * 1.18
        height: w * 1.42
        x: root.width * 0.635
        y: root.height * 0.802 - height

        // body
        Rectangle {
            x: cabin.width * 0.09
            y: cabin.height * 0.40
            width: cabin.width * 0.82
            height: cabin.height * 0.60
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: root.mixC(root.hexToColor("#6b523d"), root.ink, 0.22) }
                GradientStop { position: 0.5; color: root.mixC(root.hexToColor("#4a3728"), root.ink, 0.30) }
                GradientStop { position: 1; color: root.mixC(root.hexToColor("#2e2318"), root.ink, 0.40) }
            }
        }

        // gable roof with eaves
        Canvas {
            anchors.fill: parent
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var W = width, H = height;
                var top = H * 0.40, apex = H * 0.02, over = W * 0.10;
                ctx.beginPath();
                ctx.moveTo(W * 0.5, apex);
                ctx.lineTo(W + over, top + H * 0.02);
                ctx.lineTo(W, top + H * 0.10);
                ctx.lineTo(W * 0.5, apex + H * 0.06);
                ctx.lineTo(0, top + H * 0.10);
                ctx.lineTo(-over, top + H * 0.02);
                ctx.closePath();
                ctx.fillStyle = root.css(root.mixC(root.hexToColor("#3a2a20"), root.hexToColor("#000000"), 0.25));
                ctx.fill();
                // ridge highlight catches the sky
                ctx.strokeStyle = root.css(root.mixC(root.hexToColor("#8a6a4a"), root.skyHorizon, 0.35));
                ctx.lineWidth = Math.max(1, H * 0.006);
                ctx.beginPath();
                ctx.moveTo(-over, top + H * 0.02);
                ctx.lineTo(W * 0.5, apex);
                ctx.lineTo(W + over, top + H * 0.02);
                ctx.stroke();
            }
        }

        // chimney
        Rectangle {
            x: cabin.width * 0.68
            y: cabin.height * 0.09
            width: cabin.width * 0.09
            height: cabin.height * 0.26
            color: root.mixC(root.hexToColor("#4a3a30"), root.hexToColor("#000000"), 0.15)
        }

        // door — dark timber, a warm seam of light under it, a stone step
        Rectangle {
            x: cabin.width * 0.435
            y: cabin.height * 0.655
            width: cabin.width * 0.18
            height: cabin.height * 0.345
            color: root.mixC(root.hexToColor("#160f0a"), root.hexToColor("#000000"), 0.2)
            border.color: root.mixC(root.hexToColor("#5a4430"), root.ink, 0.25)
            border.width: Math.max(1, cabin.width * 0.012)
            radius: 1
        }
        Rectangle {
            x: cabin.width * 0.445
            y: cabin.height * 0.982
            width: cabin.width * 0.16
            height: cabin.height * 0.016
            color: root.mixHex("#00000000", "#ffb86a", root.lights)
            opacity: 0.15 + 0.85 * root.lights
        }
        Rectangle {
            x: cabin.width * 0.415
            y: cabin.height * 0.995
            width: cabin.width * 0.22
            height: cabin.height * 0.018
            radius: 1
            color: root.mixC(root.hexToColor("#3a3a34"), root.ink, 0.3)
        }
        // log lines — the facade is planks, not a flat card
        Repeater {
            model: 4
            delegate: Rectangle {
                x: cabin.width * 0.09
                y: cabin.height * (0.47 + index * 0.12)
                width: cabin.width * 0.82
                height: Math.max(1, cabin.height * 0.006)
                color: root.mixC(root.hexToColor("#000000"), root.ink, 0.25)
                opacity: 0.30
            }
        }

        // window: left
        Item {
            x: cabin.width * 0.16
            y: cabin.height * 0.50
            width: cabin.width * 0.22
            height: cabin.width * 0.22

            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: 1
                color: root.mixHex("#1e1712", "#ffc06a", root.lights)
                opacity: 0.45 + 0.55 * root.lights
            }
            Rectangle {
                anchors.fill: parent
                color: "transparent"
                border.color: root.mixC(root.hexToColor("#2a1e14"), root.hexToColor("#000000"), 0.3)
                border.width: 1
            }
        }

        // window: right
        Item {
            x: cabin.width * 0.68
            y: cabin.height * 0.50
            width: cabin.width * 0.18
            height: cabin.width * 0.18

            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: 1
                color: root.mixHex("#1e1712", "#ffc06a", root.lights)
                opacity: 0.45 + 0.55 * root.lights
            }
            Rectangle {
                anchors.fill: parent
                color: "transparent"
                border.color: root.mixC(root.hexToColor("#2a1e14"), root.hexToColor("#000000"), 0.3)
                border.width: 1
            }
        }

        // warm halo around the cabin at night
        Canvas {
            anchors.centerIn: parent
            width: cabin.width * 3.4
            height: cabin.height * 3.0
            opacity: root.lights * 0.9
            onPaint: {
                var ctx = getContext("2d");
                ctx.reset();
                var r = width / 2;
                var g = ctx.createRadialGradient(r, height * 0.62, r * 0.04, r, height * 0.62, r);
                g.addColorStop(0, "rgba(255,190,110,0.34)");
                g.addColorStop(0.45, "rgba(255,170,90,0.10)");
                g.addColorStop(1, "rgba(255,150,80,0)");
                ctx.fillStyle = g;
                ctx.beginPath();
                ctx.arc(r, height * 0.62, r, 0, Math.PI * 2);
                ctx.fill();
            }
        }

        // chimney smoke
        Repeater {
            model: 9
            delegate: Rectangle {
                readonly property real ph: (index + 1) / 9
                width: cabin.width * (0.06 + ph * 0.28)
                height: width * (0.9 + 0.25 * ((index * 7) % 3) / 3)
                radius: width / 2
                x: cabin.width * 0.725 - width / 2
                   + ph * cabin.width * 0.16
                   + Math.sin(root.anim * 0.6 + index * 1.3) * cabin.width * 0.06
                y: cabin.height * 0.09 - ph * cabin.height * 0.62
                color: root.mixC(root.hexToColor("#cfd6e2"), root.sunColor, 0.15)
                opacity: root.quality === 1
                         ? 0.42 * Math.sin(ph * Math.PI) * (0.45 + 0.55 * root.lights + 0.20 * root.night)
                         : 0.10
            }
        }
    }

    // ======================================================================
    // Light pool in front of the cabin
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
            g.addColorStop(0, "rgba(255,186,110,0.26)");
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
    // Fireflies
    // ======================================================================
    Repeater {
        model: 16
        delegate: Item {
            readonly property real ph: index * 2.399
            readonly property real sp: 0.6 + (index % 5) * 0.16
            x: root.width * (0.08 + 0.84 * ((index * 0.61803) % 1)) + Math.sin(root.anim * sp + ph) * root.width * 0.03
            y: root.height * (0.74 + 0.18 * ((index * 0.3819) % 1)) + Math.cos(root.anim * sp * 0.8 + ph) * root.height * 0.02
            readonly property real fs: 4 + (index % 4) * 2.2
            width: fs
            height: fs
            visible: root.night > 0.35 && root.quality === 1
            opacity: root.night * (0.35 + 0.65 * Math.max(0, Math.sin(root.anim * 1.6 + ph)))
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
    // Drifting low mist — the dreamy layer
    // ======================================================================
    Repeater {
        model: 2
        delegate: Rectangle {
            y: root.horizonY + root.height * (index === 0 ? 0.02 : 0.10)
            width: root.width * 1.6
            height: root.height * 0.10
            gradient: Gradient {
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, 0.10 + (root.conditions === "fog" ? 0.10 : 0)) }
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
    // Weather overlays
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
            color: Qt.rgba(1, 1, 1, 0.65)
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
    // Grain — a light dither over the gradients; an 8-bit TV panel bands badly
    // without it. Painted once per size change, not animated.
    // ======================================================================
    Canvas {
        anchors.fill: parent
        opacity: 0.5

        property int seedTick: 0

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

    // ======================================================================
    // Vignette — keeps the eye on the middle of the frame
    // ======================================================================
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
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.28) }
            GradientStop { position: 0.22; color: "transparent" }
            GradientStop { position: 0.88; color: "transparent" }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.26) }
        }
    }
}
