import QtQuick
import QtQuick.Effects

// A floating surface: square, bg_d in a 1px hairline frame (like the rack
// bar's panels), on a soft shadow. Its window needs Theme.shadowPad of
// transparent room around it for the shadow. Recolour the border to flag one
// (critical notifications are red).
Rectangle {
    property bool shadow: true

    color: Theme.bgDark
    radius: Theme.radius
    border.width: 1
    border.color: Theme.bgHighlight

    RectangularShadow {
        z: -1
        visible: parent.shadow
        anchors.fill: parent
        radius: parent.radius
        offset.y: 6
        blur: 22
        color: Qt.rgba(0, 0, 0, 0.5)
    }
}
