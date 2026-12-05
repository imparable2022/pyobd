import QtQuick
import QtQuick.Controls

ItemDelegate {
    property string accessibleName: ""
    property string accessibleDescription: ""

    Accessible.role: Accessible.ListItem
    Accessible.name: accessibleName
    Accessible.description: accessibleDescription
    Accessible.focusable: true
    Accessible.focused: activeFocus
}
