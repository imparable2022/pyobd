import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts

ColumnLayout {
    id: root
    property bool editing: false
    property string selectedWidgetId: ""
    spacing: 0

    function colourValue(name) {
        const colours = {
            blue: "#2563eb", green: "#16a34a", orange: "#d97706",
            red: "#dc2626", purple: "#7e22ce", cyan: "#0891b2"
        }
        return colours[name] || colours.blue
    }

    function catalogIndex(pid) {
        const catalog = appModel.dashboardCatalog
        for (let index = 0; index < catalog.length; ++index)
            if (catalog[index].pid === pid) return index
        return 0
    }

    function openProperties(card, opener) {
        propertiesDialog.opener = opener
        selectedWidgetId = card.widgetId
        mainPidChoice.currentIndex = catalogIndex(card.pid)
        centerPidChoice.currentIndex = catalogIndex(card.centerPid || card.pid)
        sameCenterPid.checked = !card.centerPid
        titleField.text = card.title
        displayChoice.currentIndex = displayChoice.indexOfValue(card.style)
        shapeChoice.currentIndex = shapeChoice.indexOfValue(card.shape)
        colourChoice.currentIndex = colourChoice.indexOfValue(card.colour)
        minimumField.text = card.minimum.toString()
        maximumField.text = card.maximum.toString()
        divisionsSpin.value = card.divisions
        widthSpin.value = Math.round(card.width)
        heightSpin.value = Math.round(card.height)
        propertiesDialog.open()
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: root.editing ? 108 : 64
        Layout.minimumHeight: root.editing ? 108 : 64
        color: "#f3f6fa"
        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            anchors.topMargin: 10
            anchors.bottomMargin: 10
            spacing: 6
            RowLayout {
                Layout.fillWidth: true
                AccessibleComboBox {
                    accessibleName: qsTr("Dashboard")
                    Layout.preferredWidth: 210
                    model: appModel.dashboardNames
                    currentIndex: Math.max(0, appModel.dashboardNames.indexOf(appModel.currentDashboard))
                    onActivated: appModel.select_dashboard(currentText)
                }
                Button { id: newDashboardButton; text: qsTr("New"); onClicked: newDashboardDialog.open() }
                Button { id: renameDashboardButton; text: qsTr("Rename"); onClicked: { renameDashboardName.text = appModel.currentDashboard; renameDashboardDialog.open() } }
                Button { id: deleteDashboardButton; text: qsTr("Delete"); enabled: appModel.dashboardNames.length > 1; onClicked: deleteDashboardDialog.open() }
                Button { text: root.editing ? qsTr("Done") : qsTr("Edit Dashboard"); onClicked: root.editing = !root.editing }
                Item { Layout.fillWidth: true }
                Label { text: appModel.dashboardMessage; color: "#64748b"; elide: Text.ElideRight }
            }
            RowLayout {
                visible: root.editing
                Layout.fillWidth: true
                Button { id: addGaugeButton; text: qsTr("Add gauge"); onClicked: addDialog.open() }
                Button { id: clearDashboardButton; text: qsTr("Clear all"); enabled: appModel.dashboardWidgets.length > 0; onClicked: clearDashboardDialog.open() }
                Button { text: qsTr("Import"); onClicked: importDialog.open() }
                Button { text: qsTr("Export"); onClicked: exportDialog.open() }
                Button { text: qsTr("Restore"); onClicked: appModel.restore_dashboard() }
                Item { Layout.fillWidth: true }
                Label { text: qsTr("Drag to move · use the blue corner to resize"); color: "#64748b" }
            }
        }
    }

    Flickable {
        id: viewport
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 0
        contentWidth: Math.max(width, 1800)
        contentHeight: Math.max(height, 1100)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.horizontal: ScrollBar { policy: ScrollBar.AlwaysOn }
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AlwaysOn }

        Item {
            id: board
            width: viewport.contentWidth
            height: viewport.contentHeight

            Repeater {
                model: appModel.dashboardModel
                delegate: Rectangle {
                    id: card
                    required property string widgetId
                    required property string pid
                    required property string centerPid
                    required property string title
                    required property string style
                    required property string shape
                    required property string colour
                    required property real minimum
                    required property real maximum
                    required property int divisions
                    required property real xPosition
                    required property real yPosition
                    required property real widgetWidth
                    required property real widgetHeight
                    required property int layerValue
                    required property string readingValue
                    required property string centerReadingValue
                    required property string unit
                    required property string centerUnit
                    required property real numericValue
                    required property bool locked
                    required property string lockReason
                    readonly property color accent: root.colourValue(colour)

                    x: xPosition
                    y: yPosition
                    width: widgetWidth
                    height: widgetHeight
                    z: layerValue
                    radius: shape === "circle" && !root.editing
                            ? Math.min(width, height) / 2
                            : (shape === "rectangle" ? 0 : 18)
                    color: "white"
                    border.width: root.editing || semanticValue.activeFocus ? 2 : 1
                    border.color: root.editing ? accent : (semanticValue.activeFocus ? "#1858a8" : "#dce3ec")

                    AccessibleValueDisplay {
                        id: semanticValue
                        anchors.fill: parent
                        visible: !root.editing
                        accessibleName: card.locked
                                        ? card.title + ", locked"
                                        : card.title + ", " + card.readingValue
                                          + (card.unit ? " " + card.unit : "")
                        accessibleDescription: card.locked
                                               ? card.lockReason
                                               : "PID " + card.pid
                                                 + (card.centerPid
                                                    ? ". Center " + card.centerReadingValue
                                                      + (card.centerUnit ? " " + card.centerUnit : "")
                                                      + ", PID " + card.centerPid
                                                    : "")
                    }

                    DragHandler {
                        target: card
                        enabled: root.editing
                        xAxis.minimum: 0
                        xAxis.maximum: board.width - card.width
                        yAxis.minimum: 0
                        yAxis.maximum: board.height - card.height
                        onActiveChanged: if (!active) appModel.move_dashboard_widget(card.widgetId, card.x, card.y)
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        anchors.topMargin: 14
                        anchors.bottomMargin: 14
                        spacing: 6
                        RowLayout {
                            visible: card.shape !== "circle" || root.editing
                            Layout.fillWidth: true
                            Label {
                                Accessible.ignored: true
                                visible: card.shape !== "circle"
                                text: appModel.display_widget_title(card.widgetId, card.title)
                                font.bold: true
                                color: "#172033"
                                Layout.fillWidth: true
                                Layout.minimumWidth: 0
                                maximumLineCount: 1
                                wrapMode: Text.NoWrap
                                elide: Text.ElideRight
                                clip: true
                            }
                            Label { Accessible.ignored: true; visible: card.shape !== "circle"; text: card.pid; color: "#64748b"; font.pixelSize: 11 }
                            Item { visible: card.shape === "circle"; Layout.fillWidth: true }
                            ToolButton {
                                visible: root.editing
                                text: qsTr("Edit")
                                Layout.preferredWidth: 52
                                ToolTip.visible: hovered
                                ToolTip.text: qsTr("Gauge properties")
                                onClicked: root.openProperties(card, this)
                            }
                            ToolButton {
                                visible: root.editing
                                text: "×"
                                Layout.preferredWidth: 34
                                ToolTip.visible: hovered
                                ToolTip.text: qsTr("Delete gauge")
                                onClicked: appModel.remove_dashboard_widget(card.widgetId)
                            }
                        }

                        DashboardGauge {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            visible: card.style !== "digital"
                            gaugeValue: card.numericValue
                            minimum: card.minimum
                            maximum: card.maximum
                            divisions: card.divisions
                            showDigital: card.style === "combined"
                            displayValue: card.centerReadingValue
                            unit: card.centerUnit
                            accent: card.accent
                        }

                        Column {
                            visible: card.style === "digital"
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.alignment: Qt.AlignCenter
                            Label { Accessible.ignored: true; anchors.horizontalCenter: parent.horizontalCenter; text: card.readingValue; font.pixelSize: 44; font.bold: true; color: "#172033" }
                            Label { Accessible.ignored: true; anchors.horizontalCenter: parent.horizontalCenter; text: card.unit; color: "#64748b"; font.pixelSize: 16 }
                        }

                    }

                    Label {
                        Accessible.ignored: true
                        visible: card.shape === "circle"
                        width: card.width * 0.62
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 20
                        text: appModel.display_widget_title(card.widgetId, card.title)
                        font.bold: true
                        color: "#172033"
                        horizontalAlignment: Text.AlignHCenter
                        maximumLineCount: 1
                        wrapMode: Text.NoWrap
                        elide: Text.ElideRight
                        clip: true
                    }

                    Rectangle {
                        anchors.fill: parent
                        visible: card.locked && !root.editing
                        radius: card.radius
                        color: "#f8fafc"
                        border.width: 1
                        border.color: "#dce3ec"
                        Column {
                            anchors.centerIn: parent
                            width: Math.max(120, parent.width - 40)
                            spacing: 8
                            Label {
                                Accessible.ignored: true
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: qsTr("Locked")
                                font.pixelSize: 18
                                font.bold: true
                            }
                            Label {
                                Accessible.ignored: true
                                width: parent.width
                                text: appModel.display_widget_title(card.widgetId, card.title)
                                font.bold: true
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                            }
                            Label {
                                Accessible.ignored: true
                                width: parent.width
                                text: card.lockReason
                                color: "#64748b"
                                wrapMode: Text.WordWrap
                                horizontalAlignment: Text.AlignHCenter
                            }
                        }
                    }

                    Rectangle {
                        id: rightResizeHandle
                        visible: root.editing && card.shape !== "circle"
                        width: 10
                        height: parent.height - 28
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        color: "transparent"
                        property real startWidth
                        property real startHeight
                        HoverHandler { cursorShape: Qt.SizeHorCursor }
                        DragHandler {
                            target: null
                            onActiveChanged: {
                                if (active) {
                                    rightResizeHandle.startWidth = card.width
                                    rightResizeHandle.startHeight = card.height
                                } else {
                                    appModel.set_dashboard_geometry(card.widgetId, card.x, card.y, card.width, card.height)
                                }
                            }
                            onActiveTranslationChanged: {
                                const minimum = card.style === "digital" ? 120 : 240
                                const size = Math.max(minimum, rightResizeHandle.startWidth + activeTranslation.x)
                                card.width = size
                            }
                        }
                    }

                    Rectangle {
                        id: bottomResizeHandle
                        visible: root.editing && card.shape !== "circle"
                        width: parent.width - 28
                        height: 10
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        color: "transparent"
                        property real startWidth
                        property real startHeight
                        HoverHandler { cursorShape: Qt.SizeVerCursor }
                        DragHandler {
                            target: null
                            onActiveChanged: {
                                if (active) {
                                    bottomResizeHandle.startWidth = card.width
                                    bottomResizeHandle.startHeight = card.height
                                } else {
                                    appModel.set_dashboard_geometry(card.widgetId, card.x, card.y, card.width, card.height)
                                }
                            }
                            onActiveTranslationChanged: {
                                const minimum = card.style === "digital" ? 100 : 240
                                const size = Math.max(minimum, bottomResizeHandle.startHeight + activeTranslation.y)
                                card.height = size
                            }
                        }
                    }

                    Rectangle {
                        id: cornerResizeHandle
                        visible: root.editing
                        width: 18
                        height: 18
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        radius: 5
                        color: card.accent
                        property real startWidth
                        property real startHeight
                        HoverHandler { cursorShape: Qt.SizeFDiagCursor }
                        DragHandler {
                            target: null
                            onActiveChanged: {
                                if (active) {
                                    cornerResizeHandle.startWidth = card.width
                                    cornerResizeHandle.startHeight = card.height
                                } else {
                                    appModel.set_dashboard_geometry(card.widgetId, card.x, card.y, card.width, card.height)
                                }
                            }
                            onActiveTranslationChanged: {
                                if (card.shape === "circle") {
                                    const delta = Math.abs(activeTranslation.x) >= Math.abs(activeTranslation.y) ? activeTranslation.x : activeTranslation.y
                                    const minimum = card.style === "digital" ? 120 : 240
                                    const size = Math.max(minimum, cornerResizeHandle.startWidth + delta)
                                    card.width = size
                                    card.height = size
                                } else {
                                    card.width = Math.max(card.style === "digital" ? 120 : 240, cornerResizeHandle.startWidth + activeTranslation.x)
                                    card.height = Math.max(card.style === "digital" ? 100 : 240, cornerResizeHandle.startHeight + activeTranslation.y)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    AccessibleDialog {
        id: newDashboardDialog
        opener: newDashboardButton
        initialFocusItem: newDashboardName
        anchors.centerIn: Overlay.overlay
        width: 420
        title: qsTr("New dashboard")
        modal: true
        standardButtons: Dialog.Save | Dialog.Cancel
        onAccepted: appModel.create_dashboard(newDashboardName.text)
        AccessibleTextField { id: newDashboardName; accessibleName: placeholderText; width: 360; placeholderText: qsTr("Dashboard name") }
    }

    AccessibleDialog {
        id: renameDashboardDialog
        opener: renameDashboardButton
        initialFocusItem: renameDashboardName
        anchors.centerIn: Overlay.overlay
        width: 420
        title: qsTr("Rename dashboard")
        modal: true
        standardButtons: Dialog.Save | Dialog.Cancel
        onAccepted: appModel.rename_dashboard(renameDashboardName.text)
        AccessibleTextField { id: renameDashboardName; accessibleName: qsTr("Dashboard name"); width: 360 }
    }

    AccessibleDialog {
        id: deleteDashboardDialog
        opener: deleteDashboardButton
        initialStandardButton: Dialog.No
        anchors.centerIn: Overlay.overlay
        title: qsTr("Delete dashboard?")
        modal: true
        standardButtons: Dialog.Yes | Dialog.No
        onAccepted: appModel.delete_dashboard()
        Label { text: qsTr("Delete “%1”?").arg(appModel.currentDashboard) }
    }

    AccessibleDialog {
        id: clearDashboardDialog
        opener: clearDashboardButton
        initialStandardButton: Dialog.No
        anchors.centerIn: Overlay.overlay
        title: qsTr("Clear dashboard?")
        modal: true
        standardButtons: Dialog.Yes | Dialog.No
        onAccepted: appModel.clear_dashboard()
        Label { text: qsTr("Remove every gauge from “%1”?").arg(appModel.currentDashboard) }
    }

    AccessibleDialog {
        id: propertiesDialog
        initialFocusItem: mainPidChoice
        property bool cancelled: false
        property bool saved: false

        function saveChanges() {
            const pid = mainPidChoice.currentValue || "010C"
            const centerPid = sameCenterPid.checked ? "" : (centerPidChoice.currentValue || pid)
            appModel.update_dashboard_properties(
                root.selectedWidgetId, pid, centerPid, titleField.text,
                displayChoice.currentValue, shapeChoice.currentValue,
                colourChoice.currentValue, minimumField.text,
                maximumField.text, divisionsSpin.value
            )
            appModel.resize_dashboard_widget(root.selectedWidgetId, widthSpin.value, heightSpin.value)
            saved = true
        }

        anchors.centerIn: Overlay.overlay
        width: 560
        height: 650
        modal: true
        title: qsTr("Gauge properties")
        standardButtons: Dialog.Save | Dialog.Cancel
        onOpened: { cancelled = false; saved = false }
        onAccepted: saveChanges()
        onRejected: cancelled = true
        onClosed: if (!cancelled && !saved) saveChanges()

        GridLayout {
            anchors.fill: parent
            columns: 2
            rowSpacing: 10
            columnSpacing: 12

            Label { text: qsTr("Main PID") }
            AccessibleComboBox { id: mainPidChoice; accessibleName: qsTr("Main PID"); Layout.fillWidth: true; model: appModel.dashboardCatalog; textRole: "name"; valueRole: "pid" }
            Label { text: qsTr("Widget name") }
            AccessibleTextField { id: titleField; accessibleName: qsTr("Widget name"); Layout.fillWidth: true }
            Label { text: qsTr("Display") }
            AccessibleComboBox { id: displayChoice; accessibleName: qsTr("Display"); Layout.fillWidth: true; model: [{key: "digital", label: qsTr("Digital")}, {key: "dial", label: qsTr("Dial")}, {key: "combined", label: qsTr("Combined")}]; textRole: "label"; valueRole: "key" }
            Label { text: qsTr("Center PID"); visible: displayChoice.currentValue === "combined" }
            ColumnLayout {
                visible: displayChoice.currentValue === "combined"
                Layout.fillWidth: true
                CheckBox { id: sameCenterPid; text: qsTr("Same as main PID") }
                AccessibleComboBox { id: centerPidChoice; accessibleName: qsTr("Center PID"); enabled: !sameCenterPid.checked; Layout.fillWidth: true; model: appModel.dashboardCatalog; textRole: "name"; valueRole: "pid" }
            }
            Label { text: qsTr("Shape") }
            AccessibleComboBox { id: shapeChoice; accessibleName: qsTr("Shape"); Layout.fillWidth: true; model: [{key: "rounded", label: qsTr("Rounded")}, {key: "circle", label: qsTr("Circle")}, {key: "rectangle", label: qsTr("Rectangle")}]; textRole: "label"; valueRole: "key" }
            Label { text: qsTr("Colour") }
            AccessibleComboBox { id: colourChoice; accessibleName: qsTr("Colour"); Layout.fillWidth: true; model: [{key: "blue", label: qsTr("Blue")}, {key: "green", label: qsTr("Green")}, {key: "orange", label: qsTr("Orange")}, {key: "red", label: qsTr("Red")}, {key: "purple", label: qsTr("Purple")}, {key: "cyan", label: qsTr("Cyan")}]; textRole: "label"; valueRole: "key" }
            Label { text: qsTr("Width") }
            AccessibleSpinBox { id: widthSpin; accessibleName: qsTr("Width"); Layout.fillWidth: true; from: displayChoice.currentValue === "digital" ? 120 : 240; to: 800; editable: true }
            Label { text: qsTr("Height") }
            AccessibleSpinBox { id: heightSpin; accessibleName: qsTr("Height"); Layout.fillWidth: true; from: displayChoice.currentValue === "digital" ? 100 : 240; to: 600; editable: true }
            Label { text: qsTr("Dial minimum"); visible: displayChoice.currentValue !== "digital" }
            AccessibleTextField { id: minimumField; accessibleName: qsTr("Dial minimum"); visible: displayChoice.currentValue !== "digital"; Layout.fillWidth: true }
            Label { text: qsTr("Dial maximum"); visible: displayChoice.currentValue !== "digital" }
            AccessibleTextField { id: maximumField; accessibleName: qsTr("Dial maximum"); visible: displayChoice.currentValue !== "digital"; Layout.fillWidth: true }
            Label { text: qsTr("Dial divisions"); visible: displayChoice.currentValue !== "digital" }
            AccessibleSpinBox { id: divisionsSpin; accessibleName: qsTr("Dial divisions"); visible: displayChoice.currentValue !== "digital"; Layout.fillWidth: true; from: 2; to: 20; editable: true }

            RowLayout {
                Layout.columnSpan: 2
                Layout.fillWidth: true
                Button { text: qsTr("Send to back"); onClicked: appModel.set_dashboard_layer_edge(root.selectedWidgetId, false) }
                Button { text: qsTr("Bring to front"); onClicked: appModel.set_dashboard_layer_edge(root.selectedWidgetId, true) }
                Item { Layout.fillWidth: true }
                Button {
                    text: qsTr("Delete gauge")
                    onClicked: {
                        appModel.remove_dashboard_widget(root.selectedWidgetId)
                        propertiesDialog.close()
                    }
                }
            }
        }
    }

    AccessibleDialog {
        id: addDialog
        opener: addGaugeButton
        initialFocusItem: addGaugeList
        anchors.centerIn: Overlay.overlay
        width: 520
        height: 560
        modal: true
        title: qsTr("Add dashboard gauge")
        standardButtons: Dialog.Close
        AccessibleListView {
            id: addGaugeList
            accessibleName: qsTr("Available dashboard gauges")
            anchors.fill: parent
            model: appModel.dashboardCatalog
            onActiveFocusChanged: {
                if (activeFocus && count) {
                    currentIndex = Math.max(0, currentIndex)
                    Qt.callLater(function() {
                        if (currentItem) currentItem.forceActiveFocus(Qt.TabFocusReason)
                    })
                }
            }
            clip: true
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AlwaysOn }
            delegate: AccessibleListItem {
                required property var modelData
                width: ListView.view.width
                focus: ListView.isCurrentItem
                text: modelData.name + "  ·  " + modelData.pid
                accessibleName: modelData.name + ", PID " + modelData.pid
                onClicked: { appModel.add_dashboard_widget(modelData.pid); addDialog.close() }
            }
        }
    }

    FileDialog {
        id: importDialog
        title: qsTr("Import dashboard")
        fileMode: FileDialog.OpenFile
        nameFilters: [qsTr("pyOBD Dashboard (*.pyOBD)")]
        onAccepted: appModel.import_dashboard(selectedFile.toString())
    }
    FileDialog {
        id: exportDialog
        title: qsTr("Export dashboard")
        fileMode: FileDialog.SaveFile
        defaultSuffix: "pyOBD"
        nameFilters: [qsTr("pyOBD Dashboard (*.pyOBD)")]
        onAccepted: appModel.export_dashboard(selectedFile.toString())
    }
}
