pragma Singleton
import Quickshell
import QtQuick

// Levels simulado: Media.qml solo necesita `show`
Singleton {
    property real total: 0
    function nudgeVolume(d) { total += d }
    function show(kind, duration) { }
}
