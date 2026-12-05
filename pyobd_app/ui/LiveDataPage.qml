import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root
    spacing: 0

    readonly property string keyboardHint: qsTr("Up and Down: readings. Right and Left: selection and favorite. Space: toggle. Tab: leave the list.")

    function focusSearch() {
        if (root.visible) search.forceActiveFocus(Qt.ShortcutFocusReason)
    }

    // On entry, place the keyboard in the page rather than on an unnamed window.
    Component.onCompleted: Qt.callLater(root.focusSearch)
    Shortcut {
        sequence: "Ctrl+F"
        enabled: root.visible
        onActivated: root.focusSearch()
    }

    function spokenUnit(unit) {
        const known = {"%": qsTr("percent"), "C": qsTr("degrees Celsius"), "F": qsTr("degrees Fahrenheit"),
                       "rpm": qsTr("revolutions per minute"), "km/h": qsTr("kilometers per hour"),
                       "mph": qsTr("miles per hour"), "V": qsTr("volts"), "kPa": qsTr("kilopascals")}
        return known[unit] || unit.replace(/_/g, " ")
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 74
        Layout.minimumHeight: 74
        color: "#f3f6fa"
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            spacing: 12
            TextField {
                id: search
                objectName: "liveSensorSearch"
                Layout.fillWidth: true
                placeholderText: qsTr("Search by sensor name or PID")
                Accessible.name: qsTr("Search by sensor name or PID")
                onTextChanged: appModel.set_live_filter(text, favorites.checked)
            }
            CheckBox {
                id: favorites
                text: qsTr("Favorites only")
                onToggled: appModel.set_live_filter(search.text, checked)
            }
            Label { text: qsTr("%n selected", "", appModel.selectedLiveCount); color: "#64748b" }
            Button { text: qsTr("Clear"); enabled: appModel.selectedLiveCount > 0 && !appModel.recordingActive; onClicked: appModel.clear_live_selection() }
            Button {
                id: recordButton
                text: appModel.recordingActive ? qsTr("Stop recording") : qsTr("Record selected")
                Accessible.name: text
                enabled: appModel.recordingActive || appModel.selectedLiveCount > 0
                highlighted: appModel.recordingActive
                onClicked: appModel.recordingActive ? appModel.stop_recording() : recordingDialog.open()
            }
            Button { text: qsTr("Open recordings"); onClicked: appModel.open_app_link("recordings") }
            Button { text: qsTr("Add to graphs"); enabled: appModel.selectedLiveCount > 0; onClicked: appModel.add_selected_to_graphs() }
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.leftMargin: 20
        Layout.rightMargin: 20
        Layout.preferredHeight: 38
        Layout.minimumHeight: 38
        color: "#e7edf5"
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 18
            spacing: 12
            Item { Layout.preferredWidth: 34 }
            Item { Layout.preferredWidth: 38 }
            Label { text: qsTr("PID"); Layout.preferredWidth: 72; color: "#64748b"; font.bold: true }
            Label { text: qsTr("Sensor"); Layout.fillWidth: true; color: "#64748b"; font.bold: true }
            Label { text: qsTr("Value"); Layout.preferredWidth: 180; horizontalAlignment: Text.AlignRight; color: "#64748b"; font.bold: true }
        }
    }

    Label {
        Layout.fillWidth: true
        Layout.leftMargin: 20
        Layout.rightMargin: 20
        Layout.topMargin: 4
        Layout.bottomMargin: 4
        text: root.keyboardHint
        wrapMode: Text.Wrap
        color: "#475569"
    }

    ListView {
        id: liveList
        objectName: "liveDataList"
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 0
        Layout.leftMargin: 20
        Layout.rightMargin: 20
        Layout.bottomMargin: 16
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: appModel.liveDataModel
        activeFocusOnTab: true
        Accessible.role: Accessible.List
        Accessible.name: count ? qsTr("Live sensor readings") : qsTr("Live sensor readings, no results")
        Accessible.focusable: true
        Accessible.description: count ? root.keyboardHint : appModel.connected
            ? qsTr("No supported PIDs match this filter") : qsTr("Connect an adapter to view live data")

        function enterReading() {
            if (!activeFocus || !count) return
            if (currentIndex < 0) currentIndex = 0
            forceLayout()
            if (currentItem && !currentItem.activeFocus) {
                currentItem.focusReading()
                revealCurrent()
            }
        }

        // The view can become focused while its asynchronous model is still
        // being populated. Hand Tab focus to the first real reading once ready.
        onActiveFocusChanged: if (activeFocus) Qt.callLater(enterReading)
        onCountChanged: if (activeFocus) Qt.callLater(enterReading)
        onCurrentItemChanged: if (activeFocus) Qt.callLater(enterReading)

        function moveTo(index) {
            if (!count) return
            currentIndex = Math.max(0, Math.min(index, count - 1))
            if (currentItem) currentItem.focusReading()
            revealCurrent()
        }

        function revealCurrent() {
            if (!activeFocus || currentIndex < 0) return
            forceLayout()
            positionViewAtIndex(currentIndex, ListView.Contain)
        }
        ScrollBar.vertical: ScrollBar {
            policy: ScrollBar.AlwaysOn
            width: 12
            contentItem: Rectangle { radius: 4; color: "#94a3b8" }
            background: Rectangle { color: "#e2e8f0" }
        }

        delegate: FocusScope {
            id: row
            required property int index
            required property string pid
            required property string sensorName
            required property string readingValue
            required property string unit
            required property bool favorite
            required property bool selected
            readonly property string sensorLabel: sensorName + ", PID " + pid
            width: liveList.width
            height: 62
            focus: ListView.isCurrentItem

            function focusReading() { reading.forceActiveFocus(Qt.TabFocusReason) }

            Keys.onUpPressed: liveList.moveTo(index - 1)
            Keys.onDownPressed: liveList.moveTo(index + 1)
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Home || event.key === Qt.Key_End) {
                    liveList.moveTo(event.key === Qt.Key_Home ? 0 : liveList.count - 1)
                    event.accepted = true
                }
            }

            Rectangle {
                anchors.fill: parent
                color: row.index % 2 ? "#f8fafc" : "white"
                border.color: row.activeFocus ? "#1858a8" : "#e8edf4"
                border.width: row.activeFocus ? 2 : 1
            }
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 18
                spacing: 12
                CheckBox {
                    id: selection
                    Layout.preferredWidth: 34
                    focusPolicy: Qt.ClickFocus
                    Accessible.role: Accessible.CheckBox
                    Accessible.name: qsTr("Select %1").arg(row.sensorLabel)
                    Accessible.checkable: true
                    Accessible.checked: checked
                    Accessible.focused: activeFocus
                    Keys.onLeftPressed: row.focusReading()
                    Keys.onRightPressed: star.forceActiveFocus(Qt.TabFocusReason)
                    checked: row.selected
                    enabled: !appModel.recordingActive
                    onClicked: appModel.toggle_live_selection(row.pid)
                }
                Button {
                    id: star
                    Layout.preferredWidth: 38
                    Layout.preferredHeight: 38
                    focusPolicy: Qt.ClickFocus
                    Accessible.role: Accessible.CheckBox
                    Accessible.name: qsTr("Favorite %1").arg(row.sensorLabel)
                    checkable: true
                    checked: row.favorite
                    Accessible.checkable: true
                    Accessible.checked: checked
                    Accessible.focused: activeFocus
                    Accessible.onToggleAction: toggleFavorite()
                    function toggleFavorite() {
                        appModel.toggle_favorite(row.pid)
                        // The focused row can move to or from the favorites section.
                        // Wait for ListView's move before scrolling its new index into view.
                        Qt.callLater(liveList.revealCurrent)
                    }
                    Keys.onLeftPressed: selection.enabled
                        ? selection.forceActiveFocus(Qt.TabFocusReason) : row.focusReading()
                    text: row.favorite ? "★" : "☆"
                    flat: true
                    onClicked: toggleFavorite()
                }
                Label {
                    Accessible.ignored: true
                    Layout.preferredWidth: 72
                    text: row.pid
                    color: "#64748b"
                }
                Label {
                    id: reading
                    objectName: "liveSensorReading"
                    focus: true
                    Accessible.role: Accessible.ListItem
                    Accessible.name: row.sensorLabel
                    Accessible.description: row.readingValue === "---" || !row.readingValue
                        ? "No reading yet"
                        : "Value: " + row.readingValue + (row.unit.length ? " " + root.spokenUnit(row.unit) : "")
                    Accessible.focusable: true
                    Accessible.focused: activeFocus
                    Keys.onRightPressed: selection.enabled
                        ? selection.forceActiveFocus(Qt.TabFocusReason) : star.forceActiveFocus(Qt.TabFocusReason)
                    Layout.fillWidth: true
                    text: row.sensorName
                    color: "#172033"
                    font.bold: true
                    elide: Text.ElideRight
                }
                Label {
                    Accessible.ignored: true
                    Layout.preferredWidth: 180
                    text: row.readingValue + (row.unit.length ? " " + row.unit : "")
                    horizontalAlignment: Text.AlignRight
                    color: "#172033"
                    font.pixelSize: 17
                    font.bold: true
                }
            }
        }

        Label {
            anchors.centerIn: parent
            visible: liveList.count === 0
            text: appModel.connected ? qsTr("No supported PIDs match this filter") : qsTr("Connect an adapter to view live data")
            color: "#64748b"
            font.pixelSize: 16
        }
    }

    AccessibleDialog {
        id: recordingDialog
        opener: recordButton
        initialFocusItem: recordingName
        anchors.centerIn: Overlay.overlay
        width: 440
        modal: true
        title: qsTr("New live-data recording")
        onOpened: {
            for (const action of [Dialog.Save, Dialog.Cancel]) {
                const button = standardButton(action)
                if (button) button.Accessible.name = button.text
            }
            recordingName.forceActiveFocus(Qt.TabFocusReason)
        }
        standardButtons: Dialog.Save | Dialog.Cancel
        onAccepted: appModel.start_recording(recordingName.text)
        ColumnLayout {
            anchors.fill: parent
            Label { id: recordingNameLabel; text: qsTr("Recording name"); font.bold: true; Accessible.ignored: true }
            AccessibleTextField {
                id: recordingName
                accessibleName: recordingNameLabel.text
                accessibleDescription: recordingDialog.title
                Layout.fillWidth: true
                text: qsTr("Live Data Session")
                selectByMouse: true
            }
            Label { text: qsTr("%n PID(s) will be recorded to CSV", "", appModel.selectedLiveCount); color: "#64748b" }
        }
    }

    Label {
        visible: appModel.recordingStatus.length > 0
        text: appModel.recordingStatus
        color: "#64748b"
        Layout.leftMargin: 20
        Layout.bottomMargin: 8
    }
}
