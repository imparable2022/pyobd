import QtQuick
import QtQuick.Controls

ListView {
    property string accessibleName: ""

    activeFocusOnTab: count > 0
    keyNavigationEnabled: true
    Accessible.role: Accessible.List
    Accessible.name: accessibleName

    Keys.onPressed: event => {
        if (count === 0 || (event.key !== Qt.Key_Home && event.key !== Qt.Key_End))
            return
        currentIndex = event.key === Qt.Key_Home ? 0 : count - 1
        event.accepted = true
    }
}
