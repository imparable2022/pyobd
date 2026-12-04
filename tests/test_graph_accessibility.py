import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
GRAPHS_QML = ROOT / "pyobd_app" / "ui" / "GraphsPage.qml"


class GraphAccessibilityTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.qml = GRAPHS_QML.read_text(encoding="utf-8")

    def test_individual_graph_exposes_chart_name_and_keyboard_focus(self):
        self.assertIn('objectName: "liveGraphCanvas"', self.qml)
        self.assertIn("Accessible.role: Accessible.Chart", self.qml)
        self.assertIn("Accessible.name: root.pidName(graphCard.pid)", self.qml)
        self.assertIn("activeFocusOnTab: true", self.qml)
        self.assertIn("Accessible.focusable: true", self.qml)
        self.assertIn("Accessible.focused: activeFocus", self.qml)

    def test_combined_graph_names_its_series(self):
        self.assertIn('objectName: "combinedGraphCanvas"', self.qml)
        self.assertIn('return "Combined: " + names.join(", ")', self.qml)
        self.assertGreaterEqual(self.qml.count("Accessible.role: Accessible.Chart"), 2)

    def test_graph_focus_is_visually_indicated(self):
        self.assertIn('border.color: combinedCanvas.activeFocus ? "#1858a8" : "#dce3ec"', self.qml)
        self.assertIn('border.color: graphCanvas.activeFocus ? "#1858a8" : "#dce3ec"', self.qml)


if __name__ == "__main__":
    unittest.main()
