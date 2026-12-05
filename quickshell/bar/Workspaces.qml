import QtQuick
import qs
import qs.services

// One tile per workspace on this output, numbered 1 2 3 or 一 二 三 (the
// clock's English/Japanese toggle, Status.japaneseDate, switches both).
// The active one is filled: blue when this output has keyboard focus too,
// lifted otherwise. Empty workspaces are dim.
Row {
    id: root

    required property string output

    spacing: Theme.tileGap

    Repeater {
        model: Niri.workspacesOn(root.output)

        delegate: MouseArea {
            id: ws

            required property var modelData
            readonly property bool active: modelData.is_active
            readonly property bool focused: active && modelData.is_focused
            readonly property bool empty: modelData.active_window_id === null
            // named workspaces keep their name in either language
            readonly property bool kanji: Status.japaneseDate && !modelData.name

            implicitWidth: Theme.tileHeight + 4
            implicitHeight: Theme.tileHeight
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Niri.focusWorkspace(modelData)

            Rectangle {
                anchors.fill: parent
                color: ws.modelData.is_urgent ? Theme.red
                     : ws.focused ? Theme.accent
                     : ws.active || ws.containsMouse ? Theme.bgHighlight
                     : Theme.tile
                Behavior on color { ColorAnimation { duration: 160 } }
            }

            Mono {
                anchors.centerIn: parent
                text: ws.modelData.name ?? (ws.kanji ? Theme.kanji(ws.modelData.idx) : ws.modelData.idx)
                font.family: ws.kanji ? Theme.japanese : Theme.mono
                font.pixelSize: ws.kanji ? 13 : 11
                font.weight: ws.active ? Font.DemiBold : Font.Normal
                color: ws.modelData.is_urgent || ws.focused ? Theme.bgDark
                     : ws.active ? Theme.fg
                     : ws.empty ? Theme.comment
                     : Theme.fgDark
            }
        }
    }
}
