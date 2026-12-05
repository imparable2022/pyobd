import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
UI = ROOT / "pyobd_app" / "ui"

class ListDialogMigrationTests(unittest.TestCase):
    def read(self, name):
        return (UI / name).read_text(encoding="utf-8")

    def test_dashboard_add_gauge_dialog_focuses_semantic_list(self):
        qml = self.read("DashboardPage.qml")
        self.assertIn("opener: addGaugeButton", qml)
        self.assertIn("initialFocusItem: addGaugeList", qml)
        self.assertIn('accessibleName: qsTr("Available dashboard gauges")', qml)
        self.assertIn("delegate: AccessibleListItem", qml)
        self.assertIn('accessibleName: modelData.name + ", PID " + modelData.pid', qml)

    def test_overview_add_widget_dialog_focuses_semantic_list(self):
        qml = self.read("OverviewPage.qml")
        self.assertIn("opener: addOverviewWidgetButton", qml)
        self.assertIn("initialFocusItem: addWidgetList", qml)
        self.assertIn('accessibleName: qsTr("Available Overview widgets")', qml)
        self.assertIn("delegate: AccessibleListItem", qml)

    def test_graph_samples_restore_focus_to_exact_opening_button(self):
        qml = self.read("GraphsPage.qml")
        self.assertIn("function openSamples(pid, opener)", qml)
        self.assertIn("samplesDialog.opener = opener", qml)
        self.assertIn("root.openSamples(dataRow.pid, this)", qml)
        self.assertIn("initialFocusItem: sampleList", qml)

if __name__ == "__main__":
    unittest.main()
