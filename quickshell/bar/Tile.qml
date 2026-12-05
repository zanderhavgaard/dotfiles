import QtQuick
import qs

// One segment of the bar: full bar height, the bar's own colour, edged by a
// 1px seam; its content centred with `pad` either side. Children are laid
// out from (0, 0) and centred as a block.
Rectangle {
    id: root

    default property alias content: holder.data
    property int pad: 10
    // which edge gets the 1px seam (see Seams.qml)
    property bool seamLeft: false
    property bool seamRight: false

    implicitWidth: holder.width + 2 * pad
    implicitHeight: Theme.tileHeight
    color: Theme.tile

    Item {
        id: holder
        anchors.centerIn: parent
        width: childrenRect.width
        height: childrenRect.height
    }

    Seams { atLeft: root.seamLeft; atRight: root.seamRight }
}
