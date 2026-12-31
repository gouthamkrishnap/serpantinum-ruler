import QtQuick
import Quickshell.Wayland
import qs.sdk

PluginWindow {
    id: root

    screen: plugin.main.screen
    layer: "overlay"
    exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    RulerView {
        anchors.fill: parent
        plugin: root.plugin
        frame: root.plugin.main.frame
        onExited: root.close()
    }

    Component.onDestruction: if (plugin && plugin.main) plugin.main.discard()
}
