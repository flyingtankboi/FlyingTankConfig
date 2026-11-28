import QtQuick
import qs

// Vertical segmented level bar (fills from the bottom).
// Click or drag on it to emit `requested(fraction)`.
Item {
    id: root

    property real level: 0              // 0–100
    property bool dimmed: false         // all cells dark (e.g. muted)
    property int count: 10
    property int redIndex: -1           // this cell is red when on, -1 for none
    property real angle: 25
    property real barHeight: 10
    property real gap: 2
    property real emptyDelta: -0.3

    property color whiteColor: Theme.colors.fill
    property color redColor: Theme.colors.signal
    property color darkColor: Theme.colors.surface

    signal requested(real fraction)

    readonly property real normalHeight: Math.round(barHeight * 0.8)
    readonly property real emptyHeight: Math.round(barHeight * 0.5)
    readonly property real edgePadding: Math.abs(Math.tan(angle * Math.PI / 180) * barHeight) / 2
    readonly property real usable: height - 2 * edgePadding
    readonly property real pitch: usable / count
    readonly property real onWidth: pitch - gap
    readonly property real offWidth: Math.max(1, onWidth + emptyDelta * gap)

    // How many cells are filled, e.g. 3.4 out of 6
    readonly property real filled: level * count / 100

    implicitWidth: barHeight
    implicitHeight: count * 16

    // Same range as the cells: bottom cell = 0, top cell = 1
    function requestFromY(y) {
        root.requested(Math.max(0, Math.min(1, 1 - (y - edgePadding) / usable)))
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: (mouse) => root.requestFromY(mouse.y)
        onPositionChanged: (mouse) => { if (pressed) root.requestFromY(mouse.y) }
    }

    Repeater {
        model: root.count

        delegate: Parallelogram {
            required property int index

            readonly property int slot: root.count - 1 - index
            readonly property real centerY: root.edgePadding + slot * root.pitch + root.pitch / 2

            readonly property bool isOn: root.filled > index
            // How full this cell is: 0–1 (1 = full)
            readonly property real partial: Math.min(1, root.filled - index)

            function log10(value) {
                if (value <= 0) return 0
                return Math.log(value) / Math.LN10
            }

            rotation: 90
            angle: root.angle

            width: isOn ? root.onWidth * (6 * log10(partial * 10) + 4) / 10
                        : root.offWidth
            height: isOn ? root.normalHeight : root.emptyHeight

            x: root.width / 2 - width / 2
            y: centerY - height / 2

            color: root.dimmed ? root.darkColor
                 : isOn && index === root.redIndex ? root.redColor
                 : isOn ? root.whiteColor
                 : root.darkColor
        }
    }
}