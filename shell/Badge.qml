// mark on a card: "Live" (it moves) and/or "On screen"
import QtQuick

Rectangle {
    id: b
    property bool live: false
    property bool current: false
    width: t.width + Theme.px(12); height: Theme.px(20)
    radius: Math.max(2, Theme.radius - 3)
    color: Qt.rgba(0, 0, 0, 0.5)
    Label {
        id: t
        anchors.centerIn: parent
        text: [b.live ? "Live" : "", b.current ? "On screen" : ""].filter(s => s).join("  ·  ")
        font { pixelSize: Theme.px(12); weight: Font.Medium }
        color: "white"
    }
}
