import QtCore
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// ChannelPicker — "what do you want to watch?" for the live-tiles feature.
//
// Two modes, one screen:
//   mode === "live"     search the live streams of any channel (the page's own Live filter)
//   mode === "channel"  search channels, to make a shortcut to one
//
// The typing happens in an Android EditText (see Launcher.java): Qt hands the IME an
// EditorInfo with inputType NULL, so a plain QML field gets a keyboard with no keys on a
// TV. `__platform.openTextInput()` puts a real editor under the invisible QML field, and
// its text arrives as textInputChanged. Same bridge the city field uses.
Popup {
    id: picker

    property string mode: "live"
    property string queryText: ""
    property bool searching: false
    property string statusText: ""
    property var recents: []

    signal picked(var record)

    // A Popup is not an Item: no anchors. Centre it by arithmetic on its parent.
    closePolicy: Popup.NoAutoClose
    dim: true
    focus: true
    // Sizing is taken from the window overlay, not from the declaring item: measured on
    // the Mi Box, the popup rendered as a ~108 px black bar at the bottom of the screen
    // because its `parent` did not resolve to the full-window item. Overlay.overlay is
    // the surface a Popup is actually drawn on.
    // With the IME open the window is panned/resized too, so the picker lives in the top
    // half: the results must stay visible while the user types.
    height: parent ? Math.min(parent.height * 0.56, 620) : 560
    modal: true
    padding: 0
    parent: Overlay.overlay
    width: parent ? Math.min(parent.width * 0.92, 1800) : 1700
    x: parent ? (parent.width - width) / 2 : 100
    y: parent ? Math.max(16, parent.height * 0.03) : 24

    readonly property bool liveMode: mode === "live"
    readonly property string heading: liveMode ? qsTr("Live YouTube stream")
                                               : qsTr("YouTube channel")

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
        // The popup's enter animation runs first; asking for the native editor during it
        // ends with the IME attached to nothing.
        typingDelay.restart();
    }

    function startTyping() {
        field.forceActiveFocus();
        var win = field.Window.window;
        var p = field.mapToItem(null, 0, 0);
        __platform.openTextInput(field.text, p.x / win.width, p.y / win.height,
                                 field.width / win.width, field.height / win.height);
    }

    function stopTyping() {
        __platform.closeTextInput();
    }

    function focusResults() {
        if (resultsModel.count > 0)
            results.forceActiveFocus();
        else
            field.forceActiveFocus();
    }

    function closePicker() {
        stopTyping();
        searchDebounce.stop();
        close();
    }

    // --- searching -------------------------------------------------------------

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
            var rows = picker.liveMode ? YouTubeParse.parseLiveSearch(xhr.responseText)
                                       : YouTubeParse.parseChannelSearch(xhr.responseText);
            if (picker.liveMode) {
                rows = YouTubeParse.rankLive(rows, q).filter(function (r) { return r.live; });
            } else {
                rows = YouTubeParse.rankChannels(rows, q);
            }
            resultsModel.clear();
            for (var i = 0; i < rows.length; ++i)
                resultsModel.append(rows[i]);
            statusText = rows.length === 0
                    ? (picker.liveMode ? qsTr("Nothing live right now for “%1”.").arg(q)
                                       : qsTr("No channel found for “%1”.").arg(q))
                    : "";
            // Do NOT pull the focus out of the field when the results land: taking Qt's
            // focus off the field closes the IME mid-word (measured on the Mi Box — the
            // keyboard vanished and the text never arrived). The user leaves the field
            // with the keyboard's own done key, which arrives as textInputDone.
            if (rows.length === 0)
                field.forceActiveFocus();
        };
        xhr.open("GET", YouTubeParse.searchUrl(q, picker.liveMode));
        xhr.timeout = 20000;
        xhr.ontimeout = function () {
            searching = false;
            statusText = qsTr("No answer from YouTube — check the connection.");
        };
        xhr.send();
    }

    property var activeXhr: null

    // --- choosing --------------------------------------------------------------

    function choose(index) {
        if (index < 0 || index >= resultsModel.count)
            return;
        var row = resultsModel.get(index);
        recentsStore.push(queryText);
        var record = liveMode ? YouTubeParse.liveRecord(row, new Date().toISOString())
                              : YouTubeParse.channelRecord(row, new Date().toISOString());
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
    }

    Connections {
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

        target: __platform
    }

    background: Rectangle {
        border.color: "#3a3f44"
        border.width: 2
        color: "#12161a"
        radius: 14
    }

    // The content is a FocusScope that owns BACK: a popup you cannot leave is a trap, and
    // on a TV BACK is the only way out. It also catches Escape for the desktop build.
    contentItem: FocusScope {
        Keys.onPressed: function (event) {
            if (event.key === Qt.Key_Back || event.key === Qt.Key_Escape) {
                picker.closePicker();
                event.accepted = true;
            }
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 14
        }
    }

        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: 56
            Layout.topMargin: 14

            Text {
                anchors.fill: parent
                anchors.leftMargin: 26
                color: "white"
                font.bold: true
                font.pixelSize: 22
                text: picker.heading + (picker.searching ? "  ·  " + qsTr("searching…") : "")
                verticalAlignment: Text.AlignVCenter
            }
        }

        // the visible field — its real editor is the native one behind it
        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 26
            Layout.preferredHeight: 62
            Layout.rightMargin: 26
            border.color: field.activeFocus ? "#7fc4ff" : "#2c3238"
            border.width: 2
            color: "#1b2026"
            radius: 10

            TextField {
                id: field

                anchors.fill: parent
                anchors.margins: 8
                color: "white"
                focus: true
                font.pixelSize: 20
                placeholderText: picker.liveMode ? qsTr("Type a channel or stream name…")
                                                 : qsTr("Type a channel name…")
                placeholderTextColor: "#7a8288"
                readOnly: true
                text: picker.queryText

                background: Rectangle {
                    color: "transparent"
                }
            }

            Keys.onPressed: function (event) {
                if (event.key === Qt.Key_Back || event.key === Qt.Key_Escape) {
                    picker.closePicker();
                    event.accepted = true;
                } else if (picker.isConfirmKey(event.key) || event.key === Qt.Key_Down) {
                    picker.focusResults();
                    event.accepted = true;
                }
            }
        }

        // recents, when nothing is typed yet
        Flow {
            Layout.fillWidth: true
            Layout.leftMargin: 26
            Layout.rightMargin: 26
            spacing: 10
            visible: picker.queryText.length === 0 && picker.recents.length > 0

            Repeater {
                model: picker.recents

                Rectangle {
                    color: "#1f262d"
                    height: 40
                    radius: 20
                    width: chipText.width + 36

                    Text {
                        id: chipText

                        anchors.centerIn: parent
                        color: "#cfd6dc"
                        font.pixelSize: 16
                        text: modelData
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
            model: ListModel {
                id: resultsModel
            }
            spacing: 6

            delegate: Rectangle {
                id: card

                property bool isCurrent: ListView.isCurrentItem

                Accessible.focusable: true
                Accessible.name: picker.liveMode ? (model.channel + " " + model.title) : model.title
                Accessible.role: Accessible.ListItem
                border.color: card.activeFocus ? "#7fc4ff" : "transparent"
                border.width: 2
                color: card.activeFocus ? "#1e2830" : "transparent"
                height: 92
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
                        height: 76
                        source: picker.liveMode ? (model.thumbUrl || "") : (model.avatarUrl || "")
                        sourceSize.height: 76
                        sourceSize.width: 134
                        width: 134

                        Rectangle {
                            anchors.fill: parent
                            color: "#0d1114"
                            visible: parent.status !== Image.Ready
                            z: -1
                        }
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
                            text: {
                                if (!picker.liveMode)
                                    return model.handle || "";
                                var parts = [];
                                if (model.title)
                                    parts.push(model.title);
                                if (model.viewers)
                                    parts.push(model.viewers);
                                return parts.join("  ·  ");
                            }
                            width: parent.width
                        }
                    }
                }

                Keys.onPressed: function (event) {
                    if (picker.isConfirmKey(event.key)) {
                        picker.choose(card.ListView.view.currentIndex);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Back || event.key === Qt.Key_Escape) {
                        picker.closePicker();
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Up && card.ListView.view.currentIndex === 0) {
                        picker.startTyping();
                        event.accepted = true;
                    }
                }
            }

            Keys.onPressed: function (event) {
                if (picker.isConfirmKey(event.key)) {
                    picker.choose(results.currentIndex);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Back || event.key === Qt.Key_Escape) {
                    picker.closePicker();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Up && results.currentIndex === 0) {
                    picker.startTyping();
                    event.accepted = true;
                }
            }
        }

        Text {
            Layout.fillWidth: true
            Layout.leftMargin: 26
            Layout.rightMargin: 26
            color: "#e0a33a"
            font.pixelSize: 15
            horizontalAlignment: Text.AlignLeft
            text: picker.statusText.length > 0 ? picker.statusText
                                               : (!picker.playerInstalled()
                                                  ? qsTr("SmartTube must be installed on this TV to play YouTube.")
                                                  : "")
            visible: text.length > 0
            wrapMode: Text.WordWrap
        }

        Text {
            Layout.fillWidth: true
            Layout.leftMargin: 26
            Layout.rightMargin: 26
            color: "#6f7b84"
            font.pixelSize: 14
            text: picker.searching ? qsTr("searching…")
                                   : qsTr("OK chooses · BACK closes")
        }

        Item {
            Layout.preferredHeight: 8
        }
        }
    }

    onClosed: {
        stopTyping();
        searchDebounce.stop();
    }
}
