import QtQuick
import qs

// A card's header, in the rack bar's caps: title left, an aside (or any
// children, e.g. buttons) right, a hairline across the card below.
//   TITLE ················ ASIDE
//   ────────────────────────────
Item {
    id: root

    default property alias trailing: right.data
    property string title
    property string aside
    property color titleColor: Theme.fg
    property int barHeight: 30

    width: parent ? parent.width : 0
    height: barHeight

    Caps {
        id: titleText
        anchors { left: parent.left; leftMargin: Theme.inset; right: right.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
        text: root.title
        color: root.titleColor
        font.pixelSize: Theme.capsSize + 1
        elide: Text.ElideRight
    }

    Row {
        id: right
        anchors { right: parent.right; rightMargin: Theme.inset; verticalCenter: parent.verticalCenter }
        spacing: 6

        Caps {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: root.aside
            color: Theme.subtext
        }
    }

    Rectangle {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: 1
        color: Theme.bgHighlight
    }
}
