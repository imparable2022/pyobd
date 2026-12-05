import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts

ColumnLayout {
    id: root
    property var selectedSession: ({})
    spacing: 10

    function durationLabel(value) {
        const total = Math.max(0, Math.floor(Number(value) || 0))
        const hours = Math.floor(total / 3600)
        const minutes = Math.floor((total % 3600) / 60)
        const seconds = total % 60
        return (hours ? String(hours).padStart(2, "0") + ":" : "") + String(minutes).padStart(2, "0") + ":" + String(seconds).padStart(2, "0")
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.margins: 18
        Label { text: qsTr("%n recorded session(s)", "", appModel.recordedSessions.length); color: "#64748b"; Layout.fillWidth: true }
        Label { text: appModel.replayStatus; color: "#64748b" }
        Button { text: appModel.replayActive ? qsTr("Stop") : qsTr("Replay"); enabled: appModel.replayActive || !!selectedSession.csv_path; onClicked: appModel.replayActive ? appModel.stop_session_replay() : appModel.start_session_replay(selectedSession.csv_path) }
        Button { id: renameSessionButton; text: qsTr("Rename"); enabled: !!selectedSession.csv_path; onClicked: { renameField.text = selectedSession.name || ""; renameDialog.open() } }
        Button { text: qsTr("Export"); enabled: !!selectedSession.csv_path; onClicked: exportDialog.open() }
        Button { id: deleteSessionButton; text: qsTr("Delete"); enabled: !!selectedSession.csv_path; onClicked: deleteDialog.open() }
        Button { text: qsTr("Open folder"); onClicked: appModel.open_app_link("recordings") }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 18
        Layout.rightMargin: 18
        Layout.preferredHeight: 38
        color: "#e7edf5"
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            Label { text: qsTr("Session"); Layout.fillWidth: true; font.bold: true; color: "#64748b" }
            Label { text: qsTr("Vehicle"); Layout.preferredWidth: 170; font.bold: true; color: "#64748b" }
            Label { text: qsTr("Recorded"); Layout.preferredWidth: 190; font.bold: true; color: "#64748b" }
            Label { text: qsTr("Samples"); Layout.preferredWidth: 80; font.bold: true; color: "#64748b"; horizontalAlignment: Text.AlignRight }
            Label { text: qsTr("Duration"); Layout.preferredWidth: 90; font.bold: true; color: "#64748b"; horizontalAlignment: Text.AlignRight }
        }
    }

    AccessibleListView {
        id: sessionList
        accessibleName: qsTr("Recorded sessions")
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 0
        Layout.leftMargin: 18
        Layout.rightMargin: 18
        Layout.bottomMargin: 18
        clip: true
        model: appModel.recordedSessions
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AlwaysOn }
        delegate: AccessibleListItem {
            required property int index
            required property var modelData
            width: sessionList.width
            height: 62
            focus: ListView.isCurrentItem
            accessibleName: [
                modelData.name || qsTr("Untitled session"),
                modelData.vehicle || qsTr("Unassigned vehicle"),
                qsTr("Recorded %1").arg(modelData.started_at || qsTr("unknown")),
                qsTr("%n sample(s)", "", modelData.samples || 0),
                qsTr("Duration %1").arg(root.durationLabel(modelData.duration_seconds))
            ].join(", ")
            accessibleDescription: highlighted ? qsTr("Selected session") : ""
            highlighted: root.selectedSession.csv_path === modelData.csv_path
            onClicked: root.selectedSession = modelData
            contentItem: RowLayout {
                Label { Accessible.ignored: true; text: modelData.name || qsTr("Untitled session"); Layout.fillWidth: true; font.bold: true; elide: Text.ElideRight }
                Label { Accessible.ignored: true; text: modelData.vehicle || qsTr("Unassigned"); Layout.preferredWidth: 170; elide: Text.ElideRight; color: "#64748b" }
                Label { Accessible.ignored: true; text: modelData.started_at || qsTr("Unknown"); Layout.preferredWidth: 190; elide: Text.ElideRight; color: "#64748b" }
                Label { Accessible.ignored: true; text: modelData.samples || 0; Layout.preferredWidth: 80; horizontalAlignment: Text.AlignRight }
                Label { Accessible.ignored: true; text: root.durationLabel(modelData.duration_seconds); Layout.preferredWidth: 90; horizontalAlignment: Text.AlignRight }
            }
        }
    }

    AccessibleDialog {
        id: renameDialog
        opener: renameSessionButton
        initialFocusItem: renameField
        anchors.centerIn: Overlay.overlay
        title: qsTr("Rename session")
        modal: true
        standardButtons: Dialog.Save | Dialog.Cancel
        onAccepted: appModel.rename_session(root.selectedSession.csv_path, renameField.text)
        TextField { id: renameField; width: 360 }
    }
    AccessibleDialog {
        id: deleteDialog
        opener: deleteSessionButton
        initialStandardButton: Dialog.No
        anchors.centerIn: Overlay.overlay
        title: qsTr("Delete session?")
        modal: true
        standardButtons: Dialog.Yes | Dialog.No
        onAccepted: { appModel.delete_session(root.selectedSession.csv_path); root.selectedSession = ({}) }
        Label { text: qsTr("Delete “%1”?").arg(root.selectedSession.name || qsTr("Untitled session")) }
    }
    FileDialog {
        id: exportDialog
        title: qsTr("Export recorded session")
        fileMode: FileDialog.SaveFile
        defaultSuffix: "csv"
        nameFilters: [qsTr("CSV files (*.csv)")]
        onAccepted: appModel.export_session(root.selectedSession.csv_path, selectedFile.toString())
    }
}

