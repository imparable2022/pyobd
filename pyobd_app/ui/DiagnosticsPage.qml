import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root
    spacing: 12

    function categoryLabel(category) {
        switch (category) {
        case "Stored": return qsTr("Stored")
        case "Pending": return qsTr("Pending")
        case "Permanent": return qsTr("Permanent")
        default: return category
        }
    }

    function categoryCount(category) {
        let count = 0
        for (let index = 0; index < appModel.diagnosticCodes.length; ++index)
            if (appModel.diagnosticCodes[index].category === category) count++
        return count
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.margins: 18
        Button { text: qsTr("Scan codes"); highlighted: true; enabled: appModel.connected; onClicked: appModel.refresh_diagnostics() }
        Button {
            id: lookupButton
            text: qsTr("Code lookup")
            Accessible.name: text
            onClicked: lookupDialog.open()
        }
        Button { id: clearCodesButton; text: qsTr("Clear codes"); enabled: appModel.connected; onClicked: clearDialog.open() }
        Item { Layout.fillWidth: true }
        Label { text: qsTr("%n code(s)", "", appModel.diagnosticCodes.length); color: "#64748b" }
    }
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 18
        Layout.rightMargin: 18
        spacing: 12
        Repeater {
            model: [
                { name: "Stored", colour: "#b91c1c" },
                { name: "Pending", colour: "#c2410c" },
                { name: "Permanent", colour: "#2878f0" }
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
                    Label { text: root.categoryLabel(modelData.name); color: "#64748b"; Layout.fillWidth: true }
                    Label { text: root.categoryCount(modelData.name); color: modelData.colour; font.pixelSize: 20; font.bold: true }
                }
            }
        }
    }
    ListView {
        id: diagnosticList
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 0
        Layout.margins: 18
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AlwaysOn }
        spacing: 8
        model: appModel.diagnosticCodes
        objectName: "diagnosticCodeList"
        activeFocusOnTab: true
        keyNavigationEnabled: true
        Accessible.role: Accessible.List
        Accessible.name: count ? qsTr("Diagnostic codes") : qsTr("Diagnostic codes, no results")
        Accessible.focusable: true
        Keys.onPressed: event => {
            if (count === 0 || (event.key !== Qt.Key_Home && event.key !== Qt.Key_End))
                return
            currentIndex = event.key === Qt.Key_Home ? 0 : count - 1
            event.accepted = true
        }

        delegate: Rectangle {
            required property var modelData
            Accessible.role: Accessible.ListItem
            Accessible.name: [modelData.code, modelData.description, root.categoryLabel(modelData.category)]
                             .filter(value => !!value).join(", ")
            Accessible.focusable: true
            Accessible.focused: activeFocus
            focus: ListView.isCurrentItem
            width: diagnosticList.width
            height: 84
            radius: 12
            color: "white"
            border.color: activeFocus ? "#1858a8" : "#dce3ec"
            border.width: activeFocus ? 2 : 1
            RowLayout {
                anchors.fill: parent
                anchors.margins: 14
                Label { Accessible.ignored: true; text: modelData.code; font.pixelSize: 20; font.bold: true; color: "#b91c1c"; Layout.preferredWidth: 100 }
                ColumnLayout {
                    Layout.fillWidth: true
                    Label { Accessible.ignored: true; text: modelData.description; font.bold: true; color: "#172033"; wrapMode: Text.Wrap; Layout.fillWidth: true }
                    Label { Accessible.ignored: true; text: root.categoryLabel(modelData.category); color: "#64748b" }
                }
            }
        }
    }
    AccessibleDialog {
        id: clearDialog
        opener: clearCodesButton
        initialStandardButton: Dialog.Cancel
        anchors.centerIn: Overlay.overlay
        title: qsTr("Clear diagnostic codes?")
        modal: true
        standardButtons: Dialog.Cancel | Dialog.Ok
        onAccepted: appModel.clear_diagnostics()
        Label { text: qsTr("This also resets readiness monitors and may remove freeze-frame data."); wrapMode: Text.Wrap; width: 420 }
    }
    AccessibleDialog {
        id: lookupDialog
        opener: lookupButton
        initialFocusItem: lookupSearch
        property var results: []
        anchors.centerIn: Overlay.overlay
        width: Math.min(760, Overlay.overlay.width - 48)
        height: Math.min(620, Overlay.overlay.height - 48)
        title: qsTr("Diagnostic trouble code lookup")
        modal: true
        standardButtons: Dialog.Close
        onOpened: {
            lookupSearch.text = ""
            results = appModel.lookup_diagnostic_codes("")
            lookupSearch.forceActiveFocus(Qt.TabFocusReason)
        }
        ColumnLayout {
            anchors.fill: parent
            AccessibleTextField {
                id: lookupSearch
                accessibleName: qsTr("Search code or description")
                Layout.fillWidth: true
                placeholderText: qsTr("Search code or description")
                accessibleDescription: lookupDialog.title
                onTextChanged: {
                    lookupDialog.results = appModel.lookup_diagnostic_codes(text)
                    lookupList.currentIndex = lookupDialog.results.length ? 0 : -1
                }
            }
            Label {
                text: lookupDialog.results.length ? qsTr("%n code(s)", "", lookupDialog.results.length) : qsTr("No matching codes")
                color: "#64748b"
            }
            Label { text: qsTr("%n code(s)", "", lookupDialog.results.length); color: "#64748b" }
            ListView {
                id: lookupList
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 4
                model: lookupDialog.results
                activeFocusOnTab: true
                keyNavigationEnabled: true
                Accessible.role: Accessible.List
                Accessible.name: count ? qsTr("Code lookup results") : qsTr("Code lookup results, no matching codes")
                Accessible.focusable: true
                Keys.onPressed: event => {
                    if (count === 0 || (event.key !== Qt.Key_Home && event.key !== Qt.Key_End))
                        return
                    currentIndex = event.key === Qt.Key_Home ? 0 : count - 1
                    event.accepted = true
                }
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                delegate: Rectangle {
                    required property int index
                    required property var modelData
                    Accessible.role: Accessible.ListItem
                    Accessible.name: modelData.code + ", " + modelData.description
                    Accessible.focusable: true
                    Accessible.focused: activeFocus
                    focus: ListView.isCurrentItem
                    width: lookupList.width
                    height: 58
                    radius: 8
                    color: index % 2 ? "#f8fafc" : "white"
                    border.color: activeFocus ? "#1858a8" : "transparent"
                    border.width: activeFocus ? 2 : 0
                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: 10
                        Label { Accessible.ignored: true; text: modelData.code; font.bold: true; color: "#172033"; Layout.preferredWidth: 90 }
                        Label { Accessible.ignored: true; text: modelData.description; color: "#334155"; wrapMode: Text.Wrap; Layout.fillWidth: true }
                    }
                }
            }
        }
    }
}
