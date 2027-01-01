import QtQuick
import QtQuick.Layouts
import qs.sdk
import qs.reusables

SettingsPage {
    id: root

    readonly property var keys: [
        ["move", "Move", "Size of the area under the pointer"],
        ["drag", "Drag", "Box that snaps to what it surrounds"],
        ["free", "Ctrl while releasing", "Keep the box as drawn"],
        ["copy", "Click, Enter, Space", "Copy the size"],
        ["arrows", "Arrows", "Move the pointer, or resize a held box"],
        ["movebox", "Ctrl + arrows", "Move a held box"],
        ["shift", "Shift", "Step 10 pixels instead of 1"],
        ["release", "Backspace", "Release a held box"],
        ["tab", "Tab, Shift + Tab", "Edge tolerance"],
        ["units", "U", "Layout or screen pixels"],
        ["help", "H", "Show or hide keys on the measuring screen"],
        ["close", "Esc, right click", "Close"]
    ]

    function tr(key, fallback) {
        return root.plugin ? root.plugin.t(key, fallback) : fallback;
    }

    function s(value) {
        return root.plugin ? root.plugin.s(value) : value;
    }

    SettingsRow {
        searchable: false
        title: root.tr("set_tolerance", "Edge tolerance")
        description: root.tr("set_tolerance_desc", "Tight stops at faint edges, loose ignores them")

        PluginDropdown {
            settingKey: "tolerance"
            options: [root.tr("tight", "Tight"), root.tr("normal", "Normal"), root.tr("loose", "Loose")]
            values: ["tight", "normal", "loose"]
            defaultValue: "normal"
        }
    }

    SettingsRow {
        searchable: false
        title: root.tr("set_units", "Units")

        PluginDropdown {
            settingKey: "units"
            options: [root.tr("unit_logical_name", "Layout pixels"), root.tr("unit_physical_name", "Screen pixels")]
            values: ["logical", "physical"]
            defaultValue: "logical"
        }
    }

    SettingsRow {
        searchable: false
        title: root.tr("set_hints", "Show keys on the measuring screen")

        PluginSwitch {
            settingKey: "hints"
            defaultValue: false
        }
    }

    PluginText {
        text: root.tr("keys_title", "Keys")
        font.pixelSize: root.s(13)
        font.bold: true
    }

    PluginCard {
        Layout.fillWidth: true
        implicitHeight: list.implicitHeight + root.s(28)

        ColumnLayout {
            id: list
            anchors.fill: parent
            anchors.margins: root.s(14)
            spacing: root.s(8)

            Repeater {
                model: root.keys

                RowLayout {
                    id: row

                    required property var modelData

                    Layout.fillWidth: true
                    spacing: root.s(12)

                    PluginText {
                        Layout.preferredWidth: root.s(170)
                        Layout.alignment: Qt.AlignTop
                        font.pixelSize: root.s(12)
                        font.bold: true
                        wrapMode: Text.WordWrap
                        text: root.tr("key_" + row.modelData[0], row.modelData[1])
                    }

                    PluginText {
                        Layout.fillWidth: true
                        font.pixelSize: root.s(12)
                        wrapMode: Text.WordWrap
                        text: root.tr("does_" + row.modelData[0], row.modelData[2])
                    }
                }
            }
        }
    }
}
