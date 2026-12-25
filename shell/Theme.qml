pragma Singleton
// colours: ~/.config/wallpick/theme.json { "accent": "#…", "base", "fg", "fg2", "dim", "ui": font } → DankMaterialShell's
// theme if installed → defaults. Files are followed live.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var own: ({})
    property var c: ({})
    readonly property color accent: own.accent ?? c.primary ?? "#42a5f5"
    readonly property color base: own.base ?? c.surface_container ?? "#12151c"
    readonly property color fg: own.fg ?? c.on_surface ?? "#eceef4"
    readonly property color fg2: own.fg2 ?? c.on_surface_variant ?? "#c2c7d2"
    readonly property color dim: own.dim ?? c.outline ?? "#8c93a3"
    readonly property string ui: own.ui ?? "Inter"

    function parse(text, use) { try { use(JSON.parse(text)); } catch (e) { console.warn("wallpick: bad theme file", e); } }
    FileView {
        path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/wallpick/theme.json"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: root.parse(text(), j => root.own = j)
    }
    FileView {
        path: Quickshell.env("HOME") + "/.cache/DankMaterialShell/dms-colors.json"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: root.parse(text(), j => root.c = j.colors[j.mode] ?? j.colors.dark)
    }
}
