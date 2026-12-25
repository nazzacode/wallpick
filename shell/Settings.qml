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
    spacing: Theme.px(18)
    Row {
        opacity: s.moves ? 1 : 0.4
        enabled: s.moves
        spacing: Theme.px(8)
        Label { anchors.verticalCenter: parent.verticalCenter; text: "Speed"; soft: true }
        Segmented { options: s.rates; value: s.speed; onPicked: v => s.rate(v) }
    }
    Toggle { label: "Freeze"; checked: s.frozen; onToggled: s.flip("frozen") }
    Toggle { label: "Pause on battery"; checked: s.battery; onToggled: s.flip("battery") }
    Toggle { label: "Pause when covered"; checked: s.covered; onToggled: s.flip("covered") }
}
