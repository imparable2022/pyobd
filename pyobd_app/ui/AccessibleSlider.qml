import QtQuick
import QtQuick.Controls

Slider {
    property string accessibleName: ""
    property string accessibleDescription: ""
    Accessible.name: accessibleName
    Accessible.description: accessibleDescription
}
