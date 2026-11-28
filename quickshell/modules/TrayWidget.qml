import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs
import qs.components as Components

// System tray: monochrome icons between two chevrons.
// Scrolls when there are more than `maxVisible` icons; the chevrons light up
// when icons are hidden above or below. Menus open in a HudPanel.
Item {
    id: widget

    property int iconSize: 16
    property int spacing: 8
    property int maxVisible: 6

    // Per-app settings, keyed by tray id (lowercase)
    //   glyph: Nerd Font icon (leave out to use the app's own icon)
    //   size: icon size in px
    //   title: menu panel title
    //   menuOnClick: left click opens the menu (for apps that ignore activate)
    property var apps: ({
        "vesktop":            { glyph: "\uf392", size: 12, title: "Discord" },
        "steam":              { glyph: "\uf1b6", size: 20, title: "Steam", menuOnClick: true },
        "rog control center": { title: "ROG", menuOnClick: true }
    })

    // Which tray item's menu is open, its settings, and the icon it's attached to
    property var activeItem: null
    property var activeApp: null
    property Item activeAnchor: null

    readonly property real listHeight:
        Math.max(0, Math.min(list.count, maxVisible) * (iconSize + spacing) - spacing)

    implicitWidth: iconSize + 4
    implicitHeight: topChevron.height + listHeight + bottomChevron.height + 2 * spacing
    visible: list.count > 0

    // Is the mouse over the tray?
    HoverHandler { id: trayHover }

    // Close the menu once the mouse has left both the tray and the panel for a moment
    Timer {
        interval: 400
        running: menuPanel.open && !menuPanel.hovered && !trayHover.hovered
        onTriggered: menuPanel.open = false
    }

    // Small chevron, pointing down (or up)
    component Chevron: Shape {
        id: chev
        property bool up: false
        property color color: Theme.colors.fgDim

        width: 8
        height: 4
        preferredRendererType: Shape.CurveRenderer
        Behavior on color { ColorAnimation { duration: Theme.anim.fast } }

        ShapePath {
            fillColor: "transparent"
            strokeColor: chev.color
            strokeWidth: 1.5
            startX: 0; startY: chev.up ? 4 : 0
            PathLine { x: 4; y: chev.up ? 0 : 4 }
            PathLine { x: 8; y: chev.up ? 4 : 0 }
        }
    }

    // Top chevron, peach when icons are hidden above
    Chevron {
        id: topChevron
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        color: list.atYBeginning ? Theme.colors.fgDim : Theme.colors.accent
    }

    ListView {
        id: list
        anchors.top: topChevron.bottom
        anchors.topMargin: widget.spacing
        anchors.horizontalCenter: parent.horizontalCenter
        width: widget.iconSize
        height: widget.listHeight
        clip: true
        spacing: widget.spacing
        boundsBehavior: Flickable.StopAtBounds
        model: SystemTray.items

        delegate: Item {
            id: entry
            required property SystemTrayItem modelData

            width: widget.iconSize
            height: widget.iconSize

            // This app's settings (exact id, or the part before "_" for Electron apps)
            readonly property var app: {
                const id = modelData.id.toLowerCase()
                return widget.apps[id] || widget.apps[id.split("_")[0]] || null
            }
            readonly property string glyph: app && app.glyph ? app.glyph : ""
            readonly property int glyphSize: app && app.size ? app.size : widget.iconSize
            readonly property bool menuOnClick: app !== null && app.menuOnClick === true

            readonly property color tint:
                area.containsMouse || modelData.status === Status.NeedsAttention
                    ? Theme.colors.accent
                    : Theme.colors.fg

            // Known app: your own glyph
            Text {
                visible: entry.glyph !== ""
                anchors.centerIn: parent
                text: entry.glyph
                color: entry.tint
                font.family: Theme.fonts.mono
                font.pixelSize: entry.glyphSize
                Behavior on color { ColorAnimation { duration: Theme.anim.fast } }
            }

            // Otherwise: the app's own icon, turned into a flat silhouette in the tint color
            IconImage {
                visible: entry.glyph === ""
                anchors.centerIn: parent
                width: entry.glyphSize
                height: entry.glyphSize
                source: entry.modelData.icon
                layer.enabled: true
                layer.effect: MultiEffect {
                    brightness: 1.0
                    colorization: 1.0
                    colorizationColor: entry.tint
                }
            }

            MouseArea {
                id: area
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor

                onClicked: (mouse) => {
                    // Middle click: the app's secondary action
                    if (mouse.button === Qt.MiddleButton) {
                        entry.modelData.secondaryActivate()
                        return
                    }

                    // Right click, or apps that only work through their menu: open the menu panel
                    if (mouse.button === Qt.RightButton || entry.menuOnClick || entry.modelData.onlyMenu) {
                        if (!entry.modelData.hasMenu) return

                        // Same icon again: close. Otherwise: switch to this app's menu
                        if (menuPanel.open && widget.activeItem === entry.modelData) {
                            menuPanel.open = false
                            return
                        }
                        widget.activeItem = entry.modelData
                        widget.activeApp = entry.app
                        widget.activeAnchor = entry
                        menuPanel.open = true
                        return
                    }

                    // Left click: open / show the app
                    entry.modelData.activate()
                }
            }
        }
    }

    // Bottom chevron, peach when icons are hidden below
    Chevron {
        id: bottomChevron
        anchors.top: list.bottom
        anchors.topMargin: widget.spacing
        anchors.horizontalCenter: parent.horizontalCenter
        up: true
        color: list.atYEnd ? Theme.colors.fgDim : Theme.colors.accent
    }

    // Turns the active app's menu into a list of entries
    QsMenuOpener {
        id: opener
        menu: widget.activeItem ? widget.activeItem.menu : null
    }

    // The menu, opening to the right of the clicked icon
    Components.HUDPanel {
        id: menuPanel
        anchor.item: widget.activeAnchor || widget
        anchor.edges: Edges.Right | Edges.Top
        anchor.gravity: Edges.Right | Edges.Bottom
        anchor.margins.left : 26
        fromRight: false

        // Custom title from `apps`, else the app's own title, else its id
        title: widget.activeApp && widget.activeApp.title ? widget.activeApp.title
             : widget.activeItem ? (widget.activeItem.title || widget.activeItem.id)
             : ""

        Column {
            width: 190
            spacing: 2

            Repeater {
                model: opener.children

                delegate: Item {
                    id: row
                    required property QsMenuEntry modelData

                    readonly property bool hot: rowArea.containsMouse && modelData.enabled

                    width: parent.width
                    height: modelData.isSeparator ? 9 : 26

                    // Separator: a thin line
                    Rectangle {
                        visible: row.modelData.isSeparator
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        height: 1
                        color: Theme.colors.surface
                    }

                    // Hover background
                    Rectangle {
                        visible: !row.modelData.isSeparator
                        anchors.fill: parent
                        color: row.hot ? Theme.alpha(Theme.colors.surface, 0.7) : "transparent"
                        Behavior on color { ColorAnimation { duration: Theme.anim.fast } }
                    }

                    // Peach marker on the left while hovered
                    Rectangle {
                        visible: !row.modelData.isSeparator
                        width: 2
                        height: parent.height - 8
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.colors.accent
                        opacity: row.hot ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.anim.fast } }
                    }

                    // Entry text, nudged right while hovered
                    Text {
                        visible: !row.modelData.isSeparator
                        x: row.hot ? 18 : 14
                        width: parent.width - x - 8
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        text: (row.modelData.buttonType !== QsMenuButtonType.None
                                   ? (row.modelData.checkState === Qt.Checked ? "■ " : "□ ")
                                   : "")
                              + row.modelData.text
                        color: !row.modelData.enabled ? Theme.colors.fgDim
                             : row.hot ? Theme.colors.accent
                             : Theme.colors.fg
                        font.family: Theme.fonts.family
                        font.pixelSize: Theme.fonts.md

                        Behavior on x { NumberAnimation { duration: Theme.anim.fast; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: Theme.anim.fast } }
                    }

                    MouseArea {
                        id: rowArea
                        visible: !row.modelData.isSeparator
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: row.modelData.enabled
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            row.modelData.triggered()
                            menuPanel.open = false
                        }
                    }
                }
            }
        }
    }
}