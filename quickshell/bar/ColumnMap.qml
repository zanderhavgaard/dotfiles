import QtQuick
import qs
import qs.services

// A to-scale sketch of the columns on this output's active workspace:
// one bar per column (width ∝ column width), split per stacked window.
// Accent (Theme.accent): the focused window; bright: on screen; dim: scrolled
// out of view.
// Click: overview.
MouseArea {
    id: root

    required property string output
    required property real outputWidth   // logical px
    property real maxWidth: 160          // the map shrinks to fit

    readonly property var workspace: Niri.workspacesOn(output).find(w => w.is_active) ?? null
    readonly property var columns: workspace ? Niri.columnsOf(workspace.id) : []

    // a full-width column is 22px, then everything shrinks to fit maxWidth
    readonly property real full: {
        const units = columns.reduce((sum, c) => sum + c.width / outputWidth, 0);
        const room = maxWidth - 2 * Math.max(0, columns.length - 1);
        return Math.min(22, units > 0 ? room / units : 22);
    }

    implicitWidth: row.width
    implicitHeight: 18
    cursorShape: Qt.PointingHandCursor
    onClicked: Niri.action(["toggle-overview"])

    Row {
        id: row
        spacing: 2

        Repeater {
            model: root.columns

            delegate: Column {
                id: col
                required property var modelData
                readonly property var windows: modelData.windows
                // tall stacks pack tighter
                spacing: windows.length > 3 ? 1 : 2
                // the windows' edges, top to foot: each gets up to 3px, the
                // rest is shared by height. Rounding edges rather than heights
                // keeps the stack exactly root.height tall.
                readonly property var edges: {
                    const n = windows.length;
                    const room = Math.max(0, Math.round(root.height) - spacing * (n - 1));
                    const least = Math.min(3, Math.floor(room / n));
                    const spare = room - n * least;
                    const total = windows.reduce((s, w) => s + w.height, 0);
                    const out = [0];
                    let acc = 0;
                    for (let i = 0; i < n; i++) {
                        acc += windows[i].height;
                        const share = total > 0 ? acc / total : (i + 1) / n;
                        out.push(Math.round((i + 1) * least + spare * share));
                    }
                    return out;
                }

                Repeater {
                    model: col.windows

                    delegate: Rectangle {
                        required property var modelData
                        required property int index
                        width: Math.max(3, Math.round(col.modelData.width / root.outputWidth * root.full))
                        height: col.edges[index + 1] - col.edges[index]
                        radius: Theme.radiusSmall
                        color: modelData.focused ? Theme.accent
                             : modelData.shown ? Theme.fgDark
                             : Theme.gutter
                    }
                }
            }
        }
    }
}
