// one strip, one choice; the chosen one is a lighter tile
import QtQuick

Rectangle {
    id: s
    property var options: []   // [[value, label], …]
    property var counts: []
    property string value: ""  // set to something not listed: nothing is chosen
    signal picked(string v)
    width: row.width + 4; height: Theme.px(28)
    radius: Math.max(2, Theme.radius - 1)
    color: Theme.ink(0.05)
    Row {
        id: row
        x: 2; y: 2
        Repeater {
            model: s.options
            Rectangle {
                id: one
                required property var modelData
                required property int index
                readonly property bool chosen: modelData[0] === s.value
                width: words.width + Theme.px(20); height: s.height - 4
                radius: s.radius - 2
                color: Theme.ink(chosen ? 0.16 : ma.containsMouse ? 0.05 : 0)
                Behavior on color { ColorAnimation { duration: 120 } }
                Row {
                    id: words
                    anchors.centerIn: parent
                    spacing: Theme.px(6)
                    Label { id: name; text: one.modelData[1]; soft: !one.chosen; font.weight: one.chosen ? Font.Medium : Font.Normal }
                    Label { visible: text !== ""; text: s.counts[one.index] ?? ""; soft: true; font.pixelSize: Theme.px(12); anchors.baseline: name.baseline }
                }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: s.picked(one.modelData[0]) }
            }
        }
    }
}
