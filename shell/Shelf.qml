// one flat row of cards; the centre one is larger and plays. A PathView, so the row has no ends.
// Cheap per frame: thumbs are 960×600 jpgs (= card aspect, no sourceSize or crop), sprite strips preload one card ahead.
import QtQuick
import Quickshell.Widgets

PathView {
    id: v
    property string cur: ""
    property bool picking: false // picked: centre card swells while the shelf fades
    signal chosen(var w)

    readonly property real cardH: height
    readonly property real cardW: cardH * 1.6
    readonly property real side: 0.68 // size of the cards beside it
    readonly property real gap: Theme.px(14)
    readonly property real step: cardW * side + gap // side card to side card
    readonly property real first: cardW * (1 + side) / 2 + gap // centre to its neighbour
    readonly property int slots: Math.max(3, pathItemCount)

    function focusOn(path) {
        const i = model.findIndex(w => w.path === path);
        positionViewAtIndex(Math.max(0, i), PathView.Center);
    }

    pathItemCount: Math.min(count, 2 * Math.ceil((width / 2 - first) / step) + 3)
    preferredHighlightBegin: 0.5
    preferredHighlightEnd: 0.5
    highlightRangeMode: PathView.StrictlyEnforceRange
    highlightMoveDuration: 260
    snapMode: PathView.SnapToItem
    movementDirection: PathView.Shortest

    // left run · in to the centre · out · right run: a card moves one slot per step, growing on the way in
    path: Path {
        startX: v.width / 2 - v.first - (v.slots / 2 - 1) * v.step; startY: v.height / 2
        PathAttribute { name: "sc"; value: v.side }
        PathLine { x: v.width / 2 - v.first; y: v.height / 2 }
        PathPercent { value: 0.5 - 1 / v.slots }
        PathAttribute { name: "sc"; value: v.side }
        PathLine { x: v.width / 2; y: v.height / 2 }
        PathPercent { value: 0.5 }
        PathAttribute { name: "sc"; value: 1 }
        PathLine { x: v.width / 2 + v.first; y: v.height / 2 }
        PathPercent { value: 0.5 + 1 / v.slots }
        PathAttribute { name: "sc"; value: v.side }
        PathLine { x: v.width / 2 + v.first + (v.slots / 2 - 1) * v.step; y: v.height / 2 }
        PathPercent { value: 1 }
        PathAttribute { name: "sc"; value: v.side }
    }

    WheelHandler { // wheel / touchpad: one card per notch
        property real acc: 0
        onWheel: e => {
            acc += e.angleDelta.y !== 0 ? e.angleDelta.y : -e.angleDelta.x;
            while (acc >= 120) { v.decrementCurrentIndex(); acc -= 120; }
            while (acc <= -120) { v.incrementCurrentIndex(); acc += 120; }
        }
    }

    delegate: Item {
        id: d
        required property var modelData
        required property int index
        readonly property bool centre: PathView.isCurrentItem
        readonly property bool near: Math.abs(index - v.currentIndex) <= 1 || Math.abs(index - v.currentIndex) === v.count - 1
        width: v.cardW; height: v.cardH
        scale: (PathView.sc ?? 1) * (v.picking && centre ? 1.12 : 1)
        Behavior on scale { enabled: v.picking; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

        ClippingRectangle {
            id: face
            anchors.fill: parent
            radius: Theme.radius / d.scale
            color: Qt.rgba(0, 0, 0, 0.25)
            Image {
                id: img
                anchors.fill: parent
                source: d.modelData.thumb ? "file://" + d.modelData.thumb : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                smooth: true
                opacity: status === Image.Ready ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 180 } }
            }
            // live preview: centre video card plays its baked strip (wallpick thumbs: 40 frames, 8×5 grid of 480×270)
            // after a short dwell, so flicking past cards doesn't start each one. Interpolated frames = smooth at 10 fps.
            AnimatedSprite {
                id: preview
                readonly property bool on: d.centre && d.modelData.strip !== "" && dwell.done
                anchors.fill: parent
                visible: on
                running: on
                source: on ? "file://" + d.modelData.strip : ""
                frameWidth: 480; frameHeight: 270; frameCount: 40; frameRate: 10
                interpolate: true
                opacity: on ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 250 } }
            }
            Image { // preload: same url → AnimatedSprite's (sync) load hits the pixmap cache, no hitch on arrival
                visible: false
                asynchronous: true
                source: d.near && d.modelData.strip !== "" ? "file://" + d.modelData.strip : ""
            }
            Timer {
                id: dwell
                property bool done: false
                interval: 400
                running: d.centre
                onRunningChanged: if (!running) done = false
                onTriggered: done = true
            }
        }
        Rectangle { // rim
            anchors.fill: parent
            radius: face.radius
            color: "transparent"
            border.width: d.centre ? 2 : 1
            border.color: Qt.rgba(1, 1, 1, d.centre ? 0.8 : 0.14)
        }
        Badge { // live / current marks, top-left
            x: Theme.px(8); y: Theme.px(8)
            scale: 1 / d.scale; transformOrigin: Item.TopLeft // same size on every card
            visible: d.modelData.kind !== "still" || d.modelData.path === v.cur
            live: d.modelData.kind !== "still"
            current: d.modelData.path === v.cur
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: d.centre ? v.chosen(d.modelData) : v.currentIndex = d.index
        }
    }
}
