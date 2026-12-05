import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window
    visible: typeof configureAccessibleSidebar === "undefined" || !configureAccessibleSidebar
    width: 1440
    height: 900
    minimumWidth: 1050
    minimumHeight: 680
    title: qsTr("pyOBD v%1 - Modified by Fare Brothers, LLC").arg(appModel.appVersion)
    color: "#f3f6fa"

    readonly property color navy: "#122337"
    readonly property color blue: "#2878f0"
    readonly property color textPrimary: "#172033"
    readonly property color textMuted: "#64748b"
    readonly property color border: "#dce3ec"

    function pageLabel(page) {
        switch (page) {
        case "Overview": return qsTr("Overview")
        case "Dashboard": return qsTr("Dashboard")
        case "Live Data": return qsTr("Live Data")
        case "Graphs": return qsTr("Graphs")
        case "Diagnostics": return qsTr("Diagnostics")
        case "Readiness": return qsTr("Readiness")
        case "Freeze Frame": return qsTr("Freeze Frame")
        case "Vehicles": return qsTr("Vehicles")
        case "Sessions": return qsTr("Sessions")
        case "Settings": return qsTr("Settings")
        case "Connection": return qsTr("Connection")
        case "Trace": return qsTr("Trace")
        case "About": return qsTr("About")
        default: return page
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: window.width < 1200 ? 204 : 238
            color: window.navy

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 8

                Label {
                    text: "pyOBD"
                    color: "white"
                    font.pixelSize: 28
                    font.bold: true
                    Layout.leftMargin: 12
                    Layout.topMargin: 12
                    Layout.bottomMargin: 22
                }

                ListView {
                    id: navigationList
                    objectName: "pyobdNavigationTabList"
                    Accessible.role: Accessible.PageTabList
                    readonly property string tabListName: qsTr("Navigation")
                    Accessible.name: tabListName
                    signal tabOpened(QtObject tab)
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: ["Overview", "Dashboard", "Live Data", "Graphs", "Diagnostics", "Readiness", "Freeze Frame", "Vehicles", "Sessions", "Settings"]
                    delegate: Button {
                        id: navigationButton
                        objectName: "pyobdNavigationTab"
                        required property string modelData
                        required property int index
                        readonly property int tabOrder: index
                        width: navigationList.width
                        height: 44
                        text: window.pageLabel(modelData)
                        flat: true
                        focusPolicy: Qt.StrongFocus
                        Accessible.role: Accessible.PageTab
                        Accessible.name: text
                        Accessible.selectable: true
                        Accessible.selected: appModel.page === navigationButton.modelData
                        Accessible.focusable: true
                        Accessible.focused: activeFocus
                        function announceSelectedOnReturn() {
                            if (!activeFocus || focusReason !== Qt.BacktabFocusReason
                                    || appModel.page !== modelData
                                    || typeof Accessible.announce !== "function")
                                return
                            const language = languages.choice || Qt.locale().name
                            const suffix = language.startsWith("es")
                                ? ", pestaña, seleccionada" : ", tab, selected"
                            Accessible.announce(text + suffix)
                        }
                        onActiveFocusChanged: {
                            // Keep genuine focus and selection; announce this otherwise silent return.
                            if (activeFocus && configureAccessibleSidebar && appModel.page === modelData)
                                Qt.callLater(navigationButton.announceSelectedOnReturn)
                        }
                        function activateTab() {
                            const wasOpen = appModel.page === modelData
                            if (modelData === "Settings") appModel.open_settings("General")
                            else appModel.select_page(modelData)
                            if (!wasOpen && appModel.page === modelData)
                                navigationList.tabOpened(navigationButton)
                        }
                        onClicked: activateTab()
                        Keys.onPressed: event => {
                            if (event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter) return
                            event.accepted = true
                            if (!event.isAutoRepeat) navigationButton.clicked()
                        }
                        contentItem: Text {
                            text: parent.text
                            color: appModel.page === navigationButton.modelData ? "white" : "#b9c7d8"
                            font.pixelSize: 15
                            font.bold: appModel.page === navigationButton.modelData
                            verticalAlignment: Text.AlignVCenter
                            leftPadding: 16
                        }
                        background: Rectangle {
                            color: appModel.page === navigationButton.modelData ? window.blue : "transparent"
                            radius: 10
                        }
                    }
                }

                Label {
                    text: "pyOBD v" + appModel.appVersion + "\n" + qsTr("Modern OBD-II diagnostics")
                    color: "#8fa2b8"
                    font.pixelSize: 12
                    lineHeight: 1.35
                    Layout.leftMargin: 12
                    Layout.bottomMargin: 8
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 86
                Layout.minimumHeight: 86
                color: "white"
                border.color: window.border
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 28
                    anchors.rightMargin: 28
                    Column {
                        spacing: 3
                        Label { text: window.pageLabel(appModel.page); color: window.textPrimary; font.pixelSize: 28; font.bold: true }
                        Label { visible: window.width >= 1180; text: qsTr("Vehicle diagnostics and live data"); color: window.textMuted; font.pixelSize: 14 }
                    }
                    Item { Layout.fillWidth: true }
                    Label {
                        visible: appModel.activeVehicleName.length > 0
                        text: appModel.activeVehicleName
                        color: appModel.connectionTransport === "Demo" ? "#c2410c" : window.textMuted
                        font.bold: appModel.connectionTransport === "Demo"
                        elide: Text.ElideRight
                        Layout.maximumWidth: 180
                    }
                    Button {
                        id: connectionPill
                        width: 132
                        height: 40
                        focusPolicy: Qt.StrongFocus
                        Accessible.name: appModel.connected ? qsTr("Disconnect vehicle") : qsTr("Connect using saved settings")
                        onClicked: appModel.quick_connect()
                        contentItem: Row {
                            anchors.centerIn: parent
                            spacing: 8
                            Rectangle { width: 10; height: 10; radius: 5; color: appModel.connected ? "#22a35a" : "#ef4444" }
                            Label { text: appModel.connectionStatus; color: appModel.connected ? "#17653b" : "#991b1b"; font.bold: true }
                        }
                        background: Rectangle {
                            radius: 12
                            color: appModel.connected ? "#dcf8e8" : "#fee2e2"
                            border.color: connectionPill.activeFocus ? window.blue : "transparent"
                        }
                        ToolTip.visible: connectionHover.hovered
                        ToolTip.text: appModel.connected ? qsTr("Disconnect") : qsTr("Connect using saved settings")
                        HoverHandler { id: connectionHover; cursorShape: Qt.PointingHandCursor }
                    }
                    Button { text: qsTr("Configure"); onClicked: appModel.open_settings("Connection") }
                }
            }

            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumHeight: 0
                sourceComponent: {
                    if (appModel.page === "Overview") return overviewPage
                    if (appModel.page === "Dashboard") return dashboardPage
                    if (appModel.page === "Graphs") return graphsPage
                    if (appModel.page === "Live Data") return liveDataPage
                    if (appModel.page === "Diagnostics") return diagnosticsPage
                    if (appModel.page === "Readiness") return readinessPage
                    if (appModel.page === "Freeze Frame") return freezeFramePage
                    if (appModel.page === "Vehicles") return vehiclesPage
                    if (appModel.page === "Sessions") return sessionsPage
                    if (appModel.page === "Settings") return settingsPage
                    return placeholderPage
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 58
                Layout.minimumHeight: 58
                color: "white"
                border.color: window.border
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 28
                    anchors.rightMargin: 28
                    spacing: 36
                    Label { text: qsTr("Protocol") + "  " + appModel.protocol; color: window.textMuted }
                    Label { visible: window.width >= 1160; text: qsTr("Adapter") + "  " + appModel.adapter; color: window.textMuted }
                    Label { visible: window.width >= 1280; text: qsTr("Port") + "  " + appModel.port; color: window.textMuted; elide: Text.ElideMiddle; Layout.maximumWidth: 260 }
                    Label { text: qsTr("VIN") + "  " + appModel.vin; color: window.textMuted }
                    Item { Layout.fillWidth: true }
                    Label { visible: window.width >= 1160; text: qsTr("Polling") + "  " + appModel.pollingStatus; color: window.textMuted }
                    Label { text: qsTr("Voltage") + "  " + appModel.voltage; color: window.textPrimary; font.bold: true }
                }
            }
        }
    }

    Component { id: overviewPage; OverviewPage {} }
    Component { id: dashboardPage; DashboardPage {} }
    Component { id: graphsPage; GraphsPage {} }
    Component { id: connectionPage; ConnectionPage {} }
    Component { id: liveDataPage; LiveDataPage {} }
    Component { id: diagnosticsPage; DiagnosticsPage {} }
    Component { id: readinessPage; ReadinessPage {} }
    Component { id: freezeFramePage; FreezeFramePage {} }
    Component { id: vehiclesPage; VehiclesPage {} }
    Component { id: sessionsPage; SessionsPage {} }
    Component { id: tracePage; TracePage {} }
    Component { id: settingsPage; SettingsPage {} }
    Component { id: aboutPage; AboutPage {} }
    Component {
        id: placeholderPage
        Item {
            Label {
                anchors.centerIn: parent
                text: window.pageLabel(appModel.page)
                color: "#64748b"
                font.pixelSize: 22
            }
        }
    }
}
