import QtQuick

// A D-pad keyboard for the TV. The system on-screen keyboard is not dependable on a
// set-top box (on the Mi Box it never opened for the city field at all), and it also
// steals the remote's focus. This one is ours: the remote moves a cursor, OK types.
//
// The host owns the text: it listens to `typed` and decides what to do.
FocusScope {
    id: keyboard

    // The last subtitle the host wants shown above the keys (e.g. "searching…").
    property string hint
    property int cursorRow: 0
    property int cursorCol: 0
    property var rows: [
        ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P"],
        ["A", "S", "D", "F", "G", "H", "J", "K", "L", "É"],
        ["Z", "X", "C", "V", "B", "N", "M", "Ç", "È", "À"],
        ["ESPACE", "EFFACER", "VIDER"]
    ]

    // Emitted with the label of the key that was pressed. The three wide keys send
    // "SPACE", "DEL" and "CLEAR" so the host does not have to translate UI text.
    signal typed(string key)
    // Down on the last row leaves the keyboard (the host moves to the suggestion list).
    signal done()

    // The key that opened this pane is still in flight when the keyboard takes focus;
    // without this guard it types its own character (measured: the opening OK typed a Q).
    property bool armed: false

    implicitHeight: column.implicitHeight + 12
    activeFocusOnTab: true

    function activate() {
        cursorRow = 0;
        cursorCol = 0;
        armed = false;
        forceActiveFocus();
        armTimer.restart();
    }

    Timer {
        id: armTimer

        interval: 220
        repeat: false

        onTriggered: keyboard.armed = true
    }

    Column {
        id: column

        anchors.centerIn: parent
        spacing: 6

        Repeater {
            model: keyboard.rows.length

            Row {
                id: keyRow

                // Captured here: inside the inner delegate `index` is the key, not the row.
                property int rowIndex: index
                property var labels: keyboard.rows[rowIndex]

                spacing: 6

                Repeater {
                    model: keyRow.labels.length

                    Rectangle {
                        id: keycap

                        property string label: keyRow.labels[model.index]
                        property bool current: keyboard.cursorRow === keyRow.rowIndex && keyboard.cursorCol === model.index

                        Accessible.role: Accessible.Button
                        Accessible.name: label
                        Accessible.focusable: true

                        color: current ? "#3F6E8C" : "#2A2C2E"
                        height: 40
                        radius: 4
                        width: label === "ESPACE" ? 190 : label === "EFFACER" ? 110 : label === "VIDER" ? 90 : 56

                        Text {
                            anchors.centerIn: parent
                            color: "white"
                            font.pixelSize: 16
                            text: keycap.label
                        }
                        Rectangle {
                            anchors.fill: parent
                            border.color: keycap.current && keyboard.activeFocus ? "white" : "transparent"
                            border.width: 2
                            color: "transparent"
                            radius: 4
                        }
                    }
                }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            color: "#8AA"
            font.pixelSize: 11
            text: keyboard.hint
        }
    }

    Keys.onPressed: function (event) {
        if (!armed) {
            // Swallow the key that opened the pane instead of typing it.
            event.accepted = true;
            return;
        }
        var row = rows[cursorRow];
        if (event.key === Qt.Key_Left) {
            cursorCol = Math.max(0, cursorCol - 1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Right) {
            cursorCol = Math.min(row.length - 1, cursorCol + 1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Up) {
            cursorRow = Math.max(0, cursorRow - 1);
            cursorCol = Math.min(cursorCol, rows[cursorRow].length - 1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Down) {
            if (cursorRow === rows.length - 1) {
                done();
                event.accepted = true;
                return;
            }
            cursorRow = Math.min(rows.length - 1, cursorRow + 1);
            cursorCol = Math.min(cursorCol, rows[cursorRow].length - 1);
            event.accepted = true;
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            var label = rows[cursorRow][cursorCol];
            if (label === "ESPACE")
                typed("SPACE");
            else if (label === "EFFACER")
                typed("DEL");
            else if (label === "VIDER")
                typed("CLEAR");
            else
                typed(label);
            event.accepted = true;
        }
    }
}
