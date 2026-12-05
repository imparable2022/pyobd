import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
UI = ROOT / "pyobd_app" / "ui"

class AccessibleListFoundationTests(unittest.TestCase):
    def read(self, name):
        return (UI / name).read_text(encoding="utf-8")

    def test_list_wrapper_exposes_semantics_and_keyboard_edges(self):
        qml = self.read("AccessibleListView.qml")
        self.assertIn("Accessible.role: Accessible.List", qml)
        self.assertIn("activeFocusOnTab: true", qml)
        self.assertIn("keyNavigationEnabled: true", qml)
        self.assertIn("Qt.Key_Home", qml)
        self.assertIn("Qt.Key_End", qml)

    def test_item_wrapper_exposes_one_semantic_row(self):
        qml = self.read("AccessibleListItem.qml")
        self.assertIn("Accessible.role: Accessible.ListItem", qml)
        self.assertIn("Accessible.name: accessibleName", qml)
        self.assertIn("Accessible.focusable: true", qml)
        self.assertIn("Accessible.focused: activeFocus", qml)

    def test_sessions_read_as_complete_rows(self):
        qml = self.read("SessionsPage.qml")
        self.assertIn('accessibleName: qsTr("Recorded sessions")', qml)
        self.assertIn("delegate: AccessibleListItem", qml)
        self.assertIn('qsTr("Duration %1").arg(root.durationLabel', qml)
        self.assertIn("focus: ListView.isCurrentItem", qml)
        self.assertGreaterEqual(qml.count("Accessible.ignored: true"), 5)

    def test_vehicles_read_name_and_vin_as_one_row(self):
        qml = self.read("VehiclesPage.qml")
        self.assertIn('accessibleName: qsTr("Saved vehicles")', qml)
        self.assertIn("delegate: AccessibleListItem", qml)
        self.assertIn('modelData.display_name + ", " + (modelData.vin || qsTr("No VIN"))', qml)
        self.assertGreaterEqual(qml.count("Accessible.ignored: true"), 2)

if __name__ == "__main__":
    unittest.main()
