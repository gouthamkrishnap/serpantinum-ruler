import QtQuick
import Quickshell.Io
import qs.sdk
import "RulerSnap.js" as Snap

Item {
    id: ruler

    property var plugin: null
    property string frame: ""

    signal exited()

    focus: true

    function tr(key, fallback) {
        return ruler.plugin.t(key, fallback);
    }

    function s(value) {
        return ruler.plugin.s(value);
    }

    Image {
        anchors.fill: parent
        source: ruler.frame !== "" ? ("file://" + ruler.frame) : ""
        asynchronous: false
        cache: false
        fillMode: Image.PreserveAspectCrop
    }

    property var bytes: null
    property var header: null
    property string error: ""

    FileView {
        id: frameFile
        onLoaded: ruler.accept(frameFile.data())
        onLoadFailed: ruler.error = ruler.tr("read_failed", "Could not read the screen frame")
    }

    function accept(buffer) {
        let view = new Uint8Array(buffer);
        let parsed = Snap.parsePpm(view);
        frameFile.path = "";
        if (parsed === null) {
            ruler.error = ruler.tr("read_failed", "Could not read the screen frame");
            return;
        }
        ruler.bytes = view;
        ruler.header = parsed;
        ruler.measureHover();
    }

    Component.onCompleted: {
        ruler.forceActiveFocus();
        if (ruler.frame !== "") frameFile.path = ruler.frame;
        else ruler.error = ruler.tr("read_failed", "Could not read the screen frame");
    }

    property real pointerX: width / 2
    property real pointerY: height / 2
    readonly property var toleranceKeys: ["tight", "normal", "loose"]
    readonly property var toleranceNames: ["Tight", "Normal", "Loose"]
    property int toleranceIndex: Math.max(0, toleranceKeys.indexOf(plugin ? plugin.setting("tolerance", "normal") : "normal"))
    property bool physicalUnits: plugin ? plugin.setting("units", "logical") === "physical" : false
    property bool showHints: plugin ? plugin.setting("hints", false) : false
    property var region: null
    readonly property var mapping: ruler.header ? Snap.toPixel(0, 0, ruler.width, ruler.height, ruler.header.w, ruler.header.h) : null
    property var box: null
    property bool outline: false

    function fx(px) {
        return px * ruler.mapping.scale - ruler.mapping.offX;
    }

    function fy(py) {
        return py * ruler.mapping.scale - ruler.mapping.offY;
    }

    function label(pixels) {
        return Snap.formatLength(ruler.physicalUnits ? pixels : pixels * ruler.mapping.scale);
    }

    function measureHover() {
        if (ruler.bytes === null || ruler.width <= 0 || ruler.height <= 0) return;
        let h = ruler.header;
        let p = Snap.toPixel(ruler.pointerX, ruler.pointerY, ruler.width, ruler.height, h.w, h.h);
        let m = Snap.measureAt(ruler.bytes, h.off, h.w, h.h, p.x, p.y, Snap.TOLERANCES[ruler.toleranceIndex]);
        ruler.region = m;
        ruler.show(m, false);
    }

    function resized() {
        if (ruler.held === null && !ruler.dragging) ruler.measureHover();
    }

    onWidthChanged: ruler.resized()
    onHeightChanged: ruler.resized()

    property bool dragging: false
    property real dragX0: 0
    property real dragY0: 0
    property var held: null
    property var rough: null
    readonly property real stroke: Math.max(1, Math.round(s(1)))

    function toFrame(lx, ly) {
        let h = ruler.header;
        return Snap.toPixel(lx, ly, ruler.width, ruler.height, h.w, h.h);
    }

    function roughFromPointer() {
        let h = ruler.header;
        let a = ruler.toFrame(ruler.dragX0, ruler.dragY0);
        let b = ruler.toFrame(ruler.pointerX, ruler.pointerY);
        return {
            x0: Math.min(a.x, b.x),
            y0: Math.min(a.y, b.y),
            x1: Math.min(h.w, Math.max(a.x, b.x) + 1),
            y1: Math.min(h.h, Math.max(a.y, b.y) + 1),
            free: false
        };
    }

    function snap(r) {
        let h = ruler.header;
        if (!r.free) {
            let t = Snap.trim(ruler.bytes, h.off, h.w, h.h, r.x0, r.y0, r.x1, r.y1, Snap.TOLERANCES[ruler.toleranceIndex], 80);
            if (t !== null) return t;
        }
        return { l: r.x0, t: r.y0, r: r.x1, b: r.y1 };
    }

    function hold() {
        ruler.held = ruler.snap(ruler.rough);
        ruler.show(ruler.held, true);
    }

    function show(box, outline) {
        ruler.outline = outline;
        ruler.box = box;
    }

    readonly property var drawn: {
        if (ruler.box === null || ruler.mapping === null) return null;
        let x0 = ruler.fx(ruler.box.l);
        let x1 = ruler.fx(ruler.box.r);
        let y0 = ruler.fy(ruler.box.t);
        let y1 = ruler.fy(ruler.box.b);
        return {
            x0: x0,
            y0: y0,
            w: x1 - x0,
            h: y1 - y0,
            cx: ruler.outline ? (x0 + x1) / 2 : ruler.pointerX,
            cy: ruler.outline ? (y0 + y1) / 2 : ruler.pointerY
        };
    }
    readonly property string sizeText: ruler.box === null || ruler.mapping === null ? "" : ruler.label(ruler.box.r - ruler.box.l) + " × " + ruler.label(ruler.box.b - ruler.box.t)

    readonly property color halo: Qt.rgba(0, 0, 0, 0.55)

    component Mark: Rectangle {
        visible: !ruler.outline
        color: ruler.plugin.theme.mauve

        Rectangle {
            z: -1
            anchors.fill: parent
            anchors.margins: -ruler.stroke
            color: ruler.halo
        }
    }

    component Tag: Rectangle {
        property alias text: tagText.text

        width: tagText.implicitWidth + ruler.s(16)
        height: ruler.s(24)
        radius: height / 2
        color: ruler.plugin.theme.mauve

        PluginText {
            id: tagText
            anchors.centerIn: parent
            font.pixelSize: ruler.s(12)
            font.bold: true
            color: ruler.plugin.theme.crust
        }
    }

    Item {
        anchors.fill: parent
        visible: ruler.drawn !== null

        readonly property var d: ruler.drawn || { x0: 0, y0: 0, w: 0, h: 0, cx: 0, cy: 0 }
        readonly property real cap: ruler.s(8)

        Rectangle {
            visible: ruler.outline
            x: parent.d.x0 - ruler.stroke
            y: parent.d.y0 - ruler.stroke
            width: parent.d.w + 2 * ruler.stroke
            height: parent.d.h + 2 * ruler.stroke
            color: "transparent"
            border.width: ruler.stroke
            border.color: ruler.halo
        }

        Rectangle {
            visible: ruler.outline
            x: parent.d.x0
            y: parent.d.y0
            width: parent.d.w
            height: parent.d.h
            color: Qt.alpha(ruler.plugin.theme.mauve, 0.09)
            border.width: ruler.stroke
            border.color: ruler.plugin.theme.mauve
        }

        Mark { x: parent.d.x0; y: parent.d.cy; width: parent.d.w; height: ruler.stroke }
        Mark { x: parent.d.cx; y: parent.d.y0; width: ruler.stroke; height: parent.d.h }
        Mark { x: parent.d.x0; y: parent.d.cy - parent.cap / 2; width: ruler.stroke; height: parent.cap }
        Mark { x: parent.d.x0 + parent.d.w - ruler.stroke; y: parent.d.cy - parent.cap / 2; width: ruler.stroke; height: parent.cap }
        Mark { x: parent.d.cx - parent.cap / 2; y: parent.d.y0; width: parent.cap; height: ruler.stroke }
        Mark { x: parent.d.cx - parent.cap / 2; y: parent.d.y0 + parent.d.h - ruler.stroke; width: parent.cap; height: ruler.stroke }

        Tag {
            readonly property real gap: ruler.s(8)
            readonly property real hoverX: parent.d.cx + ruler.s(10) + width > ruler.width ? parent.d.cx - ruler.s(10) - width : parent.d.cx + ruler.s(10)
            readonly property real hoverY: parent.d.cy + ruler.s(10) + height > ruler.height ? parent.d.cy - ruler.s(10) - height : parent.d.cy + ruler.s(10)
            readonly property real below: parent.d.y0 + parent.d.h + gap
            readonly property real above: parent.d.y0 - gap - height
            readonly property real boxY: below + height <= ruler.height ? below : above >= 0 ? above : parent.d.y0 + parent.d.h - gap - height

            text: ruler.sizeText
            x: Math.max(0, Math.min(ruler.width - width, ruler.outline ? parent.d.x0 + parent.d.w - width : hoverX))
            y: Math.max(0, ruler.outline ? boxY : hoverY)
        }
    }

    MouseArea {
        id: pointerArea
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.CrossCursor

        onPressed: (mouse) => {
            if (mouse.button !== Qt.LeftButton) return;
            ruler.dragX0 = mouse.x;
            ruler.dragY0 = mouse.y;
        }

        onPositionChanged: (mouse) => {
            ruler.pointerX = mouse.x;
            ruler.pointerY = mouse.y;
            if (ruler.bytes === null) return;
            let down = (pointerArea.pressedButtons & Qt.LeftButton) !== 0;
            let moved = Math.abs(mouse.x - ruler.dragX0) + Math.abs(mouse.y - ruler.dragY0) > 3;
            if (down && (ruler.dragging || moved)) {
                ruler.dragging = true;
                ruler.held = null;
                ruler.rough = null;
                let r = ruler.roughFromPointer();
                ruler.show({ l: r.x0, t: r.y0, r: r.x1, b: r.y1 }, true);
            } else if (!down && ruler.held === null) {
                ruler.measureHover();
            }
        }

        onCanceled: {
            ruler.dragging = false;
            ruler.resized();
        }

        onReleased: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                ruler.exited();
                return;
            }
            if (mouse.button !== Qt.LeftButton || ruler.bytes === null) return;
            if (ruler.dragging) {
                ruler.dragging = false;
                let r = ruler.roughFromPointer();
                r.free = (mouse.modifiers & Qt.ControlModifier) !== 0;
                ruler.rough = r;
                ruler.hold();
            } else {
                ruler.copyCurrent(true);
            }
        }
    }

    property string flash: ""

    Timer {
        id: flashTimer
        interval: 1200
        onTriggered: ruler.flash = ""
    }

    function pointerInside(box) {
        let p = ruler.toFrame(ruler.pointerX, ruler.pointerY);
        return p.x >= box.l && p.x < box.r && p.y >= box.t && p.y < box.b;
    }

    function copyCurrent(clicked) {
        if (ruler.bytes === null) return;
        if (clicked && ruler.held !== null && !ruler.pointerInside(ruler.held)) {
            ruler.held = null;
            ruler.rough = null;
            ruler.measureHover();
        }
        let box = ruler.held !== null ? ruler.held : ruler.region;
        if (box === null) return;
        let text = ruler.label(box.r - box.l) + "x" + ruler.label(box.b - box.t);
        if (ruler.plugin.clipboard === null) {
            ruler.flash = ruler.tr("needs_clipboard", "Allow Screen ruler to copy text in Settings");
        } else {
            ruler.plugin.clipboard.copy(text);
            ruler.flash = ruler.tr("copied", "Copied") + " " + text;
        }
        flashTimer.restart();
    }

    function statusText() {
        if (ruler.error !== "") return ruler.error;
        if (ruler.flash !== "") return ruler.flash;
        let unit = ruler.physicalUnits ? ruler.tr("unit_physical", "screen px") : ruler.tr("unit_logical", "px");
        let status = ruler.tr(ruler.toleranceKeys[ruler.toleranceIndex], ruler.toleranceNames[ruler.toleranceIndex]) + " · " + unit;
        return ruler.showHints ? status : status + " · " + ruler.tr("hints_show", "H for keys");
    }

    function hintText() {
        if (ruler.dragging) return ruler.tr("hints_drag", "Hold Ctrl while releasing to keep the box as drawn");
        if (ruler.held !== null) return ruler.tr("hints_held", "Enter copy · Arrows resize · Ctrl + arrows move · Shift ×10 · Backspace release · H hide");
        return ruler.tr("hints_hover", "Click copy · Drag to snap · Arrows nudge, Shift ×10 · Tab tolerance · U units · Esc close · H hide");
    }

    function toggleHints() {
        ruler.showHints = !ruler.showHints;
        ruler.plugin.setSetting("hints", ruler.showHints);
    }

    Tag {
        id: statusTag
        anchors.horizontalCenter: parent.horizontalCenter
        readonly property real stackHeight: hintTag.visible ? height + ruler.s(6) + hintTag.height : height
        readonly property bool dodge:
            ruler.pointerY < stackHeight + ruler.s(72)
            && Math.abs(ruler.pointerX - ruler.width / 2) < Math.max(width, hintTag.visible ? hintTag.width : 0) / 2 + ruler.s(72)
        y: dodge ? ruler.height - height - ruler.s(24) : ruler.s(24)
        text: ruler.statusText()
    }

    Rectangle {
        id: hintTag
        visible: ruler.showHints && ruler.error === ""
        anchors.horizontalCenter: parent.horizontalCenter
        y: statusTag.dodge ? statusTag.y - height - ruler.s(6) : statusTag.y + statusTag.height + ruler.s(6)
        width: hintLabel.implicitWidth + ruler.s(20)
        height: ruler.s(24)
        radius: height / 2
        color: Qt.alpha(ruler.plugin.theme.crust, 0.88)

        PluginText {
            id: hintLabel
            anchors.centerIn: parent
            font.pixelSize: ruler.s(12)
            color: ruler.plugin.theme.mauve
            text: ruler.hintText()
        }
    }

    function cycleTolerance(step) {
        ruler.toleranceIndex = (ruler.toleranceIndex + step + 3) % 3;
        ruler.plugin.setSetting("tolerance", ruler.toleranceKeys[ruler.toleranceIndex]);
        if (ruler.held !== null) {
            if (ruler.rough !== null) ruler.hold();
        } else {
            ruler.measureHover();
        }
    }

    function toggleUnits() {
        ruler.physicalUnits = !ruler.physicalUnits;
        ruler.plugin.setSetting("units", ruler.physicalUnits ? "physical" : "logical");
        if (ruler.held !== null) {
            ruler.show(ruler.held, true);
        } else {
            ruler.measureHover();
        }
    }

    function nudge(dx, dy, moveBox) {
        if (ruler.mapping === null || ruler.dragging) return;
        if (ruler.held !== null) {
            let h = ruler.header;
            let b = ruler.held;
            if (moveBox) {
                let w = b.r - b.l;
                let bh = b.b - b.t;
                let l = Math.max(0, Math.min(h.w - w, b.l + dx));
                let t = Math.max(0, Math.min(h.h - bh, b.t + dy));
                ruler.held = { l: l, t: t, r: l + w, b: t + bh };
            } else {
                let r = Math.max(b.l + 1, Math.min(h.w, b.r + dx));
                let bot = Math.max(b.t + 1, Math.min(h.h, b.b + dy));
                ruler.held = { l: b.l, t: b.t, r: r, b: bot };
            }
            ruler.rough = null;
            ruler.show(ruler.held, true);
            return;
        }
        let step = ruler.mapping.scale;
        ruler.pointerX = Math.max(0, Math.min(ruler.width - 0.01, ruler.pointerX + dx * step));
        ruler.pointerY = Math.max(0, Math.min(ruler.height - 0.01, ruler.pointerY + dy * step));
        ruler.measureHover();
    }

    function releaseHeld() {
        if (ruler.held === null) return;
        ruler.held = null;
        ruler.rough = null;
        ruler.measureHover();
    }

    Keys.onPressed: (event) => {
        let step = (event.modifiers & Qt.ShiftModifier) !== 0 ? 10 : 1;
        let moveBox = (event.modifiers & Qt.ControlModifier) !== 0;
        if (event.key === Qt.Key_Escape) ruler.exited();
        else if (event.key === Qt.Key_Backspace) ruler.releaseHeld();
        else if (event.key === Qt.Key_Tab) ruler.cycleTolerance(1);
        else if (event.key === Qt.Key_Backtab) ruler.cycleTolerance(-1);
        else if (event.key === Qt.Key_U) ruler.toggleUnits();
        else if (event.key === Qt.Key_H) ruler.toggleHints();
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) ruler.copyCurrent();
        else if (event.key === Qt.Key_Left) ruler.nudge(-step, 0, moveBox);
        else if (event.key === Qt.Key_Right) ruler.nudge(step, 0, moveBox);
        else if (event.key === Qt.Key_Up) ruler.nudge(0, -step, moveBox);
        else if (event.key === Qt.Key_Down) ruler.nudge(0, step, moveBox);
        else return;
        event.accepted = true;
    }
}
