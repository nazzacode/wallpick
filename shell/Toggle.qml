// label + switch; the whole of it is the button
import QtQuick

Item {
    id: t
    property string label: ""
    property bool checked: false
    signal toggled()
    implicitWidth: row.width
    implicitHeight: Theme.px(28)
    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.px(8)
        Label { anchors.verticalCenter: parent.verticalCenter; text: t.label; soft: !t.checked }
        Rectangle {
            id: track
            width: Theme.px(30); height: Theme.px(18)
            radius: Math.min(height / 2, Theme.radius * 0.75)
            color: Theme.ink(t.checked ? 0.88 : ma.containsMouse ? 0.21 : 0.16)
            Behavior on color { ColorAnimation { duration: 120 } }
            Rectangle {
                y: 3; x: t.checked ? parent.width - width - 3 : 3
                height: parent.height - 6; width: height
                radius: Math.max(2, parent.radius - 2.5)
                color: t.checked ? Theme.base : Theme.ink(0.7)
                Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            }
        }
    }
    MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: t.toggled() }
}
