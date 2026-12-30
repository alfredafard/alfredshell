import QtQuick
import QtQuick.Layouts
import "../../"
import "../../functions"

SettingRow {
    id: root

    property bool checked: false
    signal toggled(bool value)

    MaterialSwitch {
        checked: root.checked
        onToggled: root.toggled(!root.checked)
    }
}
