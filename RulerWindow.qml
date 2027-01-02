import QtQuick
import Quickshell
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

    Variants {
        model: Quickshell.screens.filter(s => s !== root.screen)

        PanelWindow {
            required property var modelData

            screen: modelData
            color: "transparent"
            exclusiveZone: -1
            WlrLayershell.layer: WlrLayer.Overlay
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onClicked: root.close()
            }
        }
    }

    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (!root.screen || !Quickshell.screens.includes(root.screen)) root.close();
        }
    }

    Component.onDestruction: if (plugin && plugin.main) plugin.main.discard()
}
