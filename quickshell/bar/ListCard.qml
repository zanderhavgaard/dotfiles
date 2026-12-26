import QtQuick
import qs

// A hover card listing rows of a name and, right-aligned, a detail:
//   TITLE .................. ASIDE
//   fstab.pacnew
//   System Firmware  0.0.4 → 0.0.5
// rows: [{ name, detail, color }]; detail and color are optional.
HoverCard {
    id: root

    property var rows: []
    property int nameWidth: 170   // the name gets the whole row without a detail
    property int maxRows: 20

    cardWidth: 420

    Repeater {
        model: root.rows.slice(0, root.maxRows)

        delegate: Item {
            id: row
            required property var modelData
            readonly property string detail: modelData.detail || ""
            width: root.cardWidth
            height: 20

            Mono {
                id: name
                anchors { left: parent.left; leftMargin: Theme.inset; verticalCenter: parent.verticalCenter }
                width: row.detail !== "" ? root.nameWidth : root.cardWidth - 2 * Theme.inset
                elide: Text.ElideRight
                text: row.modelData.name
                color: row.modelData.color || Theme.fg
            }
            Mono {
                visible: row.detail !== ""
                anchors {
                    left: name.right
                    leftMargin: 10
                    right: parent.right
                    rightMargin: Theme.inset
                    verticalCenter: parent.verticalCenter
                }
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideMiddle
                text: row.detail
                color: Theme.subtext
            }
        }
    }

    Mono {
        visible: root.rows.length > root.maxRows
        leftPadding: Theme.inset
        topPadding: 4
        text: "+" + (root.rows.length - root.maxRows) + " more"
        color: Theme.subtext
    }
}
