import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ScrollView {
    id: root
    property bool editing: false
    clip: true
    contentWidth: availableWidth
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
    ScrollBar.vertical.policy: ScrollBar.AsNeeded

    ColumnLayout {
        width: root.availableWidth
        spacing: 14

        RowLayout {
            Layout.fillWidth: true
            Layout.margins: 24
            Button { text: root.editing ? qsTr("Done") : qsTr("Edit Overview"); onClicked: root.editing = !root.editing }
            Button { id: addOverviewWidgetButton; text: qsTr("Add widget"); visible: root.editing; onClicked: addDialog.open() }
            Button { text: qsTr("Restore default"); visible: root.editing; onClicked: appModel.restore_overview() }
            CheckBox {
                visible: root.editing && appModel.vin !== "----"
                text: qsTr("Layout for this vehicle")
                checked: appModel.vehicleLayoutEnabled
                onToggled: appModel.set_vehicle_layout_enabled(checked)
            }
            Item { Layout.fillWidth: true }
            Label { text: appModel.vin === "----" ? "No vehicle identified" : appModel.vin; color: "#64748b" }
        }

        Flow {
            id: widgetFlow
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            spacing: 14

            Repeater {
                model: appModel.overviewWidgets
                delegate: Rectangle {
                    id: widgetCard
                    required property int index
                    required property var modelData
                    width: modelData.size === "wide" ? widgetFlow.width : (widgetFlow.width - widgetFlow.spacing) / 2
                    height: root.editing ? 226 : 190
                    radius: 16
                    color: "white"
                    border.color: semanticValue.activeFocus ? "#1858a8" : "#dce3ec"
                    border.width: semanticValue.activeFocus ? 2 : 1

                    AccessibleValueDisplay {
                        id: semanticValue
                        anchors.fill: parent
                        visible: !root.editing && modelData.type !== "shortcut"
                        accessibleRole: modelData.type === "graph" ? Accessible.Graphic : Accessible.StaticText
                        accessibleName: modelData.type === "graph"
                                        ? modelData.title
                                        : modelData.title + ", " + (modelData.value || "Unavailable")
                                          + (modelData.unit ? " " + modelData.unit : "")
                        accessibleDescription: modelData.type === "graph"
                                               ? "Current " + (modelData.value || "Unavailable")
                                                 + (modelData.unit ? " " + modelData.unit : "")
                                                 + (modelData.pid ? ". PID " + modelData.pid : "")
                                               : (modelData.pid ? "PID " + modelData.pid : "")
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 18
                        spacing: 8
                        RowLayout {
                            Layout.fillWidth: true
                            Label { Accessible.ignored: true; text: appModel.display_widget_title(modelData.id, modelData.title); color: "#172033"; font.pixelSize: 16; font.bold: true; Layout.fillWidth: true }
                            Label { Accessible.ignored: true; text: modelData.pid || modelData.type; color: "#64748b"; font.pixelSize: 11 }
                        }

                        Row {
                            visible: modelData.type === "pid"
                            spacing: 8
                            Label { Accessible.ignored: true; text: modelData.value; color: modelData.available ? "#172033" : "#94a3b8"; font.pixelSize: 38; font.bold: true }
                            Label { Accessible.ignored: true; anchors.baseline: parent.children[0].baseline; text: modelData.unit; color: "#64748b" }
                        }

                        ProgressBar {
                            Accessible.ignored: true
                            visible: modelData.type === "pid"
                            Layout.fillWidth: true
                            value: modelData.progress
                        }

                        Canvas {
                            id: compactGraph
                            Accessible.ignored: true
                            visible: modelData.type === "graph"
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            onWidthChanged: requestPaint()
                            onHeightChanged: requestPaint()
                            onPaint: {
                                const ctx = getContext("2d")
                                ctx.reset()
                                const points = appModel.graph_points(modelData.pid)
                                if (points.length < 2) return
                                let low = Math.min.apply(null, points)
                                let high = Math.max.apply(null, points)
                                if (high <= low) high = low + 1
                                ctx.strokeStyle = "#2878f0"
                                ctx.lineWidth = 3
                                ctx.beginPath()
                                for (let i = 0; i < points.length; ++i) {
                                    const x = i * width / Math.max(1, points.length - 1)
                                    const y = height - ((points[i] - low) / (high - low)) * height
                                    if (i === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
                                }
                                ctx.stroke()
                            }
                            Connections {
                                target: appModel
                                function onGraphSamplesChanged(pids) {
                                    if (compactGraph.visible && pids.indexOf(modelData.pid) !== -1) compactGraph.requestPaint()
                                }
                                function onGraphHistoryCleared() { if (compactGraph.visible) compactGraph.requestPaint() }
                            }
                        }

                        Label {
                            Accessible.ignored: true
                            visible: modelData.type !== "pid" && modelData.type !== "graph" && modelData.type !== "shortcut"
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            text: modelData.value || qsTr("Unavailable")
                            color: modelData.available ? "#172033" : "#94a3b8"
                            font.pixelSize: 28
                            font.bold: true
                            verticalAlignment: Text.AlignVCenter
                            elide: Text.ElideRight
                        }

                        Button {
                            visible: modelData.type === "shortcut"
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            text: qsTr("Open ") + modelData.value
                            onClicked: appModel.open_shortcut(modelData.value)
                        }

                        Item { Layout.fillHeight: true }
                        RowLayout {
                            visible: root.editing
                            Layout.fillWidth: true
                            Button { text: "←"; enabled: index > 0; onClicked: appModel.move_overview_widget(index, -1) }
                            Button { text: "→"; enabled: index + 1 < appModel.overviewWidgets.length; onClicked: appModel.move_overview_widget(index, 1) }
                            Button { text: modelData.size === "wide" ? qsTr("Make small") : qsTr("Make wide"); onClicked: appModel.toggle_overview_widget_size(index) }
                            Item { Layout.fillWidth: true }
                            Button { text: qsTr("Remove"); onClicked: appModel.remove_overview_widget(index) }
                        }
                    }
                }
            }
        }
        Item { Layout.preferredHeight: 24 }
    }

    AccessibleDialog {
        id: addDialog
        opener: addOverviewWidgetButton
        initialFocusItem: addWidgetList
        anchors.centerIn: Overlay.overlay
        width: 520
        height: 560
        modal: true
        title: qsTr("Add Overview widget")
        standardButtons: Dialog.Close
        AccessibleListView {
            id: addWidgetList
            accessibleName: qsTr("Available Overview widgets")
            anchors.fill: parent
            clip: true
            model: appModel.widgetCatalog
            onActiveFocusChanged: {
                if (activeFocus && count) {
                    currentIndex = Math.max(0, currentIndex)
                    Qt.callLater(function() {
                        if (currentItem) currentItem.forceActiveFocus(Qt.TabFocusReason)
                    })
                }
            }
            delegate: AccessibleListItem {
                required property var modelData
                width: ListView.view.width
                focus: ListView.isCurrentItem
                text: modelData.name + "  ·  " + modelData.pid
                accessibleName: modelData.name + (modelData.pid ? ", " + modelData.pid : "")
                onClicked: { appModel.add_overview_widget(modelData.pid); addDialog.close() }
            }
        }
    }
}
