import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root
    spacing: 12

    function spokenUnit(unit) {
        const names = {"%": qsTr("percent"), "C": qsTr("degrees Celsius"), "F": qsTr("degrees Fahrenheit"),
                       "rpm": qsTr("revolutions per minute"), "km/h": qsTr("kilometers per hour"),
                       "mph": qsTr("miles per hour")}
        return names[unit] || (unit || "").replace(/_/g, " ")
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.margins: 18
        Button { text: qsTr("Load freeze frame"); highlighted: true; enabled: appModel.connected; onClicked: appModel.refresh_freeze_frame() }
        Item { Layout.fillWidth: true }
        Label { text: qsTr("%n measurement(s)", "", appModel.freezeFrameResults.length); color: "#64748b" }
    }
    ListView {
        id: freezeList
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 0
        Layout.margins: 18
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AlwaysOn }
        model: appModel.freezeFrameResults
        objectName: "freezeFrameList"
        activeFocusOnTab: true
        keyNavigationEnabled: true
        Accessible.role: Accessible.List
        Accessible.name: count ? qsTr("Freeze frame values") : qsTr("Freeze frame values, no results")
        Accessible.focusable: true
        Keys.onPressed: event => {
            if (count === 0 || (event.key !== Qt.Key_Home && event.key !== Qt.Key_End))
                return
            currentIndex = event.key === Qt.Key_Home ? 0 : count - 1
            event.accepted = true
        }

        delegate: Rectangle {
            required property int index
            required property var modelData
            readonly property string displayValue: modelData.unit
                ? modelData.value + " " + modelData.unit.replace(/_/g, " ")
                : modelData.value
            readonly property string spokenValue: displayValue === modelData.value
                ? displayValue : modelData.value + " " + root.spokenUnit(modelData.unit)
            Accessible.role: Accessible.ListItem
            Accessible.name: [modelData.pid, modelData.name, spokenValue].join(", ")
            Accessible.focusable: true
            Accessible.focused: activeFocus
            focus: ListView.isCurrentItem
            width: freezeList.width
            height: 58
            color: index % 2 ? "#f8fafc" : "white"
            border.color: activeFocus ? "#1858a8" : "transparent"
            border.width: activeFocus ? 2 : 0
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                Label { Accessible.ignored: true; text: modelData.pid; color: "#64748b"; Layout.preferredWidth: 72 }
                Label { Accessible.ignored: true; text: modelData.name; color: "#172033"; font.bold: true; Layout.fillWidth: true }
                Label { Accessible.ignored: true; text: displayValue; color: "#172033"; font.pixelSize: 16 }
            }
        }
    }
}
