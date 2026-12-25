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

        property bool second: false // which of the two images is in front
        function show() {
            if (b.file === "") { leave.restart(); return; }
            const im = second ? one : two, url = "file://" + b.file.split("/").map(encodeURIComponent).join("/");
            if (im.source.toString() === url) flip(im); else im.source = url;
        }
        function flip(im) { if (im.status === Image.Ready && b.file !== "") second = im === two; }
        Timer { id: leave; interval: 3000 }
        Connections { target: b; function onFileChanged() { w.show(); } }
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
