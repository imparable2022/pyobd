import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts

ColumnLayout {
    id: root
    spacing: 0

    function sectionIndex(section) {
        const sections = ["Connection", "General", "Trace", "About"]
        return Math.max(0, sections.indexOf(section))
    }

    TabBar {
        id: settingsTabs
        Layout.fillWidth: true
        currentIndex: root.sectionIndex(appModel.settingsSection)
        Repeater {
            model: ["Connection", "General", "Trace", "About"]
            TabButton {
                id: settingsTab
                required property string modelData
                text: ({
                    "Connection": qsTr("Connection"), "General": qsTr("General"),
                    "Trace": qsTr("Trace"), "About": qsTr("About")
                })[modelData]
                Accessible.role: Accessible.PageTab
                Accessible.name: text
                Accessible.selectable: true
                Accessible.selected: checked
                Accessible.focusable: true
                Accessible.focused: activeFocus
                onClicked: appModel.open_settings(modelData)
                Keys.onPressed: event => {
                    if (event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter) return
                    event.accepted = true
                    if (!event.isAutoRepeat) settingsTab.clicked()
                }
            }
        }
    }

    StackLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        currentIndex: settingsTabs.currentIndex

        ConnectionPage {}

        ScrollView {
            id: generalRoot
            clip: true
            contentWidth: availableWidth
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            ColumnLayout {
                width: Math.min(generalRoot.availableWidth - 48, 820)
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 16
                Item { Layout.preferredHeight: 12 }

                RowLayout {
                    Layout.fillWidth: true
                    Label { text: qsTr("Application language"); font.bold: true }
                    AccessibleComboBox {
                        readonly property var languageCodes: ["", "en", "es"]
                        model: [qsTr("System language"), "English", "Español"]
                        currentIndex: Math.max(0, languageCodes.indexOf(languages.choice))
                        accessibleName: qsTr("Application language")
                        onActivated: {
                            languages.save(languageCodes[index])
                            restartLabel.visible = true
                        }
                    }
                    Label {
                        id: restartLabel
                        text: qsTr("Restart pyOBD to apply the language change.")
                        visible: false
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: performanceContent.implicitHeight + 40
                    radius: 16
                    color: "white"
                    border.color: "#dce3ec"
                    ColumnLayout {
                        id: performanceContent
                        anchors.fill: parent
                        anchors.margins: 20
                        Label { text: qsTr("Performance"); font.pixelSize: 20; font.bold: true; color: "#172033" }
                        Label { text: qsTr("Live-data polling interval"); color: "#64748b" }
                        RowLayout {
                            Layout.fillWidth: true
                            AccessibleSlider { id: pollSlider; accessibleName: qsTr("Live-data polling interval"); Layout.fillWidth: true; from: 30; to: 1000; stepSize: 10; value: appModel.pollInterval * 1000 }
                            Label { text: Math.round(pollSlider.value) + " ms"; Layout.preferredWidth: 70 }
                            Button { text: qsTr("Save"); onClicked: appModel.save_poll_interval(Math.round(pollSlider.value).toString()) }
                        }
                        Label { text: qsTr("The new polling interval applies on the next connection."); color: "#64748b"; font.pixelSize: 12 }
                        Label {
                            text: qsTr("Current polling: %1 · Vehicle worker: %2").arg(appModel.pollingStatus).arg(appModel.workerStatus)
                            color: "#64748b"
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: maintenanceContent.implicitHeight + 40
                    radius: 16
                    color: "white"
                    border.color: "#dce3ec"
                    ColumnLayout {
                        id: maintenanceContent
                        anchors.fill: parent
                        anchors.margins: 20
                        Label { text: qsTr("Updates and logs"); font.pixelSize: 20; font.bold: true; color: "#172033" }
                        RowLayout {
                            Layout.fillWidth: true
                            Button { text: qsTr("Check for updates"); onClicked: appModel.check_for_updates() }
                            Button { text: qsTr("Open releases"); onClicked: appModel.open_app_link("releases") }
                            Item { Layout.fillWidth: true }
                            Label { text: appModel.updateStatus; color: "#64748b"; elide: Text.ElideRight; Layout.maximumWidth: 420 }
                        }
                        Label { text: qsTr("Log file"); font.bold: true }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: appModel.logPath; color: "#64748b"; elide: Text.ElideMiddle; Layout.fillWidth: true }
                            Button { text: qsTr("Open log folder"); onClicked: appModel.open_app_link("logs") }
                        }
                        Label { text: qsTr("Recordings"); font.bold: true }
                        RowLayout {
                            Layout.fillWidth: true
                            Label { text: appModel.recordingsPath; color: "#64748b"; elide: Text.ElideMiddle; Layout.fillWidth: true }
                            Button { text: qsTr("Open recordings folder"); onClicked: appModel.open_app_link("recordings") }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: packsContent.implicitHeight + 40
                    radius: 16
                    color: "white"
                    border.color: "#dce3ec"
                    ColumnLayout {
                        id: packsContent
                        anchors.fill: parent
                        anchors.margins: 20
                        Label { text: qsTr("Manufacturer PID packs"); font.pixelSize: 20; font.bold: true; color: "#172033" }
                        Label {
                            text: qsTr("Install signed Fare Brothers pack and license files. Shared dashboards keep unavailable manufacturer gauges locked.")
                            color: "#64748b"
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }
                        RowLayout {
                            Button { text: qsTr("Install pack"); onClicked: packDialog.open() }
                            Button { text: qsTr("Install license"); onClicked: licenseDialog.open() }
                            Item { Layout.fillWidth: true }
                            Label { text: appModel.manufacturerPackStatus; color: "#64748b"; elide: Text.ElideRight }
                        }
                        Label { text: qsTr("Installation ID"); font.bold: true }
                        AccessibleTextField {
                            accessibleName: qsTr("Installation ID")
                            text: appModel.packDeviceId
                            readOnly: true
                            selectByMouse: true
                            Layout.fillWidth: true
                        }
                    }
                }
                Item { Layout.preferredHeight: 24 }
            }
        }

        TracePage {}
        AboutPage {}
    }

    FileDialog {
        id: packDialog
        title: qsTr("Install manufacturer PID pack")
        fileMode: FileDialog.OpenFile
        nameFilters: [qsTr("pyOBD Manufacturer Pack (*.pyobd-pack)")]
        onAccepted: appModel.import_manufacturer_pack(selectedFile.toString())
    }

    FileDialog {
        id: licenseDialog
        title: qsTr("Install manufacturer pack license")
        fileMode: FileDialog.OpenFile
        nameFilters: [qsTr("pyOBD Pack License (*.pyobd-license)")]
        onAccepted: appModel.import_pack_license(selectedFile.toString())
    }
}

