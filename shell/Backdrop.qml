// still wallpapers, one window per screen, crossfading. Unmapped a moment after a video or shader has taken over
import QtQuick
import Quickshell
import Quickshell.Wayland

Variants {
    id: b
    property string file: "" // "" = nothing to show
    model: Quickshell.screens
    PanelWindow {
        id: w
        required property var modelData
        screen: modelData
        visible: b.file !== "" || leave.running
        color: "black"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "wallpick-still"
        WlrLayershell.layer: ({ bottom: WlrLayer.Bottom })[Quickshell.env("WALLPICK_LAYER")] ?? WlrLayer.Background
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {} // clicks go through

        readonly property string url: "file://" + b.file.split("/").map(encodeURIComponent).join("/")
        property bool second: false // which of the two images is in front
        function show() {
            if (b.file === "") { leave.restart(); return; }
            if (is(second ? two : one)) return; // in front already
            const im = second ? one : two;
            if (is(im)) flip(im); else im.source = w.url;
        }
        // both images load again when the window comes back → only the wanted one may step in front
        function flip(im) { if (im.status === Image.Ready && is(im)) second = im === two; }
        function is(im) { return b.file !== "" && im.source.toString() === url; }
        Timer { id: leave; interval: 3000 }
        onUrlChanged: show()
        Component.onCompleted: show()
        component Pic: Image {
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(w.width * w.devicePixelRatio, 0)
            asynchronous: true
            Behavior on opacity { NumberAnimation { duration: 700; easing.type: Easing.InOutQuad } }
            onStatusChanged: w.flip(this)
        }
        Pic { id: one; opacity: 1 }
        Pic { id: two; opacity: w.second ? 1 : 0 }
    }
}
