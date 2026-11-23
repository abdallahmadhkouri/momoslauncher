import QtCore
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// ChannelPicker — "what do you want to watch?" for the live-tiles feature.
//
// Two modes, one screen:
//   mode === "live"     search the live streams of any channel (the page's own Live filter)
//                       — the only mode v1 reaches (the drawer entry is live-only)
//   mode === "channel"  search channels, to make a shortcut to one — built and measured,
//                       kept for v1.1: SmartTube answers channel URLs with its search
//                       screen, so there is no entry for it yet (see FEAT-01 D15)
//
// Typing happens in an Android EditText (see Launcher.java): Qt hands the IME an
// EditorInfo with inputType NULL, so a plain QML field gets a keyboard with no keys on a
// TV. __platform.openTextInput() puts a real editor under the invisible QML field and its
// text arrives as textInputChanged — the same bridge the city field uses.
//
// It must always be possible to leave this screen with BACK, from wherever the focus is:
// a popup with no exit is a trap, and on a television BACK is the only door.
Popup {
    id: picker

    property string mode: "live"
    property string queryText: ""
    property bool searching: false
    property string statusText: ""
    property var recents: []
    property var activeXhr: null
    // Which part of the popup owns the D-pad: "field" | "recents" | "results".
    property string focusArea: "field"

    signal picked(var record)

    readonly property bool liveMode: mode === "live"
    readonly property string heading: liveMode ? qsTr("Live YouTube stream") : qsTr("YouTube channel")

    // Sized from the window overlay, not from the declaring item: measured on the Mi Box,
    // the popup rendered as a ~108 px black bar at the bottom of the screen. With the IME
    // open the window is panned too, so the picker lives in the top half where the results
    // stay visible while the user types.
    parent: Overlay.overlay
    width: parent ? Math.min(parent.width * 0.92, 1800) : 1700
    // Tall enough to show several results at once: at 0.56 the owner saw exactly one row
    // and had to scroll to know a search had found anything.
    height: parent ? Math.min(parent.height * 0.78, 900) : 700
    x: parent ? (parent.width - width) / 2 : 100
    y: parent ? Math.max(16, parent.height * 0.03) : 24

    closePolicy: Popup.NoAutoClose
    dim: true
    focus: true
    modal: true
    padding: 0

    function isConfirmKey(k) {
        return k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space
                || k === 16777221 || k === 33554431;
    }

    function openPicker(m) {
        mode = m;
        queryText = "";
        resultsModel.clear();
        statusText = "";
        recents = recentsStore.list();
        searchDebounce.stop();
        open();
        // While the picker owns the screen and the keyboard is away, the Activity forwards
        // the D-pad itself: Android has no focused view to deliver it to (measured on the
        // emulator — DOWN and OK did nothing at all once the IME was put away).
        __platform.setPickerKeyCapture(true);
        focusArea = "field";
        typingDelay.restart();
    }

    function startTyping() {
        if (!opened)
            return;
        field.forceActiveFocus();
        var win = field.Window.window;
        if (!win)
            return;
        var p = field.mapToItem(null, 0, 0);
        __platform.openTextInput(field.text, p.x / win.width, p.y / win.height,
                                 field.width / win.width, field.height / win.height);
    }

    function stopTyping() {
        __platform.closeTextInput();
    }

    // Going back UP to the text field focuses it WITHOUT reopening the keyboard: the
    // owner's report was "I can't go back up to the text edit field", and popping the IME
    // unasked is its own surprise. OK on the field opens the keyboard (that is the line
    // that already exists there).
    function focusField() {
        stopTyping();
        field.forceActiveFocus();
        focusArea = "field";
    }

    function focusRecents() {
        recentsRow.focusAt(recentsRow.index);
        focusArea = "recents";
    }

    // Android KeyEvent codes, forwarded by Launcher.dispatchKeyEvent.
    function handleKey(code) {
        console.log("picker.handleKey", code, focusArea);
        if (!opened)
            return;
        if (code === 4) {                       // BACK
            closePicker();
        } else if (code === 20) {               // DPAD_DOWN
            if (focusArea === "field" && recentsRow.visible && recentsRow.chipCount > 0)
                focusRecents();
            else if (focusArea !== "results")
                focusResults();
            else if (resultsModel.count > 0) {
                results.currentIndex = Math.min(results.currentIndex + 1, resultsModel.count - 1);
                results.positionViewAtIndex(results.currentIndex, ListView.Contain);
            }
        } else if (code === 19) {               // DPAD_UP
            if (focusArea === "results" && results.currentIndex > 0) {
                results.currentIndex -= 1;
                results.positionViewAtIndex(results.currentIndex, ListView.Contain);
            }
            else if (focusArea === "results")
                startTyping();
            else if (focusArea === "recents")
                focusField();
        } else if (code === 21) {               // DPAD_LEFT
            if (focusArea === "recents")
                recentsRow.focusAt(recentsRow.index - 1);
        } else if (code === 22) {               // DPAD_RIGHT
            if (focusArea === "recents")
                recentsRow.focusAt(recentsRow.index + 1);
        } else if (code === 23 || code === 66) { // DPAD_CENTER / ENTER
            if (focusArea === "field")
                startTyping();
            else if (focusArea === "recents")
                recentsRow.activate(recentsRow.index);
            else if (focusArea === "results")
                choose(results.currentIndex);
        } else if (code === 82) {               // MENU
            if (focusArea === "recents")
                recentsRow.removeAt(recentsRow.index);
        }
    }

    function focusResults() {
        if (resultsModel.count > 0) {
            results.currentIndex = Math.max(0, results.currentIndex);
            results.forceActiveFocus();
            focusArea = "results";
        } else {
            field.forceActiveFocus();
            focusArea = "field";
        }
    }

    function closePicker() {
        __platform.setPickerKeyCapture(false);
        stopTyping();
        searchDebounce.stop();
        typingDelay.stop();
        if (activeXhr) {
            activeXhr.abort();
            activeXhr = null;
        }
        searching = false;
        close();
    }

    function runSearch(q) {
        if (!q || q.length < 2) {
            resultsModel.clear();
            statusText = "";
            searching = false;
            return;
        }
        if (activeXhr)
            activeXhr.abort();
        searching = true;
        statusText = "";

        var xhr = new XMLHttpRequest();
        activeXhr = xhr;
        xhr.onreadystatechange = function () {
            if (xhr.readyState !== XMLHttpRequest.DONE)
                return;
            if (activeXhr !== xhr)
                return;
            searching = false;
            if (xhr.status !== 200) {
                resultsModel.clear();
                statusText = qsTr("No answer from YouTube — check the connection.");
                return;
            }
            var parsed = picker.liveMode ? YouTubeParse.parseLiveSearch(xhr.responseText)
                                         : YouTubeParse.parseChannelSearch(xhr.responseText);
            var ranked = picker.liveMode ? YouTubeParse.rankLive(parsed, q)
                                         : YouTubeParse.rankChannels(parsed, q);
            // No r.live filter here. The search is ALREADY filtered to live streams (sp=EgJAAQ),
            // and the per-row LIVE badge vanished from some variants of the page — trusting the
            // badge turned a good answer into "nothing live right now" for every query.
            var rows = ranked;

            resultsModel.clear();
            for (var i = 0; i < rows.length; ++i)
                resultsModel.append(rows[i]);
            // A count in the message, not just "nothing": when a search comes back empty the
            // number that matters is how much of the page we understood (parsed) against how
            // much YouTube sent (KB). Without it a broken parse and a genuinely empty answer
            // look identical from the sofa.
            var kb = Math.round(xhr.responseText.length / 1024);
            statusText = rows.length === 0
                    ? (picker.liveMode
                       ? qsTr("Nothing live right now for “%1” (%2 found, %3 KB).").arg(q).arg(parsed.length).arg(kb)
                       : qsTr("No channel found for “%1” (%2 found, %3 KB).").arg(q).arg(parsed.length).arg(kb))
                    : "";
            // Never pull the focus out of the field while the IME is up: measured on the
            // Mi Box, that closed the keyboard mid-word. The done key moves the focus.
            if (rows.length === 0)
                field.forceActiveFocus();
        };
        xhr.open("GET", YouTubeParse.searchUrl(q, picker.liveMode));
        xhr.setRequestHeader("User-Agent", YouTubeParse.userAgent);
        xhr.timeout = 20000;
        xhr.ontimeout = function () {
            searching = false;
            statusText = qsTr("No answer from YouTube — check the connection.");
        };
        xhr.send();
    }

    function choose(index) {
        if (index < 0 || index >= resultsModel.count)
            return;
        var row = resultsModel.get(index);
        recentsStore.push(queryText);
        var now = new Date().toISOString();
        var record = liveMode ? YouTubeParse.liveRecord(row, now) : YouTubeParse.channelRecord(row, now);
        picked(record);
        closePicker();
    }

    Timer {
        id: typingDelay

        interval: 350
        repeat: false
        onTriggered: picker.startTyping()
    }

    Timer {
        id: searchDebounce

        interval: 450
        repeat: false
        onTriggered: picker.runSearch(picker.queryText)
    }

    Settings {
        id: recentsStore

        category: "liveTiles"
        property string recentsJson: "[]"

        function list() {
            try {
                var a = JSON.parse(recentsJson);
                return Array.isArray(a) ? a : [];
            } catch (e) {
                return [];
            }
        }

        function push(q) {
            var t = (q || "").trim();
            if (t.length === 0)
                return;
            var a = list().filter(function (x) { return x !== t; });
            a.unshift(t);
            recentsJson = JSON.stringify(a.slice(0, 5));
        }

        function clearAll() {
            recentsJson = "[]";
        }

        // Deleting one recent (MENU on a chip). Clearing all is the trailing bin chip.
        function removeAt(index) {
            var a = list();
            if (index < 0 || index >= a.length)
                return;
            a.splice(index, 1);
            recentsJson = JSON.stringify(a);
        }
    }

    ListModel {
        id: resultsModel
    }

    Connections {
        target: __platform

        function onTextInputChanged(text) {
            if (!picker.opened)
                return;
            picker.queryText = text;
            searchDebounce.restart();
        }

        function onTextInputDone() {
            picker.stopTyping();
            picker.focusResults();
        }

        // BACK while the native field owns Android's focus: leave the picker entirely.
        function onTextInputBack() {
            picker.closePicker();
        }

        // Keys forwarded by the Activity while the keyboard is away (see Launcher.java).
        function onPickerKey(keyCode) {
            picker.handleKey(keyCode);
        }
    }

    background: Rectangle {
        border.color: "#3a3f44"
        border.width: 2
        color: "#12161a"
        radius: 14
    }

    contentItem: FocusScope {
        Keys.onPressed: function (event) {
            if (event.key === Qt.Key_Back || event.key === Qt.Key_Escape) {
                picker.closePicker();
                event.accepted = true;
            }
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 12

            Text {
                Layout.fillWidth: true
                Layout.leftMargin: 26
                Layout.preferredHeight: 48
                Layout.topMargin: 10
                color: "white"
                font.bold: true
                font.pixelSize: 22
                text: picker.heading
                verticalAlignment: Text.AlignVCenter
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.leftMargin: 26
                Layout.rightMargin: 26
                border.color: picker.focusArea === "field" ? "#7fc4ff" : "#2c3238"
                border.width: 2
                color: "#1b2026"
                height: 58
                radius: 10

                TextField {
                    id: field

                    anchors.fill: parent
                    anchors.margins: 8
                    color: "white"
                    font.pixelSize: 20
                    // A drawn hint instead of placeholderText: on the box the built-in
                    // placeholder sat at the very top edge of the box whatever the
                    // alignment said. This one is a centred Text — no ambiguity.
                    placeholderText: ""
                    readOnly: true
                    text: picker.queryText

                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 6
                        color: "#7a8288"
                        font.pixelSize: 20
                        text: picker.liveMode ? qsTr("Type a channel or stream name…")
                                              : qsTr("Type a channel name…")
                        verticalAlignment: Text.AlignVCenter
                        visible: field.text.length === 0
                    }

                    background: Rectangle {
                        color: "transparent"
                    }

                    Keys.onPressed: function (event) {
                        if (event.key === Qt.Key_Back || event.key === Qt.Key_Escape) {
                            picker.closePicker();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Down) {
                            // DOWN goes to whatever is actually below: the recents when the
                            // field is empty, otherwise the results.
                            if (recentsRow.visible && recentsRow.chipCount > 0)
                                picker.focusRecents();
                            else
                                picker.focusResults();
                            event.accepted = true;
                        } else if (picker.isConfirmKey(event.key)) {
                            // OK on the field re-opens the keyboard: after BACK puts it
                            // away, the field looked dead (reported from the box).
                            picker.startTyping();
                            event.accepted = true;
                        }
                    }
                }
            }

            // Recents: a Row of chips driven by an explicit index, not a ListView.
            // Measured on the box, forceActiveFocus() on a horizontal ListView (and on its
            // current item) left the outline on the text field, so the remote could never
            // reach a chip. A Repeater + focusAt() is deterministic: no scrolling is needed
            // for six chips.
            FocusScope {
                id: recentsRow

                // No recents, no row: the bin exists to clear chips, so it must not appear
                // on its own (reported from the box).
                readonly property int chipCount: picker.recents.length === 0 ? 0 : picker.recents.length + 1
                property int index: 0

                Layout.fillWidth: true
                Layout.leftMargin: 20
                Layout.rightMargin: 20
                Layout.preferredHeight: visible ? 44 : 0
                visible: picker.queryText.length === 0 && chipCount > 0

                // One OK on a chip: run that search, or clear them all from the bin chip.
                function activate(i) {
                    var it = recentsRepeater.itemAt(i);
                    if (!it)
                        return;
                    if (it.isClear) {
                        recentsStore.clearAll();
                        picker.recents = [];
                        picker.startTyping();
                        return;
                    }
                    picker.queryText = it.label;
                    searchDebounce.restart();
                    picker.startTyping();
                }

                // MENU on a chip: drop just that one.
                function removeAt(i) {
                    var it = recentsRepeater.itemAt(i);
                    if (!it || it.isClear)
                        return;
                    recentsStore.removeAt(i);
                    picker.recents = recentsStore.list();
                    if (picker.recents.length === 0)
                        picker.startTyping();
                    else
                        focusAt(Math.min(i, chipCount - 1));
                }

                function focusAt(i) {
                    if (chipCount <= 0) {
                        picker.focusField();
                        return;
                    }
                    index = Math.max(0, Math.min(i, chipCount - 1));
                    var it = recentsRepeater.itemAt(index);
                    if (it)
                        it.forceActiveFocus();
                }

                Row {
                    spacing: 10

                    Repeater {
                        id: recentsRepeater

                        model: recentsRow.chipCount

                        delegate: Rectangle {
                            id: chip

                            readonly property bool isClear: index === recentsRow.chipCount - 1
                            readonly property string label: isClear ? "" : (picker.recents[index] || "")

                            Accessible.focusable: true
                            Accessible.name: isClear ? qsTr("Clear recent searches") : label
                            Accessible.role: Accessible.ListItem
                            // Driven by OUR focus state, not by QML activeFocus: with the D-pad
                            // forwarded from Java, forceActiveFocus() on a chip does not move
                            // the QML outline (measured), the routing does.
                            border.color: (picker.focusArea === "recents"
                                           && recentsRow.index === index
                                           && recentsRow.visible) ? "#7fc4ff" : "transparent"
                            border.width: 2
                            color: border.color !== "transparent" ? "#263038" : "#1f262d"
                            height: 38
                            radius: 19
                            width: isClear ? 42 : chipText.width + 30

                            Text {
                                id: chipText

                                anchors.centerIn: parent
                                color: "#cfd6dc"
                                font.pixelSize: 15
                                text: chip.label
                                visible: !chip.isClear
                            }

                            // A bin drawn from rectangles: no dependency on which glyphs the
                            // TV font carries. Lid + handle + body + two slots, because the
                            // first attempt (a bar over a plain box) read as a clipboard.
                            Item {
                                id: binArt

                                readonly property color ink: chip.border.color !== "transparent" ? "#ff9a9a" : "#9fb0bd"

                                anchors.centerIn: parent
                                height: 20
                                visible: chip.isClear
                                width: 16

                                Rectangle {
                                    color: binArt.ink
                                    height: 2
                                    radius: 1
                                    width: 6
                                    x: 5
                                    y: 0
                                }
                                Rectangle {
                                    color: binArt.ink
                                    height: 2
                                    radius: 1
                                    width: 16
                                    x: 0
                                    y: 3
                                }
                                Rectangle {
                                    border.color: binArt.ink
                                    border.width: 1.6
                                    color: "transparent"
                                    height: 12
                                    radius: 2
                                    width: 12
                                    x: 2
                                    y: 7
                                }
                                Rectangle {
                                    color: binArt.ink
                                    height: 7
                                    width: 1.6
                                    x: 5.5
                                    y: 9
                                }
                                Rectangle {
                                    color: binArt.ink
                                    height: 7
                                    width: 1.6
                                    x: 9
                                    y: 9
                                }
                            }

                            Keys.onPressed: function (event) {
                                if (event.key === Qt.Key_Back || event.key === Qt.Key_Escape) {
                                    picker.closePicker();
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_Left) {
                                    recentsRow.focusAt(recentsRow.index - 1);
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_Right) {
                                    recentsRow.focusAt(recentsRow.index + 1);
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_Up) {
                                    picker.focusField();
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_Down) {
                                    picker.focusResults();
                                    event.accepted = true;
                                } else if (event.key === Qt.Key_Menu || event.key === Qt.Key_Delete) {
                                    recentsRow.removeAt(index);
                                    event.accepted = true;
                                } else if (picker.isConfirmKey(event.key)) {
                                    recentsRow.activate(index);
                                    event.accepted = true;
                                }
                            }
                        }
                    }
                }
            }

            ListView {
                id: results

                Layout.fillHeight: true
                Layout.fillWidth: true
                Layout.leftMargin: 14
                Layout.rightMargin: 14
                clip: true
                focus: false
                model: resultsModel
                spacing: 6

                Keys.onPressed: function (event) {
                    if (event.key === Qt.Key_Back || event.key === Qt.Key_Escape) {
                        picker.closePicker();
                        event.accepted = true;
                    } else if (picker.isConfirmKey(event.key)) {
                        picker.choose(results.currentIndex);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Up && results.currentIndex === 0) {
                        picker.startTyping();
                        event.accepted = true;
                    }
                }

                delegate: Rectangle {
                    id: card

                    Accessible.focusable: true
                    Accessible.name: picker.liveMode ? (model.channel + " " + model.title) : model.title
                    Accessible.role: Accessible.ListItem
                    border.color: (picker.focusArea === "results"
                                   && results.currentIndex === index) ? "#7fc4ff" : "transparent"
                    border.width: 2
                    color: border.color !== "transparent" ? "#1e2830" : "transparent"
                    height: 88
                    radius: 10
                    width: results.width

                    Row {
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 16

                        Image {
                            asynchronous: true
                            cache: true
                            fillMode: Image.PreserveAspectCrop
                            height: 72
                            source: picker.liveMode ? (model.thumbUrl || "") : (model.avatarUrl || "")
                            sourceSize.height: 72
                            sourceSize.width: 128
                            width: 128
                        }

                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4
                            width: parent.width - 160

                            Text {
                                color: "white"
                                elide: Text.ElideRight
                                font.bold: true
                                font.pixelSize: 19
                                text: picker.liveMode ? model.channel : model.title
                                width: parent.width
                            }

                            Text {
                                color: "#9fb0bd"
                                elide: Text.ElideRight
                                font.pixelSize: 15
                                text: picker.liveMode
                                      ? ((model.title || "") + (model.viewers ? "  ·  " + model.viewers : ""))
                                      : (model.handle || "")
                                width: parent.width
                            }
                        }
                    }

                    Keys.onPressed: function (event) {
                        if (event.key === Qt.Key_Back || event.key === Qt.Key_Escape) {
                            picker.closePicker();
                            event.accepted = true;
                        } else if (picker.isConfirmKey(event.key)) {
                            picker.choose(card.ListView.view.currentIndex);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up && card.ListView.view.currentIndex === 0) {
                            picker.startTyping();
                            event.accepted = true;
                        }
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                Layout.leftMargin: 26
                Layout.rightMargin: 26
                color: "#e0a33a"
                font.pixelSize: 15
                text: picker.statusText.length > 0
                      ? picker.statusText
                      : (!LiveTiles.playerInstalled()
                         ? qsTr("SmartTube must be installed on this TV to play YouTube.")
                         : "")
                visible: text.length > 0
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                Layout.leftMargin: 26
                Layout.rightMargin: 26
                color: "#8b969e"
                font.pixelSize: 14
                text: qsTr("Streams play in SmartTube (the YouTube app) — one press opens them.")
                wrapMode: Text.WordWrap
            }

            Text {
                Layout.fillWidth: true
                Layout.leftMargin: 26
                Layout.rightMargin: 26
                Layout.bottomMargin: 10
                color: "#6f7b84"
                font.pixelSize: 14
                text: picker.searching ? qsTr("searching…")
                                       : (recentsRow.visible
                                          ? qsTr("OK runs a recent · MENU (⊛) deletes it · DOWN for results · BACK closes")
                                          : qsTr("OK chooses · BACK closes · type to change the search"))
            }
        }
    }

    onClosed: {
        stopTyping();
        searchDebounce.stop();
    }
}
