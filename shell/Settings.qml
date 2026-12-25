// what the wallpaper does: speed (of the one on screen) · hold still · pause on battery · pause when covered
import QtQuick

Row {
    id: s
    property bool moves: true // the wallpaper on screen is a video or shader
    property string speed: "1"
    property bool frozen: false
    property bool battery: true
    property bool covered: true
    signal rate(string v)
    signal flip(string key)
    readonly property var rates: [["0.25", "¼×"], ["0.5", "½×"], ["1", "1×"], ["1.5", "1½×"], ["2", "2×"]]
    spacing: 14
    component Line: Rectangle { width: 1; height: 20; anchors.verticalCenter: parent?.verticalCenter; color: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.15) }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        opacity: s.moves ? 1 : 0.4
        enabled: s.moves
        spacing: 4
        Text { anchors.verticalCenter: parent.verticalCenter; leftPadding: 12; text: "Speed"; font { family: Theme.ui; pixelSize: 14 } color: Theme.fg2 }
        Segmented {
            color: "transparent"; border.width: 0
            options: s.rates
            value: s.speed
            onPicked: v => s.rate(v)
        }
    }
    Line {}
    Toggle { anchors.verticalCenter: parent.verticalCenter; label: "Freeze"; checked: s.frozen; onToggled: s.flip("frozen") }
    Line {}
    Text { anchors.verticalCenter: parent.verticalCenter; text: "Pause"; font { family: Theme.ui; pixelSize: 14 } color: Theme.dim }
    Toggle { anchors.verticalCenter: parent.verticalCenter; label: "on battery"; checked: s.battery; onToggled: s.flip("battery") }
    Toggle { anchors.verticalCenter: parent.verticalCenter; label: "when covered"; checked: s.covered; onToggled: s.flip("covered"); rightPadding: 12 }
}
