import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root
    property int readyCount: 0
    property int notReadyCount: 0
    property int unsupportedCount: 0
    spacing: 10

    function statusLabel(status) {
        switch (status) {
        case "Ready": return qsTr("Ready")
        case "Not ready": return qsTr("Not ready")
        case "Unsupported": return qsTr("Unsupported")
        default: return status
        }
    }

    ListModel { id: monitorRows }
    ListModel { id: cylinderRows }

    function syncRows(model, view, rows, key) {
        const current = view.currentIndex
        const currentKey = current >= 0 && current < model.count ? model.get(current)[key] : null
        const sameOrder = rows.length === model.count
            && rows.every((row, index) => row[key] === model.get(index)[key])
        if (sameOrder) {
            rows.forEach((row, index) => {
                const old = model.get(index)
                Object.keys(row).forEach(role => {
                    if (old[role] !== row[role]) model.setProperty(index, role, row[role])
                })
            })
        } else {
            model.clear()
            rows.forEach(row => model.append(row))
            if (model.count) {
                const next = rows.findIndex(row => row[key] === currentKey)
                view.currentIndex = next < 0 ? Math.min(Math.max(0, current), model.count - 1) : next
            }
        }
    }

    function updateResults() {
        syncRows(monitorRows, readinessGrid, appModel.readinessResults.map(row => ({
            monitorName: row.name, monitorStatus: row.status
        })), "monitorName")
        syncRows(cylinderRows, misfireList, appModel.misfireResults.map(row => ({
            cylinder: row.cylinder, resultText: row.result,
            misfireCount: typeof row.count === "number" ? row.count : -1
        })), "cylinder")
        updateCounts()
    }

    function updateCounts() {
        let ready = 0, notReady = 0, unsupported = 0
        const rows = appModel.readinessResults
        for (let index = 0; index < rows.length; ++index) {
            if (rows[index].status === "Ready") ready++
            else if (rows[index].status === "Not ready") notReady++
            else unsupported++
        }
        readyCount = ready
        notReadyCount = notReady
        unsupportedCount = unsupported
    }

    Connections { target: appModel; function onDiagnosticsChanged() { root.updateResults() } }
    Component.onCompleted: updateResults()

    RowLayout {
        Layout.fillWidth: true
        Layout.margins: 18
        Label {
            text: tabs.currentIndex === 0 ? qsTr("Readiness monitor status") : qsTr("Mode 06 misfire results")
            color: "#64748b"
            Layout.fillWidth: true
        }
        Button {
            text: qsTr("Refresh")
            Accessible.role: Accessible.Button
            Accessible.name: tabs.currentIndex === 0 ? qsTr("Refresh readiness monitors") : qsTr("Refresh misfire results")
            highlighted: true
            enabled: appModel.connected
            onClicked: tabs.currentIndex === 0 ? appModel.refresh_readiness() : appModel.refresh_misfire()
        }
    }

    TabBar {
        id: tabs
        objectName: "readinessTabs"
        Layout.fillWidth: true
        Layout.leftMargin: 18
        Layout.rightMargin: 18
        FocusTab { sectionIndex: 0; text: qsTr("Readiness") }
        FocusTab { sectionIndex: 1; text: qsTr("Misfire Results"); onClicked: if (appModel.connected) appModel.refresh_misfire() }
    }

    component FocusTab: TabButton {
        id: tab
        required property int sectionIndex
        Keys.onPressed: event => {
            if (event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter) return
            event.accepted = true
            if (!event.isAutoRepeat) {
                tabs.setCurrentIndex(tab.sectionIndex)
                tab.clicked()
            }
        }
        Accessible.role: Accessible.PageTab
        Accessible.name: text
        Accessible.selectable: true
        Accessible.focusable: true
        Accessible.focused: activeFocus
        Accessible.selected: checked
        Rectangle {
            anchors.fill: parent
            anchors.margins: 2
            color: "transparent"
            border.color: "#1858a8"
            border.width: 2
            visible: tab.visualFocus
            z: 1
        }
    }

    StackLayout {
        currentIndex: tabs.currentIndex
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 0

        ColumnLayout {
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 18
                Layout.rightMargin: 18
                Repeater {
                    model: [
                        {name: qsTr("Ready"), count: root.readyCount, colour: "#18864b"},
                        {name: qsTr("Not ready"), count: root.notReadyCount, colour: "#c2410c"},
                        {name: qsTr("Unsupported"), count: root.unsupportedCount, colour: "#64748b"}
                    ]
                    delegate: Rectangle {
                        required property var modelData
                        Layout.fillWidth: true
                        Layout.preferredHeight: 58
                        radius: 10
                        color: "white"
                        border.color: "#dce3ec"
                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 14
                            Label { text: modelData.name; color: "#64748b"; Layout.fillWidth: true }
                            Label { text: modelData.count; color: modelData.colour; font.pixelSize: 20; font.bold: true }
                        }
                    }
                }
            }
            Label {
                text: qsTr("Readiness shows which emissions monitors have completed. Clearing diagnostic codes resets readiness.")
                color: "#64748b"
                Layout.fillWidth: true
                Layout.leftMargin: 18
                Layout.rightMargin: 18
                wrapMode: Text.Wrap
            }
            GridView {
                id: readinessGrid
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                Layout.margins: 18
                clip: true
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AlwaysOn }
                cellWidth: Math.max(280, width / 3)
                cellHeight: 112
                model: monitorRows
                objectName: "readinessMonitorGrid"
                activeFocusOnTab: true
                keyNavigationEnabled: true
                Accessible.role: Accessible.List
                Accessible.name: count ? qsTr("Readiness monitors") : qsTr("Readiness monitors, no results")
                Accessible.focusable: true
                Keys.onPressed: event => {
                    if (count === 0 || (event.key !== Qt.Key_Home && event.key !== Qt.Key_End))
                        return
                    currentIndex = event.key === Qt.Key_Home ? 0 : count - 1
                    event.accepted = true
                }
                delegate: Item {
                    id: monitorCard
                    required property string monitorName
                    required property string monitorStatus
                    Accessible.role: Accessible.ListItem
                    Accessible.name: monitorName + ", " + root.statusLabel(monitorStatus)
                    Accessible.focusable: true
                    Accessible.focused: activeFocus
                    focus: GridView.isCurrentItem
                    width: readinessGrid.cellWidth
                    height: readinessGrid.cellHeight
                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: 5
                        radius: 14
                        color: "white"
                        border.color: monitorCard.activeFocus ? "#1858a8" : "#dce3ec"
                        border.width: monitorCard.activeFocus ? 2 : 1
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 15
                            Label { Accessible.ignored: true; text: monitorName; font.bold: true; color: "#172033"; wrapMode: Text.Wrap; Layout.fillWidth: true }
                            Item { Layout.fillHeight: true }
                            Label { Accessible.ignored: true; text: root.statusLabel(monitorStatus); color: monitorStatus === "Ready" ? "#18864b" : monitorStatus === "Not ready" ? "#c2410c" : "#64748b"; font.bold: true }
                        }
                    }
                }
            }
        }

        ColumnLayout {
            Label {
                text: qsTr("Mode 06 misfire results are shown only for cylinder monitors supported by the vehicle.")
                color: "#64748b"
                Layout.fillWidth: true
                Layout.margins: 18
                wrapMode: Text.Wrap
            }
            ListView {
                id: misfireList
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                Layout.margins: 18
                clip: true
                spacing: 8
                model: cylinderRows
                objectName: "misfireResultList"
                activeFocusOnTab: true
                keyNavigationEnabled: true
                Accessible.role: Accessible.List
                Accessible.name: count ? qsTr("Cylinder misfire results") : qsTr("Cylinder misfire results, no results")
                Accessible.focusable: true
                Keys.onPressed: event => {
                    if (count === 0 || (event.key !== Qt.Key_Home && event.key !== Qt.Key_End))
                        return
                    currentIndex = event.key === Qt.Key_Home ? 0 : count - 1
                    event.accepted = true
                }
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AlwaysOn }
                delegate: Rectangle {
                    required property int cylinder
                    required property string resultText
                    required property real misfireCount
                    Accessible.role: Accessible.ListItem
                    Accessible.name: qsTr("Cylinder %1, %2").arg(cylinder).arg(resultText)
                    Accessible.focusable: true
                    Accessible.focused: activeFocus
                    focus: ListView.isCurrentItem
                    width: misfireList.width
                    height: 68
                    radius: 12
                    color: "white"
                    border.color: activeFocus ? "#1858a8" : "#dce3ec"
                    border.width: activeFocus ? 2 : 1
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        Label { Accessible.ignored: true; text: qsTr("Cylinder ") + cylinder; font.bold: true; color: "#172033"; Layout.fillWidth: true }
                        Label {
                            Accessible.ignored: true
                            text: resultText
                            font.bold: true
                            color: misfireCount === 0 ? "#18864b" : misfireCount > 0 ? "#c2410c" : "#64748b"
                        }
                    }
                }
                Label {
                    anchors.centerIn: parent
                    visible: misfireList.count === 0
                    text: appModel.connected ? qsTr("No supported per-cylinder misfire monitors") : qsTr("Connect to read misfire monitors")
                    color: "#64748b"
                }
            }
        }
    }
}
