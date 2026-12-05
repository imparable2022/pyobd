import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
GRAPHS_QML = ROOT / "pyobd_app" / "ui" / "GraphsPage.qml"
APP_MODEL = ROOT / "pyobd_app" / "app_model.py"


class GraphAccessibilityTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.qml = GRAPHS_QML.read_text(encoding="utf-8")
        cls.model = APP_MODEL.read_text(encoding="utf-8")

    def test_individual_graph_exposes_graphic_name_and_keyboard_focus(self):
        self.assertIn('objectName: "liveGraphCanvas"', self.qml)
        self.assertIn("Accessible.role: Accessible.Graphic", self.qml)
        self.assertIn("Accessible.name: root.pidName(graphCard.pid)", self.qml)
        self.assertIn("activeFocusOnTab: true", self.qml)
        self.assertIn("Accessible.focusable: true", self.qml)
        self.assertIn("Accessible.focused: activeFocus", self.qml)

    def test_combined_graph_names_its_series(self):
        self.assertIn('objectName: "combinedGraphCanvas"', self.qml)
        self.assertIn('return "Combined: " + names.join(", ")', self.qml)
        self.assertGreaterEqual(self.qml.count("Accessible.role: Accessible.Graphic"), 2)

    def test_view_selector_uses_the_agreed_labels(self):
        self.assertIn('{label: qsTr("Graphs"), value: "graphs"}', self.qml)
        self.assertIn('{label: qsTr("Data table"), value: "table"}', self.qml)
        self.assertIn('{label: qsTr("Both"), value: "both"}', self.qml)
        self.assertIn("appModel.set_graph_view_mode(currentValue)", self.qml)

    def test_data_table_exposes_one_semantic_row_per_pid(self):
        self.assertIn('objectName: "graphDataTable"', self.qml)
        self.assertIn("Accessible.role: Accessible.ListItem", self.qml)
        self.assertIn('Accessible.name: (summary.name || root.pidName(pid)) + ", PID " + pid', self.qml)
        self.assertIn("Accessible.description: root.summaryDescription(summary)", self.qml)
        self.assertGreaterEqual(self.qml.count("Accessible.ignored: true"), 6)

    def test_data_table_speaks_common_obd_units(self):
        for phrase in (
            '"degrees Celsius"', '"degrees Fahrenheit"',
            '"revolutions per minute"', '"kilometers per hour"',
            '"miles per hour"', '"volts"', '"kilopascals"',
            '"pounds per square inch"', '"grams per second"',
        ):
            self.assertIn(phrase, self.qml)

    def test_model_calculates_summary_in_the_selected_window(self):
        self.assertIn('def graph_summary(self, pid, window_seconds):', self.model)
        self.assertIn('start = end - window_seconds', self.model)
        self.assertIn('"minimum": display(min(values))', self.model)
        self.assertIn('"average": display(sum(values) / len(values))', self.model)
        self.assertIn('"maximum": display(max(values))', self.model)
        self.assertIn('self._preferences["graph_view_mode"] = mode', self.model)

    def test_each_data_row_offers_accessible_sample_inspection(self):
        self.assertIn('text: qsTr("View samples")', self.qml)
        self.assertIn('objectName: "graphSamplesDialog"', self.qml)
        self.assertIn('objectName: "graphSampleList"', self.qml)
        self.assertIn('Accessible.name: qsTr("%1 seconds ago").arg(modelData.age)', self.qml)
        self.assertIn("def graph_sample_rows(self, pid, window_seconds):", self.model)

    def test_graph_focus_is_visually_indicated(self):
        self.assertIn('border.color: combinedCanvas.activeFocus ? "#1858a8" : "#dce3ec"', self.qml)
        self.assertIn('border.color: graphCanvas.activeFocus ? "#1858a8" : "#dce3ec"', self.qml)


if __name__ == "__main__":
    unittest.main()
