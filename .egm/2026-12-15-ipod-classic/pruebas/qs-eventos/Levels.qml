pragma Singleton
import Quickshell
import QtQuick
Singleton { property real total: 0; function nudgeVolume(d) { total += d } }
