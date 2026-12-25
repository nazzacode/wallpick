// translucent surface, a light line along the top
import QtQuick

Rectangle {
    property real tint: 0.82 // high: text sits on it and the compositor may not blur
    radius: Theme.radius
    color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, tint)
    Rectangle {
        x: parent.radius * 0.7; width: parent.width - 2 * x; height: 1
        color: Qt.rgba(1, 1, 1, 0.16)
    }
}
