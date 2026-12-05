import QtQuick
import QtQuick.Controls

ComboBox {
    property string accessibleName: ""
    property string accessibleDescription: ""
    Accessible.name: accessibleName
    Accessible.description: accessibleDescription
}
