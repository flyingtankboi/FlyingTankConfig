import QtQuick
import qs
import qs.components as Components
import qs.services as Services

Item {
    id: widget

    property int fontSize: 12
    property string fontFamily: Theme.fonts.family

    implicitWidth: Math.max(bar.implicitWidth, icon.implicitWidth)
    implicitHeight: bar.implicitHeight + icon.implicitHeight

    property string offIcon: "\u{f00de}"
    property string lowIcon: "\u{f00dd}"
    property string midIcon: "\u{f00df}"
    property string highIcon: "\u{f00e0}"

    Components.LevelBar {
        id: bar
        anchors.top: parent.top
        anchors.bottom: icon.top
        anchors.left: parent.left
        anchors.right: parent.right

        count: 6
        redIndex : 0
        level: Services.Brightness.level
        onRequested: (fraction) => Services.Brightness.set(fraction)
    }

    Text {
        id: icon
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter

        text: Services.Brightness.level < 5 ? widget.offIcon 
        : Services.Brightness.level < 90 ? widget.midIcon
        : widget.highIcon 

        font.family: widget.fontFamily
        font.pixelSize: widget.fontSize
        color: Theme.colors.fg
    }
}