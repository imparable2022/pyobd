import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RowLayout {
    id: root
    property string profileId: ""
    spacing: 12

    function loadProfile() {
        const profile = appModel.activeVehicleProfile
        profileId = profile.profile_id || ""
        vinField.text = profile.vin || ""
        nicknameField.text = profile.nickname || ""
        yearField.text = profile.year || ""
        makeField.text = profile.make || ""
        modelField.text = profile.model || ""
        notesField.text = profile.notes || ""
        const dashboard = profile.default_dashboard || ""
        defaultDashboard.currentIndex = dashboard ? Math.max(0, appModel.dashboardNames.indexOf(dashboard) + 1) : 0
    }

    Component.onCompleted: loadProfile()
    Connections { target: appModel; function onProfileChanged() { root.loadProfile() } }

    Rectangle {
        Layout.fillHeight: true
        Layout.preferredWidth: 280
        color: "white"
        border.color: "#dce3ec"
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 16
            Label { text: qsTr("Saved vehicles"); font.pixelSize: 20; font.bold: true; color: "#172033" }
            AccessibleListView {
                id: vehicleList
                accessibleName: qsTr("Saved vehicles")
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 8
                model: appModel.vehicleProfiles
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                delegate: AccessibleListItem {
                    required property var modelData
                    width: vehicleList.width
                    height: 64
                    focus: ListView.isCurrentItem
                    accessibleName: modelData.display_name + ", " + (modelData.vin || qsTr("No VIN"))
                    accessibleDescription: highlighted ? qsTr("Active vehicle") : ""
                    highlighted: appModel.activeVehicleProfileID === modelData.profile_id
                    onClicked: appModel.select_vehicle_profile(modelData.profile_id)
                    contentItem: Column {
                        Label { Accessible.ignored: true; text: modelData.display_name; font.bold: true; color: "#172033"; elide: Text.ElideRight; width: parent.width }
                        Label { Accessible.ignored: true; text: modelData.vin || qsTr("No VIN"); color: "#64748b"; elide: Text.ElideRight; width: parent.width }
                    }
                }
            }
            Button { text: qsTr("New vehicle"); highlighted: true; Layout.fillWidth: true; onClicked: appModel.create_vehicle_profile() }
            Button { id: deleteVehicleButton; text: qsTr("Delete"); enabled: root.profileId.length > 0; Layout.fillWidth: true; onClicked: deleteDialog.open() }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        color: "white"
        border.color: "#dce3ec"
        ScrollView {
            anchors.fill: parent
            anchors.margins: 20
            clip: true
            contentWidth: availableWidth
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ColumnLayout {
                width: parent.width
                spacing: 12
                Label { text: qsTr("Vehicle details"); font.pixelSize: 24; font.bold: true; color: "#172033" }
                Label { text: qsTr("Save information used to identify this vehicle and organize future sessions."); color: "#64748b"; wrapMode: Text.Wrap; Layout.fillWidth: true }
                GridLayout {
                    Layout.fillWidth: true
                    columns: 2
                    columnSpacing: 14
                    rowSpacing: 10
                    Label { text: qsTr("VIN") }
                    AccessibleTextField { id: vinField; accessibleName: qsTr("VIN"); Layout.fillWidth: true; maximumLength: 17; enabled: root.profileId.length > 0 }
                    Label { text: qsTr("Nickname") }
                    AccessibleTextField { id: nicknameField; accessibleName: qsTr("Nickname"); Layout.fillWidth: true; enabled: root.profileId.length > 0 }
                    Label { text: qsTr("Year") }
                    AccessibleTextField { id: yearField; accessibleName: qsTr("Year"); Layout.fillWidth: true; maximumLength: 4; inputMethodHints: Qt.ImhDigitsOnly; enabled: root.profileId.length > 0 }
                    Label { text: qsTr("Make") }
                    AccessibleTextField { id: makeField; accessibleName: qsTr("Make"); Layout.fillWidth: true; enabled: root.profileId.length > 0 }
                    Label { text: qsTr("Model") }
                    AccessibleTextField { id: modelField; accessibleName: qsTr("Model"); Layout.fillWidth: true; enabled: root.profileId.length > 0 }
                }
                Label { text: qsTr("Notes") }
                AccessibleTextArea { id: notesField; accessibleName: qsTr("Notes"); Layout.fillWidth: true; Layout.preferredHeight: 130; wrapMode: TextEdit.Wrap; enabled: root.profileId.length > 0 }
                Label { text: qsTr("Default dashboard") }
                AccessibleComboBox {
                    id: defaultDashboard
                    accessibleName: qsTr("Default dashboard")
                    Layout.fillWidth: true
                    enabled: root.profileId.length > 0
                    model: [qsTr("No default")].concat(appModel.dashboardNames)
                }
                RowLayout {
                    Layout.fillWidth: true
                    Button {
                        text: qsTr("Save profile")
                        highlighted: true
                        enabled: root.profileId.length > 0
                        onClicked: appModel.save_vehicle_profile(
                            root.profileId, vinField.text, nicknameField.text,
                            yearField.text, makeField.text, modelField.text,
                            notesField.text,
                            defaultDashboard.currentIndex > 0 ? defaultDashboard.currentText : ""
                        )
                    }
                    Label { text: appModel.vehicleProfileStatus; color: "#64748b"; Layout.fillWidth: true }
                }
            }
        }
    }

    AccessibleDialog {
        id: deleteDialog
        opener: deleteVehicleButton
        initialStandardButton: Dialog.No
        anchors.centerIn: Overlay.overlay
        title: qsTr("Delete vehicle profile?")
        modal: true
        standardButtons: Dialog.Yes | Dialog.No
        onAccepted: appModel.delete_vehicle_profile(root.profileId)
        Label { text: qsTr("This vehicle profile will be permanently removed.") }
    }
}
