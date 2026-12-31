import QtQuick
import Quickshell
import qs.sdk

PluginMain {
    id: root

    property var screen: null
    property string frame: ""
    property bool busy: false
    property string pendingScreen: ""
    readonly property string framePath: plugin ? plugin.runDir + "/frame.ppm" : ""

    function targetScreen(wanted) {
        return Quickshell.screens.find(s => s.name === wanted) || plugin.shell.focusedScreen || Quickshell.screens[0];
    }

    function capture(screenName) {
        if (busy || plugin.windows.isOpen("ruler")) return;
        const target = targetScreen(screenName);
        if (!target) return;
        busy = true;
        const started = plugin.exec(["grim", "-t", "ppm", "-o", target.name, framePath], (code, out, err) => {
            busy = false;
            if (code !== 0) {
                plugin.log.error("grim " + code + " " + err.trim());
                plugin.notify(plugin.t("capture_failed", "Could not capture the screen"), err.trim());
                return;
            }
            screen = target;
            frame = framePath;
            plugin.windows.open("ruler");
        });
        if (!started) {
            busy = false;
            plugin.notify(plugin.t("needs_exec", "Allow Screen ruler to run programs in Settings"), "");
        }
    }

    function toggle() {
        screenshotDelay.stop();
        if (plugin.windows.isOpen("ruler")) plugin.windows.close("ruler");
        else capture();
    }

    function measureFromScreenshot(screenName) {
        if (plugin.windows.isOpen("ruler")) plugin.windows.close("ruler");
        pendingScreen = screenName;
        screenshotDelay.restart();
    }

    function discard() {
        frame = "";
        plugin.exec(["rm", "-f", framePath]);
    }

    Timer {
        id: screenshotDelay
        interval: 200
        onTriggered: root.capture(root.pendingScreen)
    }

    Ipc {
        function toggle() {
            root.toggle();
        }

        function measure(item: var) {
            root.measureFromScreenshot(item && item.monitor ? item.monitor : "");
        }
    }
}
