import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
UI = ROOT / "pyobd_app" / "ui"


class AccessibleDialogFoundationTests(unittest.TestCase):
    def read(self, name):
        return (UI / name).read_text(encoding="utf-8")

    def test_shared_dialog_manages_initial_and_return_focus(self):
        qml = self.read("AccessibleDialog.qml")
        self.assertIn("property Item opener", qml)
        self.assertIn("property Item initialFocusItem", qml)
        self.assertIn("property int initialStandardButton", qml)
        self.assertIn("forceActiveFocus(Qt.TabFocusReason)", qml)
        self.assertIn("Connections {", qml)
        self.assertIn("function onOpened()", qml)
        self.assertIn("function onClosed()", qml)
        self.assertIn("root.focusInitialControl()", qml)
        self.assertIn("root.restoreOpenerFocus()", qml)

    def test_dashboard_simple_dialogs_use_shared_focus_contract(self):
        qml = self.read("DashboardPage.qml")
        self.assertGreaterEqual(qml.count("AccessibleDialog {"), 4)
        self.assertIn("opener: newDashboardButton", qml)
        self.assertIn("initialFocusItem: newDashboardName", qml)
        self.assertIn("opener: renameDashboardButton", qml)
        self.assertIn("initialFocusItem: renameDashboardName", qml)
        self.assertIn("opener: deleteDashboardButton", qml)
        self.assertIn("opener: clearDashboardButton", qml)
        self.assertGreaterEqual(qml.count("initialStandardButton: Dialog.No"), 2)

    def test_sessions_restore_focus_and_prefer_safe_delete_choice(self):
        qml = self.read("SessionsPage.qml")
        self.assertIn("opener: renameSessionButton", qml)
        self.assertIn("initialFocusItem: renameField", qml)
        self.assertIn("opener: deleteSessionButton", qml)
        self.assertIn("initialStandardButton: Dialog.No", qml)

    def test_vehicle_delete_restores_focus_and_starts_on_no(self):
        qml = self.read("VehiclesPage.qml")
        self.assertIn("opener: deleteVehicleButton", qml)
        self.assertIn("initialStandardButton: Dialog.No", qml)


if __name__ == "__main__":
    unittest.main()
