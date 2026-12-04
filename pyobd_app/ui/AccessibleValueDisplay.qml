import QtQuick

Item {
    property string accessibleName: ""
    property string accessibleDescription: ""
    property int accessibleRole: Accessible.StaticText

    activeFocusOnTab: visible && enabled
    Accessible.role: accessibleRole
    Accessible.name: accessibleName
    Accessible.description: accessibleDescription
    Accessible.focusable: visible && enabled
    Accessible.focused: activeFocus
}
