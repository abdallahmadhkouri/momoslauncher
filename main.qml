import QtQuick
import QtQuick.Controls
import  momos

MWindow {
    Home {
        id: home
        anchors.fill: parent
    }
    onClosing: function(close) {
        home.closing(close)
    }
}
