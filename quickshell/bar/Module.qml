import QtQuick
import qs

// One bar item as a segment (see Tile.qml): an icon and/or a short value,
// edged by a seam. Hover lifts it when it's clickable; scrollable; a
// HoverCard child follows containsMouse.
WheelArea {
    id: root

    property string icon
    property string text
    property color iconColor: Theme.fgDark
    property color textColor: Theme.fg
    // which edge gets the 1px seam (see Seams.qml)
    property bool seamLeft: false
    property bool seamRight: false

    signal leftClicked
    signal rightClicked

    implicitWidth: content.width + 20
    implicitHeight: Theme.tileHeight
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor

    onClicked: mouse => mouse.button === Qt.RightButton ? rightClicked() : leftClicked()

    Rectangle {
        anchors.fill: parent
        color: root.containsMouse && root.cursorShape === Qt.PointingHandCursor
            ? Theme.bgHighlight : Theme.tile
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 6

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.icon !== ""
            text: root.icon
            color: root.iconColor
        }
        Mono {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.text !== ""
            text: root.text
            color: root.textColor
        }
    }

    Seams { atLeft: root.seamLeft; atRight: root.seamRight }
}
