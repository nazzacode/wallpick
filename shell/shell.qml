// wallpick's shell: the picker (overlay layer), the stills (Backdrop.qml), and eyes for bin/wallpick. One instance, resident.
// Data and actions = the script: `list` (tab-separated), `<file>`, `speed`, `freeze` …
// IPC: qs ipc -p <this dir> call wallpick toggle [screen] | open | hide | reread | step <±n> | only <all|video|shader|still>
// The wallpaper is held while the picker is up: the GPU has the shelf to draw.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.UPower

ShellRoot {
    id: root
    readonly property string bin: Quickshell.env("WALLPICK") || "wallpick"
    readonly property var run: a => Quickshell.execDetached([bin, ...a])
    property bool open: false
    property bool picking: false // the beat between choosing and closing
    property var walls: []       // [{ kind, path, thumb, strip, title }]
    property string listed: ""   // last list: unchanged → cards are not rebuilt
    property string cur: ""
    property bool frozen: false
    property bool battery: true
    property bool covered: true
    property string speed: "1"
    property string reason: ""   // why the wallpaper stands still: frozen | battery | covered
    property string filter: "all"
    property string query: ""
    property bool searching: false
    readonly property var filters: [["all", "All"], ["video", "Videos"], ["shader", "Shaders"], ["still", "Stills"]]
    readonly property var shown: walls.filter(w => (filter === "all" || w.kind === filter) && (!query || w.title.toLowerCase().includes(query.toLowerCase())))
    readonly property string curKind: walls.find(w => w.path === cur)?.kind ?? ""
    onOpenChanged: run(["flag", "open", open ? "1" : "0"])

    // ---- what only a Wayland client can see
    readonly property bool hidden: { // every screen has a fullscreen or maximised window on it; one screen: the active window counts
        const full = t => t && (t.fullscreen || t.maximized);
        const a = ToplevelManager.activeToplevel;
        if (Quickshell.screens.length < 2) return !!(a?.activated && full(a));
        const on = ToplevelManager.toplevels.values.filter(full).flatMap(t => t.screens.map(s => s.name));
        return Quickshell.screens.every(s => on.includes(s.name));
    }
    onHiddenChanged: run(["flag", "covered", hidden ? "1" : "0"])
    readonly property bool unplugged: UPower.onBattery
    onUnpluggedChanged: run(["apply"])
    Timer { interval: 60000; running: true; repeat: true; onTriggered: root.run(["apply"]) } // no UPower: noticed within a minute
    readonly property string outputs: Quickshell.screens.map(s => s.name).join(" ")
    property string known: ""
    onOutputsChanged: { measure(); if (known !== "" && outputs !== "" && outputs !== known) replug.restart(); if (outputs !== "") known = outputs; }
    Timer { id: replug; interval: 2000; onTriggered: if (root.curKind !== "still" && root.cur) root.run([root.cur]) } // players miss a new or woken screen
    function measure() { run(["screens", String(Math.round(Quickshell.screens.reduce((n, s) => n + s.width * s.height * s.devicePixelRatio ** 2, 0) / 1000))]); }

    // ---- data
    function title(p) { // "new-york-night.mp4" → "New York Night"
        return p.split("/").pop().replace(/\.[^.]+$/, "").split(/[-_ ]+/).filter(w => w).map(w => w[0].toUpperCase() + w.slice(1)).join(" ");
    }
    function parse(txt) {
        const rows = txt.trim().split("\n").map(l => l.split("\t"));
        const h = rows[0], cards = txt.slice(txt.indexOf("\n"));
        if (h[0] !== "cur") return;
        const moved = h[1] !== root.cur;
        root.cur = h[1]; root.frozen = h[2] === "1"; root.battery = h[3] === "1"; root.covered = h[4] === "1";
        root.speed = h[5] ? String(Number(h[5])) : "1"; root.reason = h[6] ?? "";
        if (cards !== root.listed) {
            root.listed = cards;
            root.walls = rows.slice(1).filter(r => r.length >= 2).map(r => ({ kind: r[0], path: r[1], thumb: r[2] ?? "", strip: r[3] ?? "", title: title(r[1]) }));
            shelf.focusOn(root.cur);
        } else if (moved && !root.open) shelf.focusOn(root.cur);
    }
    Process { id: lister; command: [root.bin, "list"]; stdout: StdioCollector { onStreamFinished: root.parse(text) }
        onExited: if (root.stale) { root.stale = false; Qt.callLater(root.read); } }
    Process { id: thumber; command: [root.bin, "thumbs"]; onExited: root.read() }
    Timer { id: again; interval: 700; repeat: true; running: thumber.running && root.open; onTriggered: root.read() } // cards fill in as thumbs land
    property bool stale: false // asked again while reading: read once more
    function read() { if (lister.running) stale = true; else lister.running = true; }

    // ---- actions
    function show(name) {
        win.screen = Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0];
        root.query = ""; root.searching = false; root.picking = false;
        root.open = true;
        shelf.focusOn(root.cur);
        read(); thumber.running = true;
    }
    function setFilter(f) { root.filter = f; Qt.callLater(() => shelf.focusOn(root.cur)); }
    function cycle(d) { const i = filters.findIndex(f => f[0] === root.filter); setFilter(filters[(i + d + filters.length) % filters.length][0]); }
    function pick(w) {
        if (!w || root.picking) return;
        run([w.path]);
        root.cur = w.path;
        root.picking = true;
        closer.restart();
    }
    function flip(key) { root[key] = !root[key]; run([key === "frozen" ? "freeze" : key, root[key] ? "on" : "off"]); }
    function setSpeed(v) { if (curKind && curKind !== "still" && v !== root.speed) { root.speed = v; run(["speed", v]); } }
    function stepSpeed(d) {
        const r = panel.rates.map(x => x[0]), i = r.reduce((b, v, n) => Math.abs(v - root.speed) < Math.abs(r[b] - root.speed) ? n : b, 0);
        setSpeed(r[Math.max(0, Math.min(r.length - 1, i + d))]);
    }
    function search(k, txt) { // keys while searching; false = not used here
        if (k === Qt.Key_Escape) { root.searching = false; root.query = ""; }
        else if (k === Qt.Key_Backspace) { if (root.query) root.query = root.query.slice(0, -1); else root.searching = false; }
        else if (txt && txt >= " " && k !== Qt.Key_Return && k !== Qt.Key_Enter) root.query += txt;
        else return false;
        Qt.callLater(() => shelf.positionViewAtIndex(0, PathView.Center));
        return true;
    }
    Timer { id: closer; interval: 260; onTriggered: { root.open = false; root.picking = false; } }

    IpcHandler {
        target: "wallpick"
        function ping(): void {}
        function toggle(screen: string): void { if (root.open) root.open = false; else root.show(screen); }
        function open(): void { root.show(""); }
        function hide(): void { root.open = false; }
        function reread(): void { root.read(); }
        function step(n: int): void { for (let i = 0; i < Math.abs(n); i++) n > 0 ? shelf.incrementCurrentIndex() : shelf.decrementCurrentIndex(); }
        function only(f: string): void { root.setFilter(f); }
    }
    Component.onCompleted: { measure(); run(["flag", "covered", hidden ? "1" : "0"]); run(["flag", "open", "0"]); read(); }

    Backdrop { file: /\.(png|jpe?g|webp)$/i.test(root.cur) ? root.cur : "" }

    PanelWindow {
        id: win
        visible: root.open || stage.opacity > 0
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "wallpick"
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        MouseArea { anchors.fill: parent; onClicked: root.open = false }
        Repeater { // thumbs stay decoded: opening again is instant
            model: root.walls
            Image { required property var modelData; visible: false; asynchronous: true; source: modelData.thumb ? "file://" + modelData.thumb : "" }
        }
        Item {
            anchors.fill: parent
            focus: root.open
            Keys.onPressed: ev => {
                const k = ev.key;
                ev.accepted = true;
                if (root.searching && root.search(k, ev.text)) return;
                if (k === Qt.Key_Slash) root.searching = true;
                else if (k === Qt.Key_Escape || k === Qt.Key_Q) root.open = false;
                else if (k === Qt.Key_Left || k === Qt.Key_H) shelf.decrementCurrentIndex();
                else if (k === Qt.Key_Right || k === Qt.Key_L) shelf.incrementCurrentIndex();
                else if (k === Qt.Key_Home) shelf.currentIndex = 0;
                else if (k === Qt.Key_End) shelf.currentIndex = shelf.count - 1;
                else if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) root.pick(root.shown[shelf.currentIndex]);
                else if (k === Qt.Key_Tab) root.cycle(1);
                else if (k === Qt.Key_Backtab) root.cycle(-1);
                else if (k >= Qt.Key_1 && k <= Qt.Key_4) root.setFilter(root.filters[k - Qt.Key_1][0]);
                else if (k === Qt.Key_F) root.flip("frozen");
                else if (k === Qt.Key_B) root.flip("battery");
                else if (k === Qt.Key_C) root.flip("covered");
                else if (k === Qt.Key_Minus) root.stepSpeed(-1);
                else if (k === Qt.Key_Equal || k === Qt.Key_Plus) root.stepSpeed(1);
            }
        }

        Item {
            id: stage
            anchors.fill: parent
            opacity: root.open && !root.picking ? 1 : 0
            scale: root.open ? 1 : 0.97
            Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

            Shelf {
                id: shelf
                width: parent.width
                height: Math.round(Math.min(parent.height * 0.32, parent.width * 0.24))
                y: Math.round((parent.height - height - Theme.px(18) - card.height) / 2)
                model: root.shown
                cur: root.cur
                picking: root.picking
                onChosen: w => root.pick(w)
            }
            Glass { // everything else in one card: what is shown and its name, then how it plays
                id: card
                readonly property var w: root.shown[shelf.currentIndex]
                readonly property int pad: Theme.px(10)
                anchors.horizontalCenter: parent.horizontalCenter
                y: shelf.y + shelf.height + Theme.px(18)
                width: panel.width + 2 * pad
                height: rows.height + 2 * pad
                MouseArea { anchors.fill: parent }
                Column {
                    id: rows
                    x: card.pad; y: card.pad
                    spacing: card.pad
                    Item {
                        width: panel.width; height: kinds.height
                        Segmented {
                            id: kinds
                            options: root.filters
                            value: root.filter
                            counts: root.filters.map(f => f[0] === "all" ? root.walls.length : root.walls.filter(w => w.kind === f[0]).length)
                            onPicked: v => root.setFilter(v)
                        }
                        Row { // the centre card, or the search
                            anchors { right: parent.right; rightMargin: Theme.px(4); verticalCenter: parent.verticalCenter }
                            spacing: Theme.px(8)
                            Label {
                                id: label
                                text: root.searching ? "/ " + root.query + "▏" + (root.shown.length ? "" : "  nothing found")
                                    : card.w?.title ?? (root.walls.length ? "None of this kind yet" : "Nothing in ~/Pictures/Wallpapers yet")
                                font.weight: Font.Medium
                            }
                            Label {
                                anchors.baseline: label.baseline
                                visible: !root.searching && text !== ""
                                soft: true
                                text: !card.w ? "" : card.w.path !== root.cur ? ({ video: "video", shader: "shader", still: "still" })[card.w.kind]
                                    : "on screen" + (card.w.kind === "still" ? "" : ({ frozen: ", frozen", battery: ", paused on battery", covered: ", paused while covered" })[root.reason] ?? "")
                            }
                        }
                    }
                    Rectangle { width: panel.width; height: 1; color: Theme.ink(0.08) }
                    Settings {
                        id: panel
                        moves: root.curKind !== "" && root.curKind !== "still"
                        speed: root.speed; frozen: root.frozen; battery: root.battery; covered: root.covered
                        onRate: v => root.setSpeed(v)
                        onFlip: key => root.flip(key)
                    }
                }
            }
        }
    }
}
