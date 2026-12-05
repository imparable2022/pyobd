import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
UI = ROOT / "pyobd_app" / "ui"

class AccessibleValueFoundationTests(unittest.TestCase):
    def read(self, name):
        return (UI / name).read_text(encoding="utf-8")

    def test_value_display_is_one_focusable_semantic_item(self):
        qml = self.read("AccessibleValueDisplay.qml")
        self.assertIn("Accessible.role: accessibleRole", qml)
        self.assertIn("Accessible.name: accessibleName", qml)
        self.assertIn("Accessible.description: accessibleDescription", qml)
        self.assertIn("activeFocusOnTab: visible && enabled", qml)
        self.assertIn("Accessible.focused: activeFocus", qml)

    def test_dashboard_gauge_has_one_semantic_value_and_visible_focus(self):
        qml = self.read("DashboardPage.qml")
        self.assertIn("AccessibleValueDisplay {", qml)
        self.assertIn('card.title + ", " + card.readingValue', qml)
        self.assertIn('card.title + ", locked"', qml)
        self.assertIn("semanticValue.activeFocus", qml)
        self.assertGreaterEqual(qml.count("Accessible.ignored: true"), 7)

    def test_dashboard_gauge_internal_labels_are_visual_only(self):
        qml = self.read("DashboardGauge.qml")
        self.assertGreaterEqual(qml.count("Accessible.ignored: true"), 3)

    def test_overview_widgets_expose_value_or_graph_semantics(self):
        qml = self.read("OverviewPage.qml")
        self.assertIn("AccessibleValueDisplay {", qml)
        self.assertIn('accessibleRole: modelData.type === "graph" ? Accessible.Graphic : Accessible.StaticText', qml)
        self.assertIn('"Current " + (modelData.value || "Unavailable")', qml)
        self.assertIn("semanticValue.activeFocus", qml)
        self.assertGreaterEqual(qml.count("Accessible.ignored: true"), 7)

if __name__ == "__main__":
    unittest.main()
