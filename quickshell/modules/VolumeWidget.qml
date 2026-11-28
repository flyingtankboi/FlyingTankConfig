import QtQuick
import Quickshell.Services.Pipewire
import qs
import qs.components as Components

Item {
    id: widget

    property int fontSize: 12
    property string fontFamily: Theme.fonts.family

    property string offIcon  : "\uf026"
    property string lowIcon  : "\uf027"
    property string midIcon  : "\uefcf"
    property string highIcon : "\uf028"

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink !== null && sink.audio !== null
    readonly property bool muted: ready && sink.audio.muted
    readonly property real volume: ready ? Math.round(sink.audio.volume * 100) : 0

    implicitWidth: Math.max(bar.implicitWidth, icon.implicitWidth)
    implicitHeight: bar.implicitHeight + icon.implicitHeight

    PwObjectTracker {
        objects: [ Pipewire.defaultAudioSink ]
    }

    Components.LevelBar {
        id: bar
        anchors.top: parent.top
        anchors.bottom: icon.top
        anchors.left: parent.left
        anchors.right: parent.right

        level: Math.min(100, widget.volume)
        dimmed: widget.muted
        redIndex: 0

        // Changing the volume also unmutes
        onRequested: (fraction) => {
            if (!widget.ready) return
            widget.sink.audio.volume = fraction
            widget.sink.audio.muted = false
        }
    }

    // Icon = mute button
    Text {
        id: icon
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter

        text: widget.muted || widget.volume === 0 ? widget.offIcon
            : widget.volume < 33 ? widget.lowIcon
            : widget.volume < 66 ? widget.midIcon
            : widget.highIcon

        font.family: widget.fontFamily
        font.pixelSize: widget.fontSize
        color: widget.muted ? Theme.colors.signal : Theme.colors.fg

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: if (widget.ready) widget.sink.audio.muted = !widget.muted
        }
    }
}