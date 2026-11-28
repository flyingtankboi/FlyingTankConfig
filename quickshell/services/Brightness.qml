pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Check the name with: ls /sys/class/backlight
    property string device: "amdgpu_bl1"

    property int current: 0
    property int max: 1
    readonly property real level: Math.round(current / max * 100)   // 0–100

    property int lastPct: -1

    // Set brightness from a fraction (0–1), never below 1 %
    function set(fraction) {
        const pct = Math.round(Math.max(0.01, Math.min(1, fraction)) * 100)
        if (pct === lastPct) return                 // skip repeats while dragging
        lastPct = pct
        current = Math.round(pct / 100 * max)       // update the bar immediately
        hold.restart()                              // ignore stale reads for a moment
        Quickshell.execDetached(["brightnessctl", "-d", device, "set", pct + "%"])
    }

    function step(delta) {
        set(current / max + delta)
    }

    // Brightness keys call these: qs ipc call brightness up / down
    IpcHandler {
        target: "brightness"
        function up(): void { root.step(0.05) }
        function down(): void { root.step(-0.05) }
    }

    FileView {
        id: currentFile
        path: "/sys/class/backlight/" + root.device + "/brightness"
        onLoaded: {
            if (hold.running) return
            root.current = parseInt(text())
            root.lastPct = -1
        }
    }

    FileView {
        path: "/sys/class/backlight/" + root.device + "/max_brightness"
        onLoaded: root.max = parseInt(text())
    }

    // After a change, don't trust reads until brightnessctl has applied it
    Timer {
        id: hold
        interval: 800
    }

    // Still poll, for changes made elsewhere (hypridle)
    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: currentFile.reload()
    }
}