import QtQuick
import QtQuick.Controls

TextArea {
    property string accessibleName: ""
    property string accessibleDescription: ""
    Accessible.name: accessibleName
    Accessible.description: accessibleDescription
}
