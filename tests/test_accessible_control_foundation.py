import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
UI = ROOT / "pyobd_app" / "ui"

class AccessibleControlFoundationTests(unittest.TestCase):
    def read(self, name):
        return (UI / name).read_text(encoding="utf-8")

    def test_wrappers_expose_explicit_accessible_names(self):
        for name in (
            "AccessibleTextField.qml", "AccessibleTextArea.qml",
            "AccessibleComboBox.qml", "AccessibleSpinBox.qml",
            "AccessibleSlider.qml",
        ):
            qml = self.read(name)
            self.assertIn("property string accessibleName", qml)
            self.assertIn("Accessible.name:", qml)
            self.assertIn("activeFocusOnTab: enabled", qml)
            self.assertIn("Accessible.focusable: enabled", qml)
            self.assertIn("Accessible.focused: activeFocus", qml)

    def test_connection_form_names_controls(self):
        qml = self.read("ConnectionPage.qml")
        for label in (
            "Connection transport", "Adapter IP address", "Baud rate",
            "Reconnect attempts", "Send mode", "Measurements",
        ):
            self.assertIn(f'accessibleName: qsTr("{label}")', qml)
        for label in (
            "COM port or serial device (blank scans automatically)",
            "RFCOMM address or COM port", "Connection URL", "Port",
            "Connection timeout (seconds)",
        ):
            self.assertIn(f'placeholderText: qsTr("{label}")', qml)
            self.assertIn("accessibleName: placeholderText", qml)

    def test_dashboard_property_controls_have_translatable_names(self):
        qml = self.read("DashboardPage.qml")
        for label in (
            "Dashboard", "Main PID", "Widget name", "Display", "Center PID",
            "Shape", "Colour", "Width", "Height", "Dial minimum",
            "Dial maximum", "Dial divisions",
        ):
            self.assertIn(f'accessibleName: qsTr("{label}")', qml)

    def test_vehicle_profile_controls_have_translatable_names(self):
        qml = self.read("VehiclesPage.qml")
        for label in ("VIN", "Nickname", "Year", "Make", "Model", "Notes", "Default dashboard"):
            self.assertIn(f'accessibleName: qsTr("{label}")', qml)

    def test_main_navigation_exposes_selected_tab_state(self):
        qml = self.read("Main.qml")
        self.assertIn("Accessible.role: Accessible.PageTab", qml)
        self.assertIn("Accessible.selectable: true", qml)
        self.assertIn("Accessible.selected: appModel.page === navigationButton.modelData", qml)
        self.assertIn("Accessible.focusable: true", qml)
        self.assertIn("Accessible.focused: activeFocus", qml)

    def test_settings_and_graph_controls_have_translatable_names(self):
        settings = self.read("SettingsPage.qml")
        self.assertIn('accessibleName: qsTr("Live-data polling interval")', settings)
        self.assertIn('accessibleName: qsTr("Installation ID")', settings)
        graphs = self.read("GraphsPage.qml")
        for label in ("Sensor to graph", "Graph preset", "Time range", "View"):
            self.assertIn(f'accessibleName: qsTr("{label}")', graphs)
        self.assertIn('placeholderText: qsTr("Preset name")', graphs)
        self.assertIn("accessibleName: placeholderText", graphs)

    def test_settings_tabs_expose_selected_state(self):
        qml = self.read("SettingsPage.qml")
        self.assertIn("Accessible.role: Accessible.PageTab", qml)
        self.assertIn("Accessible.selectable: true", qml)
        self.assertIn("Accessible.selected: checked", qml)
        self.assertIn("Accessible.focusable: true", qml)
        self.assertIn("Accessible.focused: activeFocus", qml)

    def test_trace_list_is_keyboard_navigable(self):
        qml = self.read("TracePage.qml")
        self.assertIn("activeFocusOnTab: true", qml)
        self.assertIn("keyNavigationEnabled: true", qml)
        self.assertIn("Accessible.role: Accessible.List", qml)
        self.assertIn("Accessible.role: Accessible.ListItem", qml)
        self.assertIn("Accessible.focusable: true", qml)
        self.assertIn("focus: ListView.isCurrentItem", qml)

    def test_pages_do_not_disable_keyboard_focus_explicitly(self):
        for path in UI.glob("*.qml"):
            qml = path.read_text(encoding="utf-8")
            self.assertNotIn("focusPolicy: Qt.NoFocus", qml, path.name)
            self.assertNotIn("activeFocusOnTab: false", qml, path.name)

    def test_visible_data_lists_stay_in_tab_order_when_empty(self):
        for name in ("GraphsPage.qml", "LiveDataPage.qml", "ReadinessPage.qml",
                     "DiagnosticsPage.qml", "FreezeFramePage.qml", "TracePage.qml",
                     "AccessibleListView.qml"):
            qml = self.read(name)
            self.assertIn("activeFocusOnTab: true", qml, name)
            self.assertNotIn("activeFocusOnTab: count", qml, name)
            self.assertRegex(qml, r"Accessible.name: .*count", name)

if __name__ == "__main__":
    unittest.main()
