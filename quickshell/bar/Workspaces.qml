import QtQuick
import qs
import qs.services

// The workspaces on this output as a row of numbers, 1 2 3 or 一 二 三
// (the clock's English/Japanese toggle, Status.japaneseDate, switches
// both), for a Panel. The active one is bright with a bar under it at the
// panel's foot: blue when this output has keyboard focus too, grey
// otherwise; red while urgent. Empty workspaces are dim.
Row {
    id: root

    required property string output
    // from the bottom of a number to the panel's foot, where the marker sits
    property real footGap: 2

    spacing: 2

    Repeater {
        model: Niri.workspacesOn(root.output)

        delegate: Item {
            id: ws

            required property var modelData
            readonly property bool active: modelData.is_active
            readonly property bool focused: active && modelData.is_focused
            readonly property bool empty: modelData.active_window_id === null
            // named workspaces keep their name in either language
            readonly property bool kanji: Status.japaneseDate && !modelData.name
            readonly property color hue: modelData.is_urgent ? Theme.red
                : focused ? Theme.accent
                : Theme.fg

            implicitWidth: Math.max(22, num.implicitWidth + 10)
            implicitHeight: num.implicitHeight

            Mono {
                id: num
                anchors.centerIn: parent
                text: ws.modelData.name ?? (ws.kanji ? Theme.kanji(ws.modelData.idx) : ws.modelData.idx)
                font.family: ws.kanji ? Theme.japanese : Theme.mono
                font.pixelSize: ws.kanji ? Theme.readoutSize + 1 : Theme.readoutSize
                font.weight: ws.active ? Font.DemiBold : Font.Normal
                color: ws.modelData.is_urgent || ws.active ? ws.hue
                     : click.containsMouse ? Theme.fg
                     : ws.empty ? Theme.comment
                     : Theme.fgDark
            }

            // the marker, below the number at the panel's foot
            Rectangle {
                visible: ws.active || ws.modelData.is_urgent
                // from the Row's foot: a named workspace (mono) can be
                // shorter than its kanji neighbours
                y: root.height + root.footGap
                width: ws.width
                height: 2
                color: ws.focused || ws.modelData.is_urgent ? ws.hue : Theme.gutter
            }

            // reaches up over the label and down to the foot, so the whole
            // column of the panel is the target
            MouseArea {
                id: click
                anchors { fill: parent; topMargin: -16; bottomMargin: ws.height - root.height - root.footGap - 4 }
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Niri.focusWorkspace(ws.modelData)
            }
        }
    }
}
