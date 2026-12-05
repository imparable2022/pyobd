import QtQuick
import QtQuick.Controls

TextField {
    property string accessibleName: ""
    property string accessibleDescription: ""
    Accessible.name: accessibleName.length ? accessibleName : placeholderText
    Accessible.description: accessibleDescription
    activeFocusOnTab: enabled
    Accessible.focusable: enabled
    Accessible.focused: activeFocus
}
