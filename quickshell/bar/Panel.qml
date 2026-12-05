import QtQuick
import QtQuick.Layouts
import qs

// One faceplate of the rack bar: a caps label over its readout (the
// children), and optionally a 2px level meter along its foot. Panels sit on
// the darker rail (Theme.rail) with Theme.panelGap between them.
//   VOL
//   45
//   ▔▔▔▔▔▔───────
Rectangle {
    id: root

    default property alias content: holder.data
    property string label
    property color labelColor: Theme.fgDark
    property string labelFont: Theme.sans
    property real meter: -1            // 0..1 draws the meter; below 0, none
    property color meterColor: Theme.fg
    property bool lit: false           // hovered and clickable
    property int pad: Theme.panelPad

    implicitWidth: Math.max(caps.visible ? caps.implicitWidth : 0, holder.width) + 2 * pad
    implicitHeight: Theme.tileHeight
    // in the bar's RowLayout, never squeezed below the readout (Media opts out)
    Layout.minimumWidth: implicitWidth
    color: lit ? Theme.bg : Theme.tile
    Behavior on color { ColorAnimation { duration: 120 } }

    Column {
        anchors {
            left: parent.left
            leftMargin: root.pad
            verticalCenter: parent.verticalCenter
        }
        spacing: 2

        Caps {
            id: caps
            visible: text !== ""
            // cut short if the panel is squeezed (Media)
            width: Math.min(implicitWidth, root.width - 2 * root.pad)
            elide: Text.ElideRight
            text: root.label
            color: root.labelColor
            font.family: root.labelFont
        }
        Item {
            id: holder
            width: childrenRect.width
            height: childrenRect.height
        }
    }

    Rectangle {
        visible: root.meter >= 0
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 2
        color: Theme.bgHighlight

        Rectangle {
            width: parent.width * Math.max(0, Math.min(1, root.meter))
            height: parent.height
            color: root.meterColor
            Behavior on width { NumberAnimation { duration: 160 } }
        }
    }
}
