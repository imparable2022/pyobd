import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root
    readonly property var graphPids: appModel.graphPids
    property bool paused: false
    property bool combinedView: false
    readonly property string viewMode: appModel.graphViewMode
    readonly property bool showGraphs: viewMode !== "table"
    readonly property bool showTable: viewMode !== "graphs"
    property int summaryRevision: 0
    property string samplePid: ""
    property var sampleRows: []
    readonly property int windowSeconds: timeWindow.currentValue || 0
    readonly property var graphColours: ["#2878f0", "#16a34a", "#d97706", "#7e22ce", "#0891b2", "#dc2626"]
    spacing: 0

    Label { id: fontProbe; visible: false }

    function addGraph(pid) {
        appModel.add_graph_pid(pid)
    }

    function removeGraph(index) {
        appModel.remove_graph_pid(index)
    }

    function pidName(pid) {
        const catalog = appModel.dashboardCatalog
        for (let index = 0; index < catalog.length; ++index)
            if (catalog[index].pid === pid) return catalog[index].name
        return pid
    }

    function spokenUnit(unit) {
        const raw = String(unit || "")
        const normalized = raw.toLowerCase().replace(/°/g, "").replace(/_/g, " ").trim()
        const known = {
            "%": qsTr("percent"), "percent": qsTr("percent"),
            "c": qsTr("degrees Celsius"), "degree celsius": qsTr("degrees Celsius"),
            "f": qsTr("degrees Fahrenheit"), "degree fahrenheit": qsTr("degrees Fahrenheit"),
            "rpm": qsTr("revolutions per minute"),
            "km/h": qsTr("kilometers per hour"), "kph": qsTr("kilometers per hour"),
            "kilometer / hour": qsTr("kilometers per hour"), "kilometer/hour": qsTr("kilometers per hour"),
            "mph": qsTr("miles per hour"), "mile / hour": qsTr("miles per hour"), "mile/hour": qsTr("miles per hour"),
            "v": qsTr("volts"), "volt": qsTr("volts"), "volts": qsTr("volts"),
            "kpa": qsTr("kilopascals"), "kilopascal": qsTr("kilopascals"),
            "pa": qsTr("pascals"), "pascal": qsTr("pascals"),
            "psi": qsTr("pounds per square inch"),
            "g/s": qsTr("grams per second"), "gram / second": qsTr("grams per second"),
            "gram/second": qsTr("grams per second"),
            "l/h": qsTr("liters per hour"), "liter / hour": qsTr("liters per hour"),
            "nm": qsTr("newton meters")
        }
        return known[raw] || known[normalized] || raw.replace(/_/g, " ")
    }

    function spokenMeasure(value, unit) {
        if (value === undefined || value === null || String(value).length === 0 || String(value) === "---")
            return qsTr("not available")
        const spoken = root.spokenUnit(unit)
        return String(value) + (spoken.length ? " " + spoken : "")
    }

    function visualMeasure(value, unit) {
        if (value === undefined || value === null || String(value).length === 0)
            return "---"
        return String(value) + (unit ? " " + unit : "")
    }

    function summaryDescription(summary) {
        if (!summary) return qsTr("No data available")
        if (!summary.sampleCount)
            return qsTr("Current %1. No samples in the selected time range.")
                    .arg(root.spokenMeasure(summary.current, summary.unit))
        return qsTr("Current %1. Minimum %2. Average %3. Maximum %4. %n sample(s).", "", summary.sampleCount)
                .arg(root.spokenMeasure(summary.current, summary.unit))
                .arg(root.spokenMeasure(summary.minimum, summary.unit))
                .arg(root.spokenMeasure(summary.average, summary.unit))
                .arg(root.spokenMeasure(summary.maximum, summary.unit))
    }

    function openSamples(pid, opener) {
        samplesDialog.opener = opener
        samplePid = pid
        sampleRows = appModel.graph_sample_rows(pid, windowSeconds)
        samplesDialog.open()
    }

    onPausedChanged: if (!paused) summaryRevision++

    Connections {
        target: appModel
        function onGraphSamplesChanged(pids) {
            if (!root.paused) root.summaryRevision++
        }
        function onGraphHistoryCleared() { root.summaryRevision++ }
        function onGraphSelectionChanged() { root.summaryRevision++ }
    }

    function drawAxes(ctx, width, height, span, scale, relative, unit) {
        const plot = {left: Math.min(76, width / 3), top: 12, right: width - 10, bottom: Math.max(12, height - 26)}
        plot.width = Math.max(0, plot.right - plot.left)
        plot.height = plot.bottom - plot.top
        ctx.strokeStyle = "#e2e8f0"
        ctx.lineWidth = 1
        ctx.fillStyle = "#64748b"
        ctx.font = "12px \"" + fontProbe.font.family + "\""
        ctx.beginPath()
        for (let tick = 0; tick <= 4; ++tick) {
            const fraction = tick / 4
            const y = plot.bottom - fraction * plot.height
            const x = plot.left + fraction * plot.width
            ctx.moveTo(plot.left, y)
            ctx.lineTo(plot.right, y)
            ctx.moveTo(x, plot.top)
            ctx.lineTo(x, plot.bottom)
            if (scale) {
                ctx.textAlign = "right"
                const value = scale.low + fraction * (scale.high - scale.low)
                const suffix = relative ? "%" : unit ? " " + unit : ""
                ctx.fillText(String(Number(value.toPrecision(5))) + suffix, plot.left - 6, y + 4, plot.left - 8)
            }
            if (span > 0) {
                ctx.textAlign = tick === 0 ? "left" : tick === 4 ? "right" : "center"
                const decimals = span < 4 ? 2 : span % 4 !== 0 ? 1 : 0
                ctx.fillText(String(Number((span * fraction).toFixed(decimals))) + " s", x, plot.bottom + 18)
            }
        }
        ctx.stroke()
        ctx.strokeStyle = "#94a3b8"
        ctx.beginPath()
        ctx.moveTo(plot.left, plot.top)
        ctx.lineTo(plot.left, plot.bottom)
        ctx.lineTo(plot.right, plot.bottom)
        ctx.stroke()
        return plot
    }

    function seriesScale(samples, start) {
        let first = 0
        while (first < samples.length && samples[first][0] < start) ++first
        if (first === samples.length) return null
        let low = samples[first][1]
        let high = low
        for (let index = first + 1; index < samples.length; ++index) {
            low = Math.min(low, samples[index][1])
            high = Math.max(high, samples[index][1])
        }
        if (high === low) {
            const padding = Math.max(Math.abs(low) * 0.01, 0.5)
            low -= padding
            high += padding
        }
        return {low: low, high: high, first: first}
    }

    function drawSeries(ctx, samples, plot, start, span, scale, colour) {
        ctx.strokeStyle = colour
        ctx.fillStyle = colour
        ctx.lineWidth = 2
        ctx.beginPath()
        for (let index = scale.first; index < samples.length; ++index) {
            const sample = samples[index]
            const x = span > 0 ? plot.left + (sample[0] - start) / span * plot.width : plot.right
            const y = plot.bottom - (sample[1] - scale.low) / (scale.high - scale.low) * plot.height
            if (samples.length - scale.first === 1) {
                ctx.arc(x, y, 2.5, 0, 2 * Math.PI)
                ctx.fill()
                return
            }
            if (index === scale.first) ctx.moveTo(x, y); else ctx.lineTo(x, y)
        }
        ctx.stroke()
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 154
        Layout.minimumHeight: 154
        color: "#f3f6fa"
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            RowLayout {
                Layout.fillWidth: true
                Label { text: qsTr("Add live graph"); font.bold: true; color: "#172033" }
                AccessibleComboBox {
                    id: pidSelector
                    accessibleName: qsTr("Sensor to graph")
                    Layout.preferredWidth: 320
                    model: appModel.dashboardCatalog
                    textRole: "name"
                    valueRole: "pid"
                }
                Button { text: qsTr("Add"); onClicked: root.addGraph(pidSelector.currentValue) }
                Button {
                    text: root.paused ? qsTr("Resume") : qsTr("Pause")
                    enabled: root.graphPids.length > 0
                    onClicked: root.paused = !root.paused
                }
                Button {
                    text: root.combinedView ? qsTr("Separate graphs") : qsTr("Combined graph")
                    visible: root.showGraphs
                    enabled: root.graphPids.length > 1
                    onClicked: root.combinedView = !root.combinedView
                }
                Item { Layout.fillWidth: true }
                Label { text: qsTr("%n graph(s)", "", root.graphPids.length); color: "#64748b" }
            }
            RowLayout {
                Layout.fillWidth: true
                Label { text: qsTr("Preset"); color: "#64748b" }
                AccessibleComboBox {
                    id: presetChoice
                    accessibleName: qsTr("Graph preset")
                    Layout.preferredWidth: 220
                    model: [qsTr("Select preset")].concat(appModel.graphPresetNames)
                    onActivated: if (currentIndex > 0) appModel.select_graph_preset(currentText)
                    Connections {
                        target: appModel
                        function onGraphSelectionChanged() {
                            const name = appModel.currentGraphPreset
                            presetChoice.currentIndex = name.length ? presetChoice.find(name) : 0
                        }
                    }
                }
                Button { id: savePresetButton; text: qsTr("Save as"); enabled: root.graphPids.length > 0; onClicked: savePresetDialog.open() }
                Button { id: renamePresetButton; text: qsTr("Rename"); enabled: appModel.currentGraphPreset.length > 0; onClicked: { presetName.text = appModel.currentGraphPreset; renamePresetDialog.open() } }
                Button { id: deletePresetButton; text: qsTr("Delete"); enabled: appModel.currentGraphPreset.length > 0; onClicked: deletePresetDialog.open() }
                Item { Layout.fillWidth: true }
                Label { text: qsTr("Time range"); color: "#64748b" }
                AccessibleComboBox {
                    id: timeWindow
                    objectName: "graphTimeRangeChoice"
                    accessibleName: qsTr("Time range")
                    textRole: "label"
                    valueRole: "seconds"
                    model: [{label: qsTr("Auto"), seconds: 0}, {label: "15 s", seconds: 15},
                            {label: "30 s", seconds: 30}, {label: "1 min", seconds: 60},
                            {label: "2 min", seconds: 120}]
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Label { text: qsTr("View"); color: "#64748b" }
                AccessibleComboBox {
                    id: viewChoice
                    accessibleName: qsTr("View")
                    objectName: "graphViewChoice"
                    Layout.preferredWidth: 200
                    textRole: "label"
                    valueRole: "value"
                    model: [
                        {label: qsTr("Graphs"), value: "graphs"},
                        {label: qsTr("Data table"), value: "table"},
                        {label: qsTr("Both"), value: "both"}
                    ]
                    currentIndex: Math.max(0, ["graphs", "table", "both"].indexOf(root.viewMode))
                    onActivated: appModel.set_graph_view_mode(currentValue)
                }
                Item { Layout.fillWidth: true }
                Label {
                    text: root.showTable
                          ? qsTr("The table uses the same PIDs and time range as the graphs")
                          : ""
                    color: "#64748b"
                }
            }
        }
    }

    ScrollView {
        id: graphScroll
        visible: root.showGraphs
        Layout.fillWidth: true
        Layout.fillHeight: root.showGraphs
        Layout.minimumHeight: root.viewMode === "both" ? 220 : 0
        clip: true
        contentWidth: availableWidth
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
        ScrollBar.vertical.policy: ScrollBar.AsNeeded

        Flow {
            id: graphFlow
            width: graphScroll.availableWidth
            padding: 18
            spacing: 14

            Rectangle {
                id: combinedCard
                visible: root.combinedView && root.graphPids.length > 0
                width: visible ? graphFlow.width - graphFlow.leftPadding - graphFlow.rightPadding : 0
                height: visible ? 420 : 0
                radius: 16
                color: "white"
                border.color: combinedCanvas.activeFocus ? "#1858a8" : "#dce3ec"
                border.width: combinedCanvas.activeFocus ? 2 : 1
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 16
                    Label { text: qsTr("Relative scale per PID"); color: "#64748b" }
                    Flow {
                        Layout.fillWidth: true
                        spacing: 14
                        Repeater {
                            model: root.graphPids
                            delegate: Row {
                                required property int index
                                required property string modelData
                                spacing: 6
                                Rectangle { width: 10; height: 10; radius: 5; color: root.graphColours[index % root.graphColours.length]; anchors.verticalCenter: parent.verticalCenter }
                                Label { text: root.pidName(modelData); color: "#334155"; font.bold: true }
                            }
                        }
                    }
                    Canvas {
                        id: combinedCanvas
                        objectName: "combinedGraphCanvas"
                        activeFocusOnTab: true
                        Accessible.role: Accessible.Graphic
                        Accessible.name: {
                            const names = []
                            for (const pid of root.graphPids)
                                names.push(root.pidName(pid))
                            return "Combined: " + names.join(", ")
                        }
                        Accessible.focusable: true
                        Accessible.focused: activeFocus
                        property var seriesCache: Object.create(null)
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        function refreshAll() {
                            seriesCache = Object.create(null)
                            if (visible) requestPaint()
                        }
                        onVisibleChanged: if (visible) refreshAll()
                        onWidthChanged: requestPaint()
                        onHeightChanged: requestPaint()
                        onPaint: {
                            const ctx = getContext("2d")
                            ctx.reset()
                            let start = Infinity
                            let end = -Infinity
                            for (const pid of root.graphPids) {
                                if (seriesCache[pid] === undefined)
                                    seriesCache[pid] = appModel.graph_samples(pid)
                                const samples = seriesCache[pid]
                                if (!samples.length) continue
                                start = Math.min(start, samples[0][0])
                                end = Math.max(end, samples[samples.length - 1][0])
                            }
                            const span = root.windowSeconds || Math.max(0, end - start)
                            start = Number.isFinite(end) ? end - span : 0
                            const plot = root.drawAxes(ctx, width, height, span, Number.isFinite(end) ? {low: 0, high: 100} : null, true, "")
                            for (let seriesIndex = 0; seriesIndex < root.graphPids.length; ++seriesIndex) {
                                const samples = seriesCache[root.graphPids[seriesIndex]]
                                const scale = root.seriesScale(samples, start)
                                if (!scale) continue
                                root.drawSeries(ctx, samples, plot, start, span, scale,
                                                root.graphColours[seriesIndex % root.graphColours.length])
                            }
                        }
                        Connections {
                            target: appModel
                            function onGraphSamplesChanged(pids) {
                                if (root.paused || !combinedCanvas.visible) return
                                let changed = false
                                for (const pid of pids) {
                                    if (root.graphPids.indexOf(pid) === -1) continue
                                    delete combinedCanvas.seriesCache[pid]
                                    changed = true
                                }
                                if (changed) combinedCanvas.requestPaint()
                            }
                            function onGraphHistoryCleared() { combinedCanvas.refreshAll() }
                            function onGraphSelectionChanged() { combinedCanvas.refreshAll() }
                        }
                        Connections {
                            target: root
                            function onPausedChanged() { if (!root.paused) combinedCanvas.refreshAll() }
                            function onWindowSecondsChanged() { if (combinedCanvas.visible) combinedCanvas.requestPaint() }
                        }
                    }
                }
            }

            Repeater {
                model: root.graphPids
                delegate: Rectangle {
                    id: graphCard
                    required property int index
                    required property string modelData
                    property string pid: modelData
                    property color accent: root.graphColours[index % root.graphColours.length]
                    readonly property real viewportTop: graphScroll.contentItem ? (graphScroll.contentItem.contentY ?? 0) : 0
                    readonly property bool inViewport: visible && y + height > viewportTop && y < viewportTop + graphScroll.availableHeight
                    property var reading: ({value: "---", unit: ""})
                    function refresh() {
                        if (!inViewport) return
                        reading = appModel.reading_for_pid(pid)
                        graphCanvas.samplesDirty = true
                        graphCanvas.requestPaint()
                    }
                    onInViewportChanged: if (inViewport && !root.paused) refresh()
                    Component.onCompleted: refresh()
                    visible: !root.combinedView
                    width: visible ? Math.max(420, (graphFlow.width - graphFlow.leftPadding - graphFlow.rightPadding - graphFlow.spacing) / 2) : 0
                    height: visible ? 320 : 0
                    radius: 16
                    color: "white"
                    border.color: graphCanvas.activeFocus ? "#1858a8" : "#dce3ec"
                    border.width: graphCanvas.activeFocus ? 2 : 1

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 16
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            Rectangle { width: 10; height: 10; radius: 5; color: graphCard.accent }
                            Label { text: root.pidName(graphCard.pid); font.bold: true; color: "#172033"; Layout.fillWidth: true; elide: Text.ElideRight }
                            Label {
                                text: graphCard.reading.value + (graphCard.reading.unit ? " " + graphCard.reading.unit : "")
                                font.pixelSize: 20
                                font.bold: true
                                color: "#172033"
                            }
                            Button { text: qsTr("Remove"); onClicked: root.removeGraph(index) }
                        }

                        Item {
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            Canvas {
                                id: graphCanvas
                                objectName: "liveGraphCanvas"
                                activeFocusOnTab: true
                                Accessible.role: Accessible.Graphic
                                Accessible.name: root.pidName(graphCard.pid)
                                Accessible.focusable: true
                                Accessible.focused: activeFocus
                                property bool hasSamples: false
                                property bool samplesDirty: true
                                property var samples: []
                                anchors.fill: parent
                                onWidthChanged: if (graphCard.inViewport) requestPaint()
                                onHeightChanged: if (graphCard.inViewport) requestPaint()
                                onPaint: {
                                    const ctx = getContext("2d")
                                    ctx.reset()
                                    if (samplesDirty) {
                                        samples = appModel.graph_samples(graphCard.pid)
                                        samplesDirty = false
                                    }
                                    hasSamples = samples.length > 0
                                    const end = hasSamples ? samples[samples.length - 1][0] : 0
                                    const span = root.windowSeconds || (hasSamples ? Math.max(0, end - samples[0][0]) : 0)
                                    const start = end - span
                                    const scale = root.seriesScale(samples, start)
                                    const plot = root.drawAxes(ctx, width, height, span, scale, false, graphCard.reading.unit)
                                    if (!hasSamples) return
                                    root.drawSeries(ctx, samples, plot, start, span, scale, graphCard.accent)
                                }
                            }

                            Label {
                                anchors.centerIn: parent
                                visible: !graphCanvas.hasSamples
                                text: appModel.connected ? qsTr("Waiting for samples") : qsTr("Connect an adapter to graph live data")
                                color: "#64748b"
                            }

                            Connections {
                                target: appModel
                                function onGraphSamplesChanged(pids) {
                                    if (!root.paused && pids.indexOf(graphCard.pid) !== -1) graphCard.refresh()
                                }
                                function onGraphHistoryCleared() {
                                    graphCard.reading = ({value: "---", unit: ""})
                                    graphCanvas.samples = []
                                    graphCanvas.hasSamples = false
                                    graphCard.refresh()
                                }
                            }
                            Connections {
                                target: root
                                function onPausedChanged() { if (!root.paused) graphCard.refresh() }
                                function onWindowSecondsChanged() { if (graphCard.inViewport) graphCanvas.requestPaint() }
                            }
                        }
                    }
                }
            }

            Label {
                visible: root.graphPids.length === 0
                width: graphFlow.width
                height: 180
                text: qsTr("Add a PID above to create a live graph")
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                color: "#64748b"
            }
        }
    }

    ColumnLayout {
        id: dataTableSection
        visible: root.showTable
        Layout.fillWidth: true
        Layout.fillHeight: root.showTable
        Layout.minimumHeight: root.viewMode === "both" ? 220 : 0
        Layout.leftMargin: 18
        Layout.rightMargin: 18
        Layout.bottomMargin: 14
        spacing: 0

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 40
            color: "#e7edf5"
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 12
                Label { text: qsTr("Sensor"); Layout.fillWidth: true; font.bold: true; color: "#475569" }
                Label { text: qsTr("PID"); Layout.preferredWidth: 72; font.bold: true; color: "#475569" }
                Label { text: qsTr("Current"); Layout.preferredWidth: 150; font.bold: true; color: "#475569"; horizontalAlignment: Text.AlignRight }
                Label { text: qsTr("Minimum"); Layout.preferredWidth: 150; font.bold: true; color: "#475569"; horizontalAlignment: Text.AlignRight }
                Label { text: qsTr("Average"); Layout.preferredWidth: 150; font.bold: true; color: "#475569"; horizontalAlignment: Text.AlignRight }
                Label { text: qsTr("Maximum"); Layout.preferredWidth: 150; font.bold: true; color: "#475569"; horizontalAlignment: Text.AlignRight }
                Label { text: qsTr("Samples"); Layout.preferredWidth: 120; font.bold: true; color: "#475569"; horizontalAlignment: Text.AlignHCenter }
            }
        }

        ListView {
            id: graphDataList
            objectName: "graphDataTable"
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: root.graphPids
            activeFocusOnTab: true
            boundsBehavior: Flickable.StopAtBounds
            Accessible.role: Accessible.List
            Accessible.name: count ? qsTr("Graph data table") : qsTr("Graph data table, no sensors selected")
            Accessible.focusable: true
            Accessible.description: count
                ? qsTr("Use the up and down arrows to move through sensors")
                : qsTr("No sensors selected")

            function focusCurrentRow() {
                if (!activeFocus || !count) return
                if (currentIndex < 0) currentIndex = 0
                forceLayout()
                if (currentItem) currentItem.forceActiveFocus(Qt.TabFocusReason)
            }

            function moveTo(index) {
                if (!count) return
                currentIndex = Math.max(0, Math.min(index, count - 1))
                forceLayout()
                if (currentItem) currentItem.forceActiveFocus(Qt.TabFocusReason)
                positionViewAtIndex(currentIndex, ListView.Contain)
            }

            onActiveFocusChanged: if (activeFocus) Qt.callLater(focusCurrentRow)
            onCountChanged: if (activeFocus) Qt.callLater(focusCurrentRow)

            delegate: FocusScope {
                id: dataRow
                required property int index
                required property string modelData
                readonly property string pid: modelData
                readonly property var summary: {
                    root.summaryRevision
                    root.windowSeconds
                    return appModel.graph_summary(pid, root.windowSeconds)
                }
                width: graphDataList.width
                height: 58
                focus: ListView.isCurrentItem
                Accessible.role: Accessible.ListItem
                Accessible.name: (summary.name || root.pidName(pid)) + ", PID " + pid
                Accessible.description: root.summaryDescription(summary)
                Accessible.focusable: true
                Accessible.focused: activeFocus

                Keys.onUpPressed: graphDataList.moveTo(index - 1)
                Keys.onDownPressed: graphDataList.moveTo(index + 1)
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Home || event.key === Qt.Key_End) {
                        graphDataList.moveTo(event.key === Qt.Key_Home ? 0 : graphDataList.count - 1)
                        event.accepted = true
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    color: dataRow.index % 2 ? "#f8fafc" : "white"
                    border.color: dataRow.activeFocus ? "#1858a8" : "#e8edf4"
                    border.width: dataRow.activeFocus ? 2 : 1
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 12
                    Label {
                        Accessible.ignored: true
                        text: dataRow.summary.name || root.pidName(dataRow.pid)
                        Layout.fillWidth: true
                        color: "#172033"
                        font.bold: true
                        elide: Text.ElideRight
                    }
                    Label {
                        Accessible.ignored: true
                        text: dataRow.pid
                        Layout.preferredWidth: 72
                        color: "#64748b"
                    }
                    Label {
                        Accessible.ignored: true
                        text: root.visualMeasure(dataRow.summary.current, dataRow.summary.unit)
                        Layout.preferredWidth: 150
                        horizontalAlignment: Text.AlignRight
                    }
                    Label {
                        Accessible.ignored: true
                        text: root.visualMeasure(dataRow.summary.minimum, dataRow.summary.unit)
                        Layout.preferredWidth: 150
                        horizontalAlignment: Text.AlignRight
                    }
                    Label {
                        Accessible.ignored: true
                        text: root.visualMeasure(dataRow.summary.average, dataRow.summary.unit)
                        Layout.preferredWidth: 150
                        horizontalAlignment: Text.AlignRight
                    }
                    Label {
                        Accessible.ignored: true
                        text: root.visualMeasure(dataRow.summary.maximum, dataRow.summary.unit)
                        Layout.preferredWidth: 150
                        horizontalAlignment: Text.AlignRight
                    }
                    Button {
                        text: qsTr("View samples")
                        Layout.preferredWidth: 120
                        enabled: dataRow.summary.sampleCount > 0
                        Accessible.name: qsTr("View samples for %1").arg(dataRow.summary.name || root.pidName(dataRow.pid))
                        onClicked: root.openSamples(dataRow.pid, this)
                    }
                }
            }

            Label {
                anchors.centerIn: parent
                visible: graphDataList.count === 0
                text: qsTr("Add a PID to display data")
                color: "#64748b"
            }

            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
            }
        }
    }

    AccessibleDialog {
        id: samplesDialog
        objectName: "graphSamplesDialog"
        initialFocusItem: sampleList
        anchors.centerIn: Overlay.overlay
        width: 560
        height: 520
        modal: true
        title: qsTr("Samples: %1").arg(root.pidName(root.samplePid))
        standardButtons: Dialog.Close
        onOpened: if (sampleList.count) Qt.callLater(sampleList.focusFirst)

        ColumnLayout {
            anchors.fill: parent
            spacing: 8
            Label {
                Layout.fillWidth: true
                text: root.sampleRows.length
                      ? qsTr("%n sample(s)", "", root.sampleRows.length)
                      : qsTr("No samples in the selected range")
                color: "#64748b"
            }
            ListView {
                id: sampleList
                objectName: "graphSampleList"
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: root.sampleRows
                activeFocusOnTab: true
                Accessible.role: Accessible.List
                Accessible.name: (count ? qsTr("Samples for %1") : qsTr("Samples for %1, no samples")).arg(root.pidName(root.samplePid))
                Accessible.focusable: true

                function focusFirst() {
                    if (!count) return
                    currentIndex = Math.max(0, currentIndex)
                    forceLayout()
                    if (currentItem) currentItem.forceActiveFocus(Qt.TabFocusReason)
                }

                function moveTo(index) {
                    if (!count) return
                    currentIndex = Math.max(0, Math.min(index, count - 1))
                    forceLayout()
                    if (currentItem) currentItem.forceActiveFocus(Qt.TabFocusReason)
                    positionViewAtIndex(currentIndex, ListView.Contain)
                }

                onActiveFocusChanged: if (activeFocus) Qt.callLater(focusFirst)

                delegate: FocusScope {
                    id: sampleRow
                    required property int index
                    required property var modelData
                    width: sampleList.width
                    height: 44
                    focus: ListView.isCurrentItem
                    Accessible.role: Accessible.ListItem
                    Accessible.name: qsTr("%1 seconds ago").arg(modelData.age)
                    Accessible.description: root.spokenMeasure(modelData.value, modelData.unit)
                    Accessible.focusable: true
                    Accessible.focused: activeFocus
                    Keys.onUpPressed: sampleList.moveTo(index - 1)
                    Keys.onDownPressed: sampleList.moveTo(index + 1)
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Home || event.key === Qt.Key_End) {
                            sampleList.moveTo(event.key === Qt.Key_Home ? 0 : sampleList.count - 1)
                            event.accepted = true
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: sampleRow.index % 2 ? "#f8fafc" : "white"
                        border.color: sampleRow.activeFocus ? "#1858a8" : "#e8edf4"
                        border.width: sampleRow.activeFocus ? 2 : 1
                    }
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        Label {
                            Accessible.ignored: true
                            text: qsTr("%1 s ago").arg(sampleRow.modelData.age)
                            Layout.fillWidth: true
                        }
                        Label {
                            Accessible.ignored: true
                            text: root.visualMeasure(sampleRow.modelData.value, sampleRow.modelData.unit)
                            font.bold: true
                        }
                    }
                }
            }
        }
    }

    AccessibleDialog {
        id: savePresetDialog
        opener: savePresetButton
        initialFocusItem: savePresetName
        anchors.centerIn: Overlay.overlay
        title: qsTr("Save graph preset")
        modal: true
        standardButtons: Dialog.Cancel | Dialog.Save
        onOpened: savePresetName.text = ""
        onAccepted: appModel.save_graph_preset(savePresetName.text)
        AccessibleTextField { id: savePresetName; accessibleName: placeholderText; width: 320; placeholderText: qsTr("Preset name") }
    }
    AccessibleDialog {
        id: renamePresetDialog
        opener: renamePresetButton
        initialFocusItem: presetName
        anchors.centerIn: Overlay.overlay
        title: qsTr("Rename graph preset")
        modal: true
        standardButtons: Dialog.Cancel | Dialog.Save
        onAccepted: appModel.rename_graph_preset(presetName.text)
        AccessibleTextField { id: presetName; accessibleName: placeholderText; width: 320; placeholderText: qsTr("Preset name") }
    }
    AccessibleDialog {
        id: deletePresetDialog
        opener: deletePresetButton
        initialStandardButton: Dialog.Cancel
        anchors.centerIn: Overlay.overlay
        title: qsTr("Delete graph preset?")
        modal: true
        standardButtons: Dialog.Cancel | Dialog.Ok
        onAccepted: appModel.delete_graph_preset()
        Label { text: qsTr("Delete “%1”?").arg(appModel.currentGraphPreset) }
    }
}
