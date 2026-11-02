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

    implicitHeight: column.implicitHeight + 12
    activeFocusOnTab: true

    function activate() {
        cursorRow = 0;
        cursorCol = 0;
        forceActiveFocus();
    }

    Column {
        id: column

        anchors.centerIn: parent
        spacing: 6

        Repeater {
            model: keyboard.rows.length

            Row {
                spacing: 6

                Repeater {
                    model: keyboard.rows[index].length

                    Rectangle {
                        id: keycap

                        property bool current: keyboard.cursorRow === index && keyboard.cursorCol === model.index

                        color: current ? "#3F6E8C" : "#2A2C2E"
                        height: 40
                        radius: 4
                        width: keyboard.rows[index][model.index] === "ESPACE" ? 190
                             : keyboard.rows[index][model.index] === "EFFACER" ? 110
                             : keyboard.rows[index][model.index] === "VIDER" ? 90 : 56

                        Accessible.role: Accessible.Button
                        Accessible.name: keyboard.rows[index][model.index]
                        Accessible.focusable: true

                        Text {
                            anchors.centerIn: parent
                            color: "white"
                            font.pixelSize: 16
                            text: keyboard.rows[index][model.index]

                            // The host reads this in the a11y dump to type a name.
                            opacity: 1
                        }
                        Rectangle {
                            anchors.fill: parent
                            color: "transparent"
                            border.color: current && keyboard.activeFocus ? "white" : "transparent"
                            border.width: 2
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
