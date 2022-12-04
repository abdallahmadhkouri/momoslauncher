pragma Singleton
import QtQuick 2.0

QtObject {
    function capitalize(s) {
        return s[0].toUpperCase() + s.slice(1);
    }
}
