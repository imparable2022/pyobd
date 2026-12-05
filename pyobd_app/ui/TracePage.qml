import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    spacing: 10
    RowLayout {
        Layout.fillWidth: true
        Layout.margins: 18
        Label { text: qsTr("%n log entry(s)", "", appModel.traceLines.length); color: "#64748b"; Layout.fillWidth: true }
        Button { text: qsTr("Refresh"); onClicked: appModel.refresh_trace() }
        Button { text: qsTr("Open log folder"); onClicked: appModel.open_app_link("logs") }
    }
    ListView {
        id: traceList
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 0
        Layout.margins: 18
        clip: true
        model: appModel.traceLines
        activeFocusOnTab: true
        keyNavigationEnabled: true
        Accessible.role: Accessible.List
        Accessible.name: count ? qsTr("Trace") : qsTr("Trace, no entries")
        Accessible.focusable: true
        Keys.onPressed: event => {
            if (count === 0 || (event.key !== Qt.Key_Home && event.key !== Qt.Key_End))
                return
            currentIndex = event.key === Qt.Key_Home ? 0 : count - 1
            event.accepted = true
        }
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AlwaysOn }
        delegate: Rectangle {
            required property int index
            required property string modelData
            Accessible.role: Accessible.ListItem
            Accessible.name: modelData
            Accessible.focusable: true
            Accessible.focused: activeFocus
            focus: ListView.isCurrentItem
            width: traceList.width
            height: Math.max(38, line.implicitHeight + 14)
            color: index % 2 ? "#f8fafc" : "white"
            border.color: activeFocus ? "#1858a8" : "transparent"
            border.width: activeFocus ? 2 : 0
            Label {
                id: line
                Accessible.ignored: true
                anchors.fill: parent
                anchors.margins: 7
                text: modelData
                color: "#172033"
                wrapMode: Text.WrapAnywhere
            }
        }
    }
}

