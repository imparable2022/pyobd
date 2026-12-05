import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ScrollView {
    id: root
    function connectionAddress() {
        if (transport.currentValue === "Wi-Fi") return wifiAddress.text
        if (transport.currentValue === "USB / Serial") return serialAddress.text
        if (transport.currentValue === "Bluetooth") return bluetoothAddress.text
        if (transport.currentValue === "Custom URL") return customAddress.text
        return ""
    }
    clip: true
    contentWidth: availableWidth
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
    ScrollBar.vertical.policy: ScrollBar.AsNeeded
    Component.onCompleted: {
        const saved = appModel.saved_connection()
        transport.currentIndex = Math.max(0, transport.indexOfValue(saved.transport))
        if (saved.transport === "Wi-Fi") wifiAddress.text = saved.address
        else if (saved.transport === "USB / Serial") serialAddress.text = saved.address
        else if (saved.transport === "Bluetooth") bluetoothAddress.text = saved.address
        else if (saved.transport === "Custom URL") customAddress.text = saved.address
        port.text = saved.port
        baudrate.currentIndex = Math.max(0, baudrate.model.indexOf(saved.baudrate))
        timeout.text = saved.timeout
        retries.value = Number(saved.retries)
        sendMode.currentIndex = Math.max(0, sendMode.indexOfValue(saved.send_mode))
        measurements.currentIndex = Math.max(0, measurements.indexOfValue(saved.measurement_system))
    }

    ColumnLayout {
        width: Math.min(root.availableWidth - 48, 760)
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 14
        Item { Layout.preferredHeight: 12 }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: form.implicitHeight + 40
            radius: 16
            color: "white"
            border.color: "#dce3ec"
            ColumnLayout {
                id: form
                anchors.fill: parent
                anchors.margins: 20
                spacing: 14
                Label { text: qsTr("Adapter connection"); font.pixelSize: 20; font.bold: true; color: "#172033" }
                AccessibleComboBox {
                    id: transport
                    accessibleName: qsTr("Connection transport")
                    Layout.fillWidth: true
                    model: [{key: "Auto detect", label: qsTr("Auto detect")}, {key: "Demo", label: qsTr("Demo")}, {key: "USB / Serial", label: qsTr("USB / Serial")}, {key: "Wi-Fi", label: qsTr("Wi-Fi")}, {key: "Bluetooth", label: qsTr("Bluetooth")}, {key: "Custom URL", label: qsTr("Custom URL")}]; textRole: "label"; valueRole: "key"
                    onCurrentValueChanged: {
                        if (currentValue === "Wi-Fi" && wifiAddress.text.trim().length === 0)
                            wifiAddress.text = "192.168.0.10"
                    }
                }
                AccessibleTextField {
                    id: wifiAddress
                    accessibleName: qsTr("Adapter IP address")
                    Layout.fillWidth: true
                    visible: transport.currentValue === "Wi-Fi"
                    placeholderText: qsTr("Adapter IP address")
                    text: "192.168.0.10"
                }
                AccessibleTextField { id: serialAddress; accessibleName: placeholderText; Layout.fillWidth: true; visible: transport.currentValue === "USB / Serial"; placeholderText: qsTr("COM port or serial device (blank scans automatically)") }
                AccessibleTextField { id: bluetoothAddress; accessibleName: placeholderText; Layout.fillWidth: true; visible: transport.currentValue === "Bluetooth"; placeholderText: qsTr("RFCOMM address or COM port") }
                AccessibleTextField { id: customAddress; accessibleName: placeholderText; Layout.fillWidth: true; visible: transport.currentValue === "Custom URL"; placeholderText: qsTr("Connection URL") }
                AccessibleTextField { id: port; accessibleName: placeholderText; Layout.fillWidth: true; visible: transport.currentValue === "Wi-Fi"; placeholderText: qsTr("Port"); text: "35000" }
                AccessibleComboBox {
                    id: baudrate
                    accessibleName: qsTr("Baud rate")
                    Layout.fillWidth: true
                    visible: transport.currentValue !== "Wi-Fi" && transport.currentValue !== "Demo"
                    model: ["AUTO", "38400", "9600", "115200", "57600", "19200", "14400", "3000000", "2000000", "1000000", "250000", "230400", "128000", "500000", "460800", "576000", "921600", "1152000", "1500000", "2500000", "3500000", "4000000"]
                }
                RowLayout {
                    Layout.fillWidth: true
                    visible: transport.currentValue !== "Demo"
                    AccessibleTextField { id: timeout; accessibleName: placeholderText; Layout.fillWidth: true; placeholderText: qsTr("Connection timeout (seconds)"); text: "1.0" }
                    Label { text: qsTr("Reconnect attempts"); color: "#64748b" }
                    AccessibleSpinBox { id: retries; accessibleName: qsTr("Reconnect attempts"); from: 1; to: 10; value: 5; editable: true }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: transport.currentValue === "USB / Serial"
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: qsTr("Detected serial adapters"); font.bold: true; Layout.fillWidth: true }
                        Button { text: qsTr("Refresh"); onClicked: appModel.refresh_serial_adapters() }
                    }
                    Label { visible: appModel.serialAdapters.length === 0; text: qsTr("No serial adapters detected. Leave the port blank to scan automatically."); color: "#64748b" }
                    Repeater {
                        model: appModel.serialAdapters
                        delegate: Button {
                            required property var modelData
                            Layout.fillWidth: true
                            text: (modelData.connected ? qsTr("✓ Connected") + "  " : "") + modelData.label
                            onClicked: serialAddress.text = modelData.target
                        }
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    visible: transport.currentValue === "Bluetooth"
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: qsTr("Detected Bluetooth serial adapters"); font.bold: true; Layout.fillWidth: true }
                        Button { text: qsTr("Refresh"); onClicked: appModel.refresh_bluetooth_adapters() }
                    }
                    Label {
                        visible: appModel.bluetoothAdapters.length === 0
                        text: qsTr("No connected Bluetooth serial adapters were detected.")
                        color: "#64748b"
                    }
                    Repeater {
                        model: appModel.bluetoothAdapters
                        delegate: Button {
                            required property var modelData
                            Layout.fillWidth: true
                            text: (modelData.connected ? qsTr("✓ Connected") + "  " : "") + modelData.label
                            onClicked: bluetoothAddress.text = modelData.target
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Label { text: qsTr("Send mode"); color: "#64748b" }
                    AccessibleComboBox { id: sendMode; accessibleName: qsTr("Send mode"); Layout.fillWidth: true; model: [{key: "FAST", label: qsTr("Fast")}, {key: "NORMAL", label: qsTr("Normal")}]; textRole: "label"; valueRole: "key"; currentIndex: 1 }
                    Label { text: qsTr("Measurements"); color: "#64748b" }
                    AccessibleComboBox { id: measurements; accessibleName: qsTr("Measurements"); Layout.fillWidth: true; model: [{key: "IMPERIAL", label: qsTr("Imperial")}, {key: "METRIC", label: qsTr("Metric")}]; textRole: "label"; valueRole: "key" }
                }
                CheckBox { text: qsTr("Auto-connect"); enabled: false }
                RowLayout {
                    Layout.fillWidth: true
                    Button {
                        text: qsTr("Save settings")
                        onClicked: appModel.save_connection_settings(
                            transport.currentValue, root.connectionAddress(), port.text,
                            baudrate.currentText, timeout.text, retries.value.toString(),
                            sendMode.currentValue, measurements.currentValue
                        )
                    }
                    Button {
                        text: appModel.connected ? qsTr("Reconnect") : qsTr("Connect")
                        highlighted: true
                        onClicked: appModel.connect_vehicle(
                            transport.currentValue, root.connectionAddress(), port.text,
                            baudrate.currentText, timeout.text, retries.value.toString(),
                            sendMode.currentValue, measurements.currentValue
                        )
                    }
                    Button { text: qsTr("Disconnect"); enabled: appModel.connectionStatus !== "Disconnected"; onClicked: appModel.disconnect_vehicle() }
                    Item { Layout.fillWidth: true }
                    Label { text: appModel.connectionStatus; font.bold: true; color: appModel.connected ? "#18864b" : "#64748b" }
                }
                RowLayout {
                    Layout.fillWidth: true
                    Button { text: qsTr("Order OBD adapter"); onClicked: appModel.open_app_link("adapter") }
                    Item { Layout.fillWidth: true }
                    Label { text: qsTr("Changes apply on the next connection"); color: "#64748b" }
                }
                Label {
                    visible: transport.currentValue === "Custom URL"
                    text: qsTr("Examples: socket://192.168.0.10:35000 or rfc2217://host:port")
                    color: "#64748b"
                }
            }
        }
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: details.implicitHeight + 40
            radius: 16
            color: "white"
            border.color: "#dce3ec"
            ColumnLayout {
                id: details
                anchors.fill: parent
                anchors.margins: 20
                Label { text: qsTr("Connection details"); font.pixelSize: 18; font.bold: true }
                Label { text: qsTr("Protocol: ") + appModel.protocol; color: "#64748b" }
                Label { text: qsTr("Adapter: ") + appModel.adapter; color: "#64748b" }
                Label { text: qsTr("Port: ") + appModel.port; color: "#64748b"; wrapMode: Text.WrapAnywhere; Layout.fillWidth: true }
                Label { text: qsTr("VIN: ") + appModel.vin; color: "#64748b" }
                Label { visible: appModel.connectionError.length > 0; text: appModel.connectionError; color: "#b91c1c"; wrapMode: Text.Wrap; Layout.fillWidth: true }
            }
        }
        Item { Layout.preferredHeight: 24 }
    }
}
