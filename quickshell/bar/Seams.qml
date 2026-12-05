import QtQuick
import qs

// The 1px seams that edge a bar segment (Tile, Module, the clock). Left-hand
// segments draw theirs on the right, right-hand ones on the left, so two
// neighbours never double a line. Fills its parent; declare it last so it
// sits above the segment's background.
Item {
    id: root

    property bool atLeft: false
    property bool atRight: false

    anchors.fill: parent

    Rectangle {
        visible: root.atLeft
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        width: 1
        color: Theme.gutter
    }
    Rectangle {
        visible: root.atRight
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: 1
        color: Theme.gutter
    }
}
