import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
UI = ROOT / "pyobd_app" / "ui"

class ComplexDialogMigrationTests(unittest.TestCase):
    def read(self, name):
        return (UI / name).read_text(encoding="utf-8")

    def test_base_dialog_uses_connections_so_custom_handlers_can_coexist(self):
        qml = self.read("AccessibleDialog.qml")
        self.assertIn("Connections {", qml)
        self.assertIn("function onOpened()", qml)
        self.assertIn("function onClosed()", qml)

    def test_diagnostics_dialogs_use_shared_focus_contract(self):
        qml = self.read("DiagnosticsPage.qml")
        self.assertIn("opener: clearCodesButton", qml)
        self.assertIn("initialStandardButton: Dialog.Cancel", qml)
        self.assertIn("opener: lookupButton", qml)
        self.assertIn("initialFocusItem: lookupSearch", qml)
        self.assertIn('accessibleName: qsTr("Search code or description")', qml)

    def test_recording_dialog_uses_shared_focus_contract(self):
        qml = self.read("LiveDataPage.qml")
        self.assertIn("opener: recordButton", qml)
        self.assertIn("initialFocusItem: recordingName", qml)
        self.assertIn("AccessibleTextField {", qml)

    def test_graph_preset_dialogs_restore_to_their_openers(self):
        qml = self.read("GraphsPage.qml")
        self.assertIn("opener: savePresetButton", qml)
        self.assertIn("opener: renamePresetButton", qml)
        self.assertIn("opener: deletePresetButton", qml)
        self.assertIn("initialFocusItem: savePresetName", qml)
        self.assertIn("initialFocusItem: presetName", qml)
        self.assertIn("initialStandardButton: Dialog.Cancel", qml)

    def test_gauge_properties_preserves_custom_lifecycle_with_shared_focus(self):
        qml = self.read("DashboardPage.qml")
        self.assertIn("function openProperties(card, opener)", qml)
        self.assertIn("propertiesDialog.opener = opener", qml)
        self.assertIn("initialFocusItem: mainPidChoice", qml)
        self.assertIn("onOpened: { cancelled = false; saved = false }", qml)
        self.assertIn("onClosed: if (!cancelled && !saved) saveChanges()", qml)

if __name__ == "__main__":
    unittest.main()
